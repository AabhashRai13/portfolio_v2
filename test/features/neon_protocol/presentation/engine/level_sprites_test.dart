import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/attacks.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/pickup.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hunter_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/item_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/billboard.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/level_sprites.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/test_levels.dart';

void main() {
  late GameWorld world;
  late GameArt art;
  late LevelSprites sprites;

  Future<void> openLevel(
    WidgetTester tester, {
    List<String> rows = openField,
    List<Errand> errands = const [],
  }) async {
    art = (await tester.runAsync(GameArt.paint))!;
    addTearDown(art.dispose);
    sprites = LevelSprites(art);
    world = GameWorld(levelOf(rows, errands: errands))..player.angle = 0;
  }

  Vector2 ahead(double distance) =>
      world.player.position + Vector2(distance, 0);

  Hunter addMan(double distance) {
    final hunter = Hunter(
      profile: HunterProfile.stroud,
      position: ahead(distance),
      grid: world.grid,
    );
    world.hunters.add(hunter);
    return hunter;
  }

  CameraView playersView() => CameraView()
    ..update(
      size: const Size(120, 80),
      fovDegrees: 70,
      player: world.player,
    );

  List<Billboard> inSight() => sprites.inSight(world, playersView(), 0);

  Billboard onlyStanding() => inSight().singleWhere((sprite) => !sprite.isFlat);

  testWidgets('things behind the player or past the haze add no sprite', (
    tester,
  ) async {
    await openLevel(tester);
    for (final distance in [-2.0, 40.0]) {
      addMan(distance);
      world.pickups.add(
        Pickup(type: PickupType.keys, position: ahead(distance)),
      );
    }
    expect(inSight(), isEmpty);

    addMan(2);
    expect(inSight(), isNotEmpty);
  });

  testWidgets('an eye that follows the player has him in front of it', (
    tester,
  ) async {
    await openLevel(tester);
    world.player.position.setValues(5.5, 5.5);
    expect(inSight().where((sprite) => !sprite.isFlat), isEmpty);

    List<Billboard> followed(double time) => sprites.inSight(
      world,
      CameraView()..follow(
        size: const Size(120, 80),
        fovDegrees: 70,
        player: world.player,
        eye: world.eye..settle(world.player, world.grid),
      ),
      time,
    );
    final standing = followed(0).singleWhere((sprite) => !sprite.isFlat);
    expect(
      standing.sheet,
      same(art.player(WalkerView.back, isCrouching: false)),
    );
    expect(standing.frame, standingFrame(0));

    world.step(1 / 60, PlayerIntent()..forward = 1);
    final walking = followed(0).singleWhere((sprite) => !sprite.isFlat);
    expect(walking.frame, walkingFrame(0));

    world.player.hideIn(0, 5, outwards: Vector2(1, 0));
    expect(followed(0).where((sprite) => !sprite.isFlat), isEmpty);
  });

  testWidgets('a hunter fits through a doorway', (tester) async {
    const doorwayHeight = 53 / 64;
    await openLevel(tester);
    addMan(2);
    final hunter = onlyStanding();
    final camera = playersView();
    final lintel =
        camera.floorAt(hunter.depth) -
        doorwayHeight * camera.focalLength / hunter.depth;
    expect(hunter.top, greaterThan(lintel));
  });

  testWidgets('only an alert hunter has a mark over his head', (tester) async {
    await openLevel(tester);
    final hunter = addMan(2);
    final calm = onlyStanding();
    expect(
      [
        for (final view in WalkerView.values)
          art.hunter(HunterProfile.stroud, view),
      ],
      contains(same(calm.sheet)),
    );
    final head = calm.top;

    hunter.enter(HunterState.searching);
    final mark = inSight().singleWhere(
      (sprite) => !sprite.isFlat && sprite.sheet == null,
    );
    expect(mark.glow, greaterThan(0));
    expect(mark.bottom, lessThan(head + calm.height / 2));
  });

  testWidgets('a hunter whom a ball has hit slumps under his stars', (
    tester,
  ) async {
    await openLevel(tester);
    final hunter = addMan(2);
    final upright = onlyStanding();
    final (top, width) = (upright.top, upright.width);

    hunter
      ..enter(HunterState.stunned)
      ..stateTime = 1;
    final standing = inSight().where((sprite) => !sprite.isFlat).toList();
    final slumped = standing.singleWhere((sprite) => sprite.sheet != null);
    final stars = standing.singleWhere((sprite) => sprite.sheet == null);
    expect(slumped.top, greaterThan(top));
    expect(slumped.width, greaterThan(width));
    expect(stars.frame, art.item(ItemSprite.stars));
    expect(stars.bottom, lessThan(slumped.top + slumped.height / 2));
  });

  testWidgets('a hit shows as a burst for a moment', (tester) async {
    await openLevel(tester);
    final hunter = addMan(2)..enter(HunterState.stunned);
    bool hasBurst() =>
        inSight().any((sprite) => sprite.frame == art.item(ItemSprite.burst));
    expect(hasBurst(), isTrue);
    hunter.stateTime = 1;
    expect(hasBurst(), isFalse);
  });

  testWidgets('the player reaches up as he throws, with a swoosh', (
    tester,
  ) async {
    await openLevel(tester);
    world.player.position.setValues(5.5, 5.5);
    List<Billboard> followed() => sprites
        .inSight(
          world,
          CameraView()..follow(
            size: const Size(120, 80),
            fovDegrees: 70,
            player: world.player,
            eye: world.eye..settle(world.player, world.grid),
          ),
          0,
        )
        .where((sprite) => !sprite.isFlat)
        .toList();
    final (height, bottom) = (
      followed().single.height,
      followed().single.bottom,
    );

    world.player
      ..balls = 1
      ..throwBall()
      ..secondsSinceThrow = 0.1;
    final throwing = followed();
    final body = throwing.singleWhere((sprite) => sprite.sheet != null);
    expect(body.height, greaterThan(height));
    expect(body.bottom, closeTo(bottom, 0.5));
    expect(
      throwing.map((sprite) => sprite.frame),
      contains(art.item(ItemSprite.swoosh)),
    );

    world.player.secondsSinceThrow = 1;
    expect(followed().single.height, closeTo(height, 1e-9));
  });

  testWidgets('powder from an extinguisher billows where it was let off', (
    tester,
  ) async {
    await openLevel(tester);
    int puffs() => inSight()
        .where((sprite) => sprite.frame == art.item(ItemSprite.puff))
        .length;
    expect(puffs(), 0);
    world.haze.burst(ahead(3));
    world.haze.update(1);
    expect(puffs(), greaterThan(4));
    world.haze.update(60);
    expect(puffs(), 0);
  });

  testWidgets('a player who is down has pictures of his own for it', (
    tester,
  ) async {
    await openLevel(tester);
    world.player.position.setValues(5.5, 5.5);
    Billboard followed() => sprites
        .inSight(
          world,
          CameraView()..follow(
            size: const Size(120, 80),
            fovDegrees: 70,
            player: world.player,
            eye: world.eye..settle(world.player, world.grid),
          ),
          0,
        )
        .singleWhere((sprite) => !sprite.isFlat);
    final upright = followed();
    final height = upright.height;

    world.player
      ..pace = Pace.creep
      ..crouch = 1;
    final crouched = followed();
    expect(
      crouched.sheet,
      same(art.player(WalkerView.back, isCrouching: true)),
    );
    expect(crouched.frame, crouchingFrame(0));

    world.player.pace = Pace.crawl;
    expect(
      followed().sheet,
      same(art.player(WalkerView.back, isCrouching: false)),
    );
    expect(followed().height, lessThan(height * 0.6));
    world.player.heading = math.pi / 2;
    final crawlingAcross = followed();
    expect(crawlingAcross.isFaceDown, isTrue);
    expect(crawlingAcross.width, greaterThan(crawlingAcross.height));
  });

  group('running', () {
    List<Billboard> followed() => sprites
        .inSight(
          world,
          CameraView()..follow(
            size: const Size(120, 80),
            fovDegrees: 70,
            player: world.player,
            eye: world.eye..settle(world.player, world.grid),
          ),
          0,
        )
        .where((sprite) => !sprite.isFlat)
        .toList();

    bool shows(ItemSprite item) =>
        followed().any((sprite) => sprite.frame == art.item(item));

    void run() {
      final running = PlayerIntent()
        ..forward = 1
        ..run = true;
      for (var i = 0; i < 4; i++) {
        world.step(1 / 60, running);
      }
    }

    testWidgets('kicks up dust, which walking does not', (tester) async {
      await openLevel(tester);
      world.player.position.setValues(5.5, 5.5);
      world.step(1 / 60, PlayerIntent()..forward = 1);
      expect(shows(ItemSprite.puff), isFalse);
      run();
      expect(shows(ItemSprite.puff), isTrue);
      expect(shows(ItemSprite.sweat), isFalse);
    });

    testWidgets('lifts the runner off the floor between footfalls', (
      tester,
    ) async {
      await openLevel(tester);
      world.player.position.setValues(5.5, 5.5);
      double feet() =>
          followed().singleWhere((sprite) => sprite.sheet != null).bottom;
      world.step(1 / 60, PlayerIntent()..forward = 1);
      final onTheFloor = feet();
      run();
      expect(feet(), lessThan(onTheFloor));
    });

    testWidgets('from a chase has the sweat flying off him', (tester) async {
      await openLevel(tester);
      world.player.position.setValues(5.5, 5.5);
      addMan(-3).enter(HunterState.chasing);
      run();
      expect(world.awareness, Awareness.chased);
      expect(shows(ItemSprite.sweat), isTrue);
    });

    testWidgets('after somebody has the hunter kicking up dust too', (
      tester,
    ) async {
      await openLevel(tester);
      final hunter = addMan(3);
      bool hasDust() => inSight().any(
        (sprite) => sprite.frame == art.item(ItemSprite.puff),
      );
      expect(hasDust(), isFalse);
      hunter.enter(HunterState.chasing);
      expect(hasDust(), isTrue);
    });
  });

  testWidgets('a rival about to strike draws himself up under his arm', (
    tester,
  ) async {
    await openLevel(tester);
    final rival = addMan(2);
    final height = onlyStanding().height;
    rival.windUp = 0.3;
    final standing = inSight().where((sprite) => !sprite.isFlat).toList();
    expect(
      standing.singleWhere((sprite) => sprite.sheet != null).height,
      greaterThan(height),
    );
    expect(
      standing.map((sprite) => sprite.frame),
      contains(art.item(ItemSprite.swoosh)),
    );
  });

  testWidgets('a stone from a slingshot shows in the air', (tester) async {
    await openLevel(tester);
    world.stones.add(
      Stone(
        position: ahead(3),
        towards: world.player.position,
        by: HunterProfile.slink,
        damage: 15,
      ),
    );
    expect(onlyStanding().frame, art.item(ItemSprite.stone));
  });

  testWidgets('a ball in flight leaves its shadow on the ground', (
    tester,
  ) async {
    await openLevel(tester);
    final ball =
        ThrownBall(
            from: world.player.position,
            target: ahead(3),
            targetHeight: 0,
            facing: world.player.angle,
          )
          ..position.setFrom(ahead(3))
          ..height = 0;
    world.balls.add(ball);
    final onGround = onlyStanding().bottom;

    ball.height = 0.8;
    expect(onlyStanding().bottom, lessThan(onGround));
    expect(inSight().where((sprite) => sprite.isFlat), hasLength(1));
  });

  testWidgets('the exit sign lights up once the errands are done', (
    tester,
  ) async {
    await openLevel(
      tester,
      rows: const ['######', '#P..X#', '######'],
      errands: const [
        Errand(
          item: PickupType.keys,
          objective: 'Find the keys',
          reply: Message('Mrs Kaur', 'Good.'),
        ),
      ],
    );
    expect(onlyStanding().frame, art.item(ItemSprite.closedExit));

    world.remainingErrands.clear();
    expect(onlyStanding().frame, art.item(ItemSprite.openExit));
  });

  testWidgets('what the level is dressed with stands where it was put', (
    tester,
  ) async {
    art = (await tester.runAsync(GameArt.paint))!;
    addTearDown(art.dispose);
    sprites = LevelSprites(art);
    world = GameWorld(
      const LevelDefinition(
        name: 'Dressed',
        briefing: '',
        debriefing: '',
        exit: 'door',
        errands: [],
        theme: LevelTheme.frontYard,
        rows: ['######', '#P...#', '######'],
        dressing: LevelDressing(rows: ['......', '...i..', '......']),
      ),
    )..player.angle = 0;
    final props = inSight().where((sprite) => sprite.isProp).toList();
    expect(props, hasLength(1));
    expect(props.single.depth, closeTo(2, 1e-9));
    expect(props.single.depthSlack, greaterThan(0));
  });

  testWidgets('sprites are reused from one frame to the next', (tester) async {
    await openLevel(tester);
    addMan(2);
    addMan(5);
    final before = inSight().toSet();
    expect(inSight().toSet(), before);
  });

  testWidgets('far sprites come first, under nearer ones', (tester) async {
    await openLevel(tester);
    addMan(2);
    addMan(5);
    final standing = inSight().where((sprite) => !sprite.isFlat);
    expect([for (final sprite in standing) sprite.depth], [5, 2]);
  });
}
