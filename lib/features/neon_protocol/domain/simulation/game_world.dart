import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy_brain.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/energy_bolt.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/fixtures.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/flow_field.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_population.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/pickup.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/shot.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/weapon_inventory.dart';
import 'package:vector_math/vector_math.dart';

export 'package:my_portfolio/features/neon_protocol/domain/simulation/fixtures.dart'
    show Interaction;

enum WorldStatus { running, playerDestroyed, extracted }

class GameWorld {
  GameWorld(
    this.level, {
    WeaponInventory? weapons,
    this.score = 0,
    math.Random? random,
  }) : grid = LevelGrid.parse(level.rows),
       _random = random ?? math.Random() {
    final population = LevelPopulation(grid, difficulty: level.difficulty);
    player = population.player;
    enemies = population.enemies;
    pickups = population.pickups;
    if (weapons != null) player.weapons = weapons.copy();
    _refreshFlowField();
  }

  static const double _longestStep = 0.05;
  static const double _pickupReach = 0.5;
  static const int _scorePerCell = 150;
  static const int _extractionScore = 500;
  static const int _scorePerSecondUnderPar = 5;

  final LevelDefinition level;
  final LevelGrid grid;
  late final Player player;
  late final List<Enemy> enemies;
  late final List<Pickup> pickups;
  final List<EnergyBolt> bolts = [];
  int score;
  int cellsCollected = 0;
  double elapsed = 0;
  WorldStatus status = WorldStatus.running;

  final math.Random _random;
  late final EnemyBrain _brain = EnemyBrain(_random);
  late final Fixtures _fixtures = Fixtures(grid);
  late final FlowField _flowField = FlowField(grid);
  (int, int)? _flowFieldTarget;
  List<GameEvent> _events = [];
  bool _hasClickedEmpty = false;

  late final int cellsTotal = pickups
      .where((pickup) => pickup.type == PickupType.energyCell)
      .length;

  bool get isExtractionUnlocked => cellsCollected == cellsTotal;

  String get objective => isExtractionUnlocked
      ? 'Reach the extraction point'
      : 'Collect energy cells: $cellsCollected / $cellsTotal';

  Interaction? get availableInteraction => _fixtures.availableTo(player);

  bool isChargerSpent(int x, int y) => _fixtures.isChargerSpent(x, y);

  List<GameEvent> takeEvents() {
    if (_events.isEmpty) return const [];
    final events = _events;
    _events = [];
    return events;
  }

  void step(double dt, PlayerIntent intent) {
    if (status != WorldStatus.running) return;
    final time = math.min(dt, _longestStep);
    elapsed += time;
    _movePlayer(intent, time);
    final heardShot = _operateWeapon(intent, time);
    if (intent.interact) _interact();
    final doorwaysChanged = _fixtures.updateDoors(
      time,
      player,
      enemies,
    );
    if (doorwaysChanged || _playerCell != _flowFieldTarget) _refreshFlowField();
    _updateEnemies(time, heardShot: heardShot);
    _updateBolts(time);
    if (player.isAlive) {
      _collectPickups();
      _extractIfReady();
    } else {
      status = WorldStatus.playerDestroyed;
    }
    intent.clearOneShots();
  }

  void _movePlayer(PlayerIntent intent, double dt) => player
    ..move(intent, grid, dt)
    ..recover(dt);

  bool _operateWeapon(PlayerIntent intent, double dt) {
    player.weapons.update(dt);
    _selectWeapon(intent.weaponSlot);
    if (intent.reload) _reload();
    if (!intent.fire) {
      _hasClickedEmpty = false;
      return false;
    }
    return _pullTrigger();
  }

  void _selectWeapon(int? slot) {
    if (slot == null || slot < 1 || slot > WeaponType.values.length) return;
    final hasSwitched = player.weapons.select(WeaponType.values[slot - 1]);
    if (hasSwitched) _hasClickedEmpty = false;
  }

  void _reload() {
    if (!player.weapons.startReload()) return;
    _emitFromWeapon(GameEventType.reloadStarted);
  }

  bool _pullTrigger() {
    final outcome = player.weapons.tryFire();
    if (outcome == FireOutcome.empty) _clickEmpty();
    if (outcome != FireOutcome.fired) return false;
    _hasClickedEmpty = false;
    _shoot();
    return true;
  }

  void _clickEmpty() {
    if (!_hasClickedEmpty) _emitFromWeapon(GameEventType.emptyClip);
    _hasClickedEmpty = true;
    _reload();
  }

  void _shoot() {
    final weapon = player.weapons.current;
    _emitFromWeapon(GameEventType.shotFired);
    final shot = resolveShot(
      grid: grid,
      origin: player.position,
      angle: player.angle + (_random.nextDouble() * 2 - 1) * weapon.spread,
      range: weapon.range,
      targets: enemies,
    );
    final target = shot.target;
    if (target is Enemy) {
      _hitEnemy(target, weapon.damage, shot.point);
    } else if (shot.distance < weapon.range) {
      _emit(GameEventType.wallHit, shot.point);
    }
  }

  void _hitEnemy(Enemy enemy, double damage, Vector2 point) {
    final previous = enemy.state;
    enemy.takeDamage(damage);
    _announceIfAlerted(enemy, previous);
    if (enemy.state == EnemyState.destroyed) {
      score += enemy.type.score;
      _emit(GameEventType.enemyDestroyed, enemy.position);
    } else {
      _emit(GameEventType.enemyHit, point);
    }
  }

  void _interact() {
    switch (_fixtures.operate(player)) {
      case Interaction.door:
        _emit(GameEventType.doorOpened, _fixtures.facedCentre);
      case Interaction.charger:
        _emit(GameEventType.chargerUsed, _fixtures.facedCentre);
      case null:
        break;
    }
  }

  (int, int) get _playerCell =>
      (player.position.x.floor(), player.position.y.floor());

  void _refreshFlowField() {
    final (x, y) = _flowFieldTarget = _playerCell;
    _flowField.rebuild(x, y);
  }

  void _updateEnemies(double dt, {required bool heardShot}) {
    for (final enemy in enemies) {
      final previous = enemy.state;
      final action = _brain.update(
        enemy,
        grid: grid,
        player: player,
        field: _flowField,
        others: enemies,
        heardShot: heardShot,
        dt: dt,
      );
      _announceIfAlerted(enemy, previous);
      _carryOut(action, enemy);
    }
  }

  void _announceIfAlerted(Enemy enemy, EnemyState previous) {
    if (enemy.state == previous || enemy.state != EnemyState.detect) return;
    _emit(GameEventType.enemyAlerted, enemy.position);
  }

  void _carryOut(EnemyAction? action, Enemy enemy) {
    switch (action) {
      case MeleeStrike(:final damage):
        _hurtPlayer(damage, towardsAttacker: enemy.position - player.position);
      case FireBolt(:final bolt):
        bolts.add(bolt);
        _emit(GameEventType.boltFired, bolt.position);
      case null:
        break;
    }
  }

  void _updateBolts(double dt) {
    for (final bolt in bolts) {
      bolt.update(dt, grid);
      if (!bolt.crossed(player.position, Player.radius)) continue;
      bolt.spent = true;
      _hurtPlayer(bolt.damage, towardsAttacker: -bolt.velocity);
    }
    bolts.removeWhere((bolt) => bolt.spent);
  }

  void _hurtPlayer(double damage, {required Vector2 towardsAttacker}) {
    if (!player.isAlive) return;
    player.takeDamage(damage);
    _emit(
      GameEventType.playerHurt,
      player.position,
      bearing: player.bearingOf(towardsAttacker),
    );
  }

  void _collectPickups() {
    for (final pickup in pickups) {
      if (pickup.collected) continue;
      if (pickup.position.distanceTo(player.position) > _pickupReach) continue;
      pickup.collected = player.collect(pickup.type);
      if (pickup.collected) _announceCollected(pickup);
    }
  }

  void _announceCollected(Pickup pickup) {
    switch (pickup.type) {
      case PickupType.energyCell:
        _countCell(pickup.position);
      case PickupType.health || PickupType.ammo:
        _emit(GameEventType.pickupCollected, pickup.position);
      case PickupType.arcRepeater:
        _announceWeapon(WeaponType.arcRepeater, pickup.position);
      case PickupType.railLance:
        _announceWeapon(WeaponType.railLance, pickup.position);
    }
  }

  void _countCell(Vector2 position) {
    cellsCollected++;
    score += _scorePerCell;
    _emit(GameEventType.cellCollected, position);
    if (isExtractionUnlocked) {
      _emit(GameEventType.extractionUnlocked, position);
    }
  }

  void _announceWeapon(WeaponType weapon, Vector2 position) =>
      _emit(GameEventType.weaponCollected, position, weapon: weapon);

  void _extractIfReady() {
    final (x, y) = _playerCell;
    if (!isExtractionUnlocked) return;
    if (grid.tileAt(x, y) != TileType.extraction) return;
    final secondsUnderPar = math.max<double>(0, level.parSeconds - elapsed);
    score += (_extractionScore + _scorePerSecondUnderPar * secondsUnderPar)
        .round();
    status = WorldStatus.extracted;
  }

  void _emitFromWeapon(GameEventType type) =>
      _emit(type, player.position, weapon: player.weapons.current);

  void _emit(
    GameEventType type,
    Vector2 position, {
    WeaponType? weapon,
    double bearing = 0,
  }) => _events.add(
    GameEvent(type, position, weapon: weapon, bearing: bearing),
  );
}
