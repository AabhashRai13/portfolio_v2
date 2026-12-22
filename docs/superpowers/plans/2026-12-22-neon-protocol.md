# Neon Protocol Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Neon Protocol, a complete three-level raycast FPS, to the portfolio at `/work/neon-protocol`, with a playable card on `/work/all`.

**Architecture:** One new feature slice, `lib/features/neon_protocol/`, following the repo's `data / domain / presentation` split. The game rules are pure Dart in `domain/`. `presentation/engine/` holds a Flame game that draws the world with `Canvas.drawVertices` and feeds input in. A `ChangeNotifier` controller owns the session and its screens. Everything that imports Flame loads through a deferred import.

**Tech Stack:** Flutter 3.47.7 (web), Dart 3.13, flame ^1.38.2, flame_audio ^2.12.2, vector_math ^2.4.4, go_router 16, get_it 8, equatable 2, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-22-neon-protocol-design.md`

## Global Constraints

- `domain/` imports only `dart:*`, `vector_math` and `equatable`. No Flutter, no Flame.
- Only files under `presentation/engine/` and `presentation/views/neon_protocol_game_view.dart` import Flame. No other file may import those, except the loader through `deferred as`.
- `package:flame/game.dart` exports a 32-bit `Matrix4` that clashes with Flutter's: import it with `hide Matrix4` where both are used. Use `Vector2` from `package:vector_math/vector_math.dart`, the type Flame uses.
- No Unity, Unreal, Three.js, JavaScript game engines or iframes. Browser APIs go through `dart:js_interop` behind a stub/web conditional import, as in `lib/core/services/tap_sound/`.
- Code reads like a book: clear names, small functions, comments only for a non-obvious why. Lints: `very_good_analysis`; `flutter analyze` must report no new issues.
- Portfolio chrome (page, card) uses `HomePalette` and `SiteText`. In-game colours live only in `presentation/engine/art/neon_palette.dart`.
- No AI-template patterns: no eyebrow kickers, no pills, no stat rows, no gradient text. Tap targets are at least 48 px. Copy never says "Flutter developer".
- No overflow at 375×812, 768×1024 and 1440×900.
- Work in a worktree on branch `feat/neon_protocol`, cut from `perf/inline-bootstrap` (3212f73), whose deploy versioning Task 12 extends. PRs target `development`, after that branch has merged. Copy this plan, its spec and the gitignored `lib/keys.dart` into the worktree; never commit `keys.dart`.
- The main checkout holds uncommitted landing work that also edits `app_router.dart`. Leave it alone; keep the router change to one import and one child route so the later merge is trivial.
- Where a test below is sketched as a name or a comment, write it out in full with those values.
- Commits carry no Claude or AI trailer.
- World units are grid cells. Angle 0 faces +x and grows clockwise on the map (row index is +y). Forward is `(cos a, sin a)`, screen right is `(-sin a, cos a)`.

## Review Focus

1. Pointer lock refused or missing (Safari, or Chrome's cooldown just after Esc): dragging still turns the view and the game stays playable. Pinned in Task 9.
2. Focus lost while a key is held: the game pauses, and resuming does not keep walking. Pinned in Task 9.
3. Corrupt or blocked `localStorage`: default settings and an empty score table, no crash. Pinned in Task 8.
4. Sound blocked, missing or failing: the game runs silently. Pinned in Task 11.
5. A long frame hitch, such as returning to the tab: nobody passes through a wall. Pinned in Task 2.

## File Map

All under `lib/features/neon_protocol/` unless noted. Tests mirror these paths under `test/features/neon_protocol/`.

| Path | Responsibility |
| --- | --- |
| `domain/entities/{tile_type,level_definition,weapon_type,enemy_type,pickup_type}.dart` | Fixed game data |
| `domain/entities/{game_settings,high_score}.dart` | Saved values |
| `domain/repositories/{game_settings_repository,high_score_repository}.dart` | Storage contracts |
| `domain/simulation/{level_grid,door,ray_caster,collision}.dart` | World geometry |
| `domain/simulation/{player,player_intent,weapon_inventory,shot,pickup}.dart` | Player and combat |
| `domain/simulation/{enemy,enemy_brain,flow_field,energy_bolt}.dart` | Enemies |
| `domain/simulation/{game_world,game_event}.dart` | One running level |
| `data/levels/{research_facility,reactor_chamber,command_centre,campaign}.dart` | Maps |
| `data/repositories/{local_game_settings_repository,local_high_score_repository}.dart` | `localStorage` |
| `presentation/controllers/{neon_protocol_controller,hud_state}.dart` | Session, screens, HUD values |
| `presentation/engine/neon_protocol_game.dart` | The `FlameGame` |
| `presentation/engine/rendering/{quad_batch,camera_view,render_detail,scene_renderer,sprite_renderer,weapon_renderer,particle_pool,screen_effects,minimap_renderer,adaptive_quality}.dart` | Drawing |
| `presentation/engine/art/{neon_palette,wall_textures,robot_sprites,item_sprites,game_art}.dart` | Painted textures |
| `presentation/engine/input/{game_input,pointer_lock,pointer_lock_stub,pointer_lock_web}.dart` | Input |
| `presentation/engine/audio/{game_sound,game_audio}.dart` | Sound |
| `presentation/views/{neon_protocol_page,neon_protocol_loader,neon_protocol_game_view}.dart` | Route page, deferred loader, `GameWidget` host |
| `presentation/widgets/hud/*.dart`, `presentation/widgets/overlays/*.dart`, `presentation/widgets/touch_controls.dart`, `presentation/widgets/neon_protocol_card.dart` | Flutter UI |
| `tool/generate_neon_audio.dart`, `assets/audio/neon_protocol/*.wav` | Sounds (repo root) |

Modified: `pubspec.yaml`, `pubspec.lock`, `lib/app/router/app_routes.dart`, `lib/app/router/app_router.dart`, `lib/app/di/service_locator.dart`, `lib/features/projects/presentation/views/all_projects_page.dart`, `test/helpers/site_test_harness.dart`, `test/app/router/app_router_test.dart`, `.github/workflows/main.yml`, `web/.htaccess`, `README.md`.

---

### Task 1: Level grid and ray casting

**Files:** Create `tile_type`, `level_definition`, `level_grid`, `door`, `ray_caster`; tests `domain/level_grid_test.dart`, `domain/ray_caster_test.dart`. Modify `pubspec.yaml`.

**Interfaces, produces:**
- `enum TileType { floor, steelWall, neonWall, hazardWall, serverWall, shieldCharger, door, extraction }`, `bool get isWall` (the four walls and the charger).
- `enum LevelTheme { facility, reactor, command }`
- `class LevelDefinition { const LevelDefinition({required String name, required String briefing, required LevelTheme theme, required double difficulty, required int parSeconds, required List<String> rows}) }`
- `enum SpawnType { player, scout, guardian, sentinel, energyCell, health, ammo, arcRepeater, railLance }`, `class Spawn { SpawnType type; int x; int y; Vector2 get centre; }`
- `class LevelGrid { factory LevelGrid.parse(List<String> rows); int width, height; TileType tileAt(int x, int y); Door? doorAt(int x, int y); Iterable<Door> get doors; List<Spawn> spawns; bool blocks(int x, int y); }`. Outside the map is `steelWall`. `blocks` is true for walls and impassable doors.
- `class Door { final int x, y; double openness; bool get isPassable; void open(); void update(double dt, {required bool occupied}); }`
- `class RayHit { double distance, textureU; TileType tile; int cellX, cellY; bool crossedVertical; }`, mutable so one instance is reused.
- `bool castRay(LevelGrid grid, double x, double y, double dirX, double dirY, RayHit out, {double maxDistance = 24})`
- `bool hasLineOfSight(LevelGrid grid, Vector2 from, Vector2 to)`

**Map legend:** `.` floor, `#` steel, `N` neon, `R` hazard, `T` server, `S` shield charger, `D` door, `X` extraction, `P` player, `s` scout, `g` guardian, `t` sentinel, `c` energy cell, `h` health, `a` ammo, `r` Arc Repeater, `l` Rail Lance. Spawn letters parse as floor. An unknown letter, uneven rows, or anything but one `P` throws `FormatException`.

- [ ] **Step 1: Create the worktree and add packages.** Use superpowers:using-git-worktrees. Run `flutter pub add flame:^1.38.2 flame_audio:^2.12.2 vector_math:^2.4.4`. Expected: 13 changed dependencies, no others upgraded.
- [ ] **Step 2: Write the failing tests**

```dart
const room = ['#####', '#P..#', '#...#', '#..cN', '#####'];

test('parses tiles and spawns', () {
  final grid = LevelGrid.parse(room);
  expect(grid.tileAt(4, 3), TileType.neonWall);
  expect(grid.tileAt(3, 3), TileType.floor);
  expect(grid.tileAt(-1, 9), TileType.steelWall);
  expect(grid.spawns.map((s) => s.type),
      [SpawnType.player, SpawnType.energyCell]);
  expect(grid.spawns.first.centre, Vector2(1.5, 1.5));
});
test('rejects a map without exactly one player', () {
  expect(() => LevelGrid.parse(['###', '#.#', '###']), throwsFormatException);
});
test('a ray reports distance, wall and texture position', () {
  final hit = RayHit();
  expect(castRay(LevelGrid.parse(room), 1.5, 3.25, 1, 0, hit), isTrue);
  expect(hit.distance, closeTo(2.5, 1e-6));
  expect(hit.tile, TileType.neonWall);
  expect(hit.textureU, closeTo(0.25, 1e-6));
});
test('distance is perpendicular, so a flat wall has no fish-eye', () {
  final hit = RayHit();
  final grid = LevelGrid.parse(room);
  for (final k in [-0.3, 0.0, 0.3]) {
    castRay(grid, 1.5, 2.5, 1, k, hit);
    expect(hit.distance, closeTo(2.5, 1e-6));
  }
});
test('a door blocks when closed and lets rays through when open', () {
  final grid = LevelGrid.parse(['#####', '#PD.#', '#####']);
  final hit = RayHit();
  castRay(grid, 1.5, 1.5, 1, 0, hit);
  expect(hit.tile, TileType.door);
  expect(hit.distance, closeTo(1.0, 1e-6)); // the panel sits mid-cell
  expect(hasLineOfSight(grid, Vector2(1.5, 1.5), Vector2(3.5, 1.5)), isFalse);
  grid.doorAt(2, 1)!
    ..open()
    ..update(1, occupied: false);
  castRay(grid, 1.5, 1.5, 1, 0, hit);
  expect(hit.tile, TileType.steelWall);
  expect(hasLineOfSight(grid, Vector2(1.5, 1.5), Vector2(3.5, 1.5)), isTrue);
});
test('an open door closes after 4 s, but never on someone', () {
  final door = LevelGrid.parse(['#####', '#PD.#', '#####']).doorAt(2, 1)!
    ..open()
    ..update(1, occupied: false)
    ..update(4, occupied: true);
  expect(door.isPassable, isTrue);
  door
    ..update(4, occupied: false)
    ..update(1, occupied: false);
  expect(door.openness, 0);
});
```

- [ ] **Step 3:** Run `flutter test test/features/neon_protocol/domain`. Expected: FAIL, files not found.
- [ ] **Step 4: Implement.** DDA over cells. `distance` is the ray parameter: a multiple of the direction vector's length, not Euclidean. That is what removes fish-eye when the caller passes `forward + right * k`. In a door cell, advance half a cell along the crossed axis; if that point is still inside the cell and its texture position is at least `openness`, it is a hit with `textureU = position - openness`; otherwise keep walking. Doors take 0.5 s to open, are passable from `openness >= 0.8`, and stay open 4 s. Treat a zero direction component as an infinite step.
- [ ] **Step 5:** Run the same command. Expected: PASS.
- [ ] **Step 6:** Commit `feat(neon): add level grid and DDA ray casting`.

### Task 2: Player movement and collision

**Files:** Create `player`, `player_intent`, `collision`; tests `domain/player_test.dart`, `domain/collision_test.dart`.

**Interfaces:**
- Consumes: `LevelGrid.blocks`.
- Produces: `Vector2 moveCircle(LevelGrid grid, Vector2 position, Vector2 delta, {double radius = 0.25})`
- `class PlayerIntent { double forward, strafe, turn; bool sprint, fire, reload, interact; int? weaponSlot; void clearOneShots(); void clear(); }`. `forward` and `strafe` are -1 to 1; `turn` is radians to apply this step. One-shots are `turn`, `reload`, `interact`, `weaponSlot`.
- `class Player { Player({required Vector2 position, double angle = 0}); Vector2 position; double angle, bobPhase, speed; void move(PlayerIntent intent, LevelGrid grid, double dt); }`, with `walkSpeed = 3.0`, `sprintSpeed = 4.8`.

- [ ] **Step 1: Write the failing tests**

```dart
test('slides along a wall instead of sticking', () {
  final end = moveCircle(grid, Vector2(1.3, 1.5), Vector2(-0.5, 0.4));
  expect(end.x, closeTo(1.25, 1e-3));
  expect(end.y, closeTo(1.9, 1e-3));
});
test('a huge step cannot pass through a wall', () {
  final end = moveCircle(grid, Vector2(1.5, 1.5), Vector2(40, 0));
  expect(end.x, lessThan(4));
});
test('diagonal movement is no faster than straight', () {
  final player = Player(position: Vector2(1.5, 1.5));
  final intent = PlayerIntent()..forward = 1..strafe = 1;
  player.move(intent, openField, 0.1);
  expect(player.position.distanceTo(Vector2(1.5, 1.5)), closeTo(0.3, 1e-3));
});
test('sprint applies only when moving forward', () {
  final player = Player(position: Vector2(5.5, 5.5));
  player.move(PlayerIntent()..forward = -1..sprint = true, openField, 0.1);
  expect(player.position.x, closeTo(5.2, 1e-3));
});
```

`grid` is Task 1's `room`; `openField` is a 12×12 empty room in `test/features/neon_protocol/helpers/test_levels.dart`.

- [ ] **Step 2:** Run `flutter test test/features/neon_protocol/domain`. Expected: the new tests FAIL.
- [ ] **Step 3: Implement.** `moveCircle` splits the delta into steps no longer than `radius`, and resolves x then y in each. `bobPhase` advances with distance walked.
- [ ] **Step 4:** Run again. Expected: PASS.
- [ ] **Step 5:** Commit `feat(neon): add player movement and collision`.

### Task 3: Textured raycast renderer, walkable in the browser

**Files:** Create `quad_batch`, `camera_view`, `render_detail`, `scene_renderer`, `neon_palette`, `wall_textures`, `game_art`, `neon_protocol_game`, `neon_protocol_game_view`, `neon_protocol_loader`, `neon_protocol_page`; tests `presentation/engine/camera_view_test.dart`, `presentation/engine/scene_renderer_test.dart`, `presentation/neon_protocol_loader_test.dart`. Modify the two router files and `app_router_test.dart`.

**Interfaces, produces:**
- `class QuadBatch { QuadBatch(int capacity); void add(double left, double top, double right, double bottom, {required double u0, v0, u1, v1, required int color, bool alongRow = false}); void draw(Canvas canvas, Paint paint); }`. `draw` empties the batch and disposes its `Vertices`. `alongRow` interpolates both u and v from left to right (floors); otherwise u goes across and v down.
- `class CameraView { void update({required Size size, required double fovDegrees, required Player player, double horizonShift = 0}); double x, y, forwardX, forwardY, focalLength, planeHalfWidth, horizon; ({double depth, double screenX}) project(double worldX, double worldY); }`
- `class RenderDetail { final int rayCount, floorRows, maxParticles; static const low = (240, 90, 60), medium = (360, 140, 120), high = (640, 220, 200) }` as const instances.
- `class SceneRenderer { SceneRenderer(GameArt art); Float32List get depth; void render(Canvas canvas, Size size, LevelGrid grid, CameraView camera, RenderDetail detail, LevelTheme theme, double time); }`. `depth` has one entry per column.
- `class GameArt { static Future<GameArt> paint(); void dispose(); }` caches every texture and its `ImageShader` paint.
- `NeonProtocolGame({required LevelGrid grid, required Player player})`; Task 8 replaces these parameters with the controller.
- `class NeonProtocolLoader extends StatefulWidget { const NeonProtocolLoader({Future<void> Function()? load, WidgetBuilder? builder}) }`: progress, then the game; on failure "The game could not load." with a "Reload page" button. `load` and `builder` default to the deferred library and exist for tests.
- `AppRoutes.neonProtocolSegment = 'neon-protocol'`, `AppRoutes.neonProtocol = '$work/$neonProtocolSegment'`.

**Projection:**
- `focalLength = max(width / (2 * tan(fov / 2)), 0.6 * height)`, so portrait phones keep a usable view. `planeHalfWidth = width / (2 * focalLength)`.
- Column `i` casts `forward + right * planeHalfWidth * (2 * (i + 0.5) / rayCount - 1)`. Wall height is `focalLength / distance`, centred on `horizon`.
- A floor or ceiling row at screen `y` has `distance = 0.5 * focalLength / |y - horizon|`; its texture runs between the world points seen at the left and right screen edges.

**Fog and light:** clear to the theme's fog colour. Vertex alpha is `exp(-0.16 * distance)`, blended with `BlendMode.modulate`; behind each wall column draw an opaque fog-coloured quad first so the floor does not show through. Skip anything beyond 24 cells. Vertical-side walls get 0.78 brightness. Vertex tint adds cyan or red from neon and hazard walls within 3 cells, computed once per cell at level load.

**Textures:** 64×64, painted with `PictureRecorder`: one horizontal strip atlas for walls (steel panels with rivets, cyan neon strip, red hazard stripes, server rack, shield charger, door) and separate repeating floor and ceiling tiles per theme. Neon, server lights and the charger have two frames that swap with `time`, which are the animated environmental objects.

- [ ] **Step 1: Write the failing tests**

```dart
test('a point straight ahead lands mid-screen at its depth', () {
  final camera = CameraView()
    ..update(size: const Size(800, 450), fovDegrees: 70,
        player: Player(position: Vector2(1.5, 1.5)));
  final p = camera.project(4.5, 1.5);
  expect(p.depth, closeTo(3, 1e-4));
  expect(p.screenX, closeTo(400, 1e-2));
  expect(camera.project(4.5, 2.5).screenX, greaterThan(400));
});
testWidgets('fills the depth buffer with a flat wall', (tester) async {
  // Paint GameArt inside tester.runAsync, then render `room` facing its
  // east wall from (1.5, 2.5) into a PictureRecorder.
  for (final d in renderer.depth.take(RenderDetail.low.rayCount)) {
    expect(d, closeTo(2.5, 1e-4));
  }
});
testWidgets('a failed download offers a reload', (tester) async {
  await tester.pumpWidget(MaterialApp(home: NeonProtocolLoader(
    load: () async => throw StateError('stale part file'))));
  await tester.pump();
  expect(find.text('The game could not load.'), findsOneWidget);
  expect(find.text('Reload page'), findsOneWidget);
});
```

For the wall test, use `planeHalfWidth` small enough (fov 20) that every column meets the east wall. In `app_router_test.dart` add `'/work/neon-protocol shows the game page'`, expecting one `NeonProtocolPage`.

- [ ] **Step 2:** Run `flutter test test/features/neon_protocol test/app/router`. Expected: the new tests FAIL.
- [ ] **Step 3: Implement.** For now the page is `SiteTopBar` above the loader, and the game handles W, A, S, D and the left/right arrows directly on a hard-coded 16×16 test level. Task 9 replaces that input and Task 6 the level.
- [ ] **Step 4:** Run again. Expected: PASS.
- [ ] **Step 5: See it in the browser.** Add a `neon-protocol` entry to the worktree's untracked `.claude/launch.json`: `flutter run -d web-server --web-port 8090 --release`. Open `/work/neon-protocol`. Expected: textured walls, floor and ceiling fade into fog, walking slides along walls, straight walls stay straight at the screen edges, no console errors.
- [ ] **Step 6:** Commit `feat(neon): render textured levels with a Flame raycaster`.

### Task 4: Weapons, shots, damage and pickups

**Files:** Create `weapon_type`, `weapon_inventory`, `shot`, `pickup_type`, `pickup`; modify `player`; tests `domain/weapon_inventory_test.dart`, `domain/shot_test.dart`, `domain/player_health_test.dart`.

**Interfaces, produces:**
- `enum WeaponType { pulseBlaster, arcRepeater, railLance }` with these fields:

| | label | damage | interval | clipSize | startReserve | maxReserve | reloadSeconds | range | spread |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pulseBlaster | Pulse Blaster | 20 | 0.28 | 12 | null | null | 1.1 | 24 | 0.01 |
| arcRepeater | Arc Repeater | 9 | 0.09 | 40 | 120 | 240 | 1.6 | 18 | 0.045 |
| railLance | Rail Lance | 90 | 1.0 | 4 | 8 | 20 | 2.0 | 24 | 0 |

- `enum FireOutcome { fired, empty, notReady }`
- `class WeaponInventory { WeaponInventory(); WeaponType get current; int get clip; int? get reserve; bool get isReloading; double get reloadProgress; bool owns(WeaponType t); void collect(WeaponType t); bool select(WeaponType t); FireOutcome tryFire(); bool startReload(); void addAmmo(); void update(double dt); WeaponInventory copy(); }`. A null reserve is unlimited. `addAmmo` adds one clip to each owned limited weapon. Switching cancels a reload.
- `abstract interface class ShotTarget { Vector2 get position; double get radius; bool get canBeHit; }`
- `class ShotResult { final double distance; final ShotTarget? target; final Vector2 point; }`, `ShotResult resolveShot({required LevelGrid grid, required Vector2 origin, required double angle, required double range, required Iterable<ShotTarget> targets})`
- `enum PickupType { energyCell, health, ammo, arcRepeater, railLance }`, `class Pickup { PickupType type; Vector2 position; bool collected; }`
- On `Player`: `double health = 100, shield = 50; WeaponInventory weapons; bool get isAlive; void takeDamage(double amount); void recover(double dt); bool collect(PickupType type);`. `collect` returns false when it would do nothing.

- [ ] **Step 1: Write the failing tests**

```dart
test('fires, empties, then reloads from reserve', () {
  final weapons = WeaponInventory()..collect(WeaponType.railLance)
    ..select(WeaponType.railLance);
  for (var i = 0; i < 4; i++) {
    expect(weapons.tryFire(), FireOutcome.fired);
    expect(weapons.tryFire(), FireOutcome.notReady);
    weapons.update(1);
  }
  expect(weapons.tryFire(), FireOutcome.empty);
  expect(weapons.startReload(), isTrue);
  weapons.update(2);
  expect((weapons.clip, weapons.reserve), (4, 4));
});
test('the Pulse Blaster never runs dry', () {
  expect(WeaponInventory().reserve, isNull);
});
test('a wall stops a shot before the robot behind it', () {
  final result = resolveShot(grid: LevelGrid.parse(['######', '#P#.s#', '######']),
      origin: Vector2(1.5, 1.5), angle: 0, range: 24,
      targets: [FakeTarget(Vector2(4.5, 1.5))]);
  expect(result.target, isNull);
  expect(result.distance, closeTo(0.5, 1e-3));
});
test('the nearest robot in line is hit', () { /* two FakeTargets at x 3.5
  and 5.5 in an open row: expect the one at 3.5 */ });
test('shield absorbs damage first', () {
  final player = Player(position: Vector2.zero())..takeDamage(60);
  expect((player.shield, player.health), (0, 90));
});
test('shield recovers after 4 s without damage, at 8 per second', () {
  final player = Player(position: Vector2.zero())..takeDamage(50);
  player.recover(4);
  expect(player.shield, 0);
  player.recover(1);
  expect(player.shield, closeTo(8, 1e-6));
});
test('a health pack is left alone at full health', () {
  final player = Player(position: Vector2.zero());
  expect(player.collect(PickupType.health), isFalse);
  player.takeDamage(80);
  expect(player.collect(PickupType.health), isTrue);
  expect(player.health, 95); // packs restore 25
});
```

- [ ] **Step 2:** Run `flutter test test/features/neon_protocol/domain`. Expected: new tests FAIL.
- [ ] **Step 3: Implement.** A shot is a ray against each target's circle, capped by the wall distance from `castRay` with a unit direction.
- [ ] **Step 4:** Run again. Expected: PASS.
- [ ] **Step 5:** Commit `feat(neon): add weapons, shots, damage and pickups`.

### Task 5: Enemies

**Files:** Create `enemy_type`, `enemy`, `enemy_brain`, `flow_field`, `energy_bolt`; tests `domain/flow_field_test.dart`, `domain/enemy_brain_test.dart`.

**Interfaces, produces:**
- `enum EnemyType { scout, guardian, sentinel }`:

| | health | speed | damage | attackRange | attackInterval | radius | score |
| --- | --- | --- | --- | --- | --- | --- | --- |
| scout | 40 | 2.6 | 8 | 1.1 | 0.8 | 0.25 | 100 |
| guardian | 160 | 1.1 | 22 | 1.5 | 1.5 | 0.4 | 250 |
| sentinel | 80 | 1.4 | 12 | 9 | 1.6 | 0.3 | 200 |

- `enum EnemyState { idle, patrol, detect, chase, attack, hurt, destroyed }`
- `class Enemy implements ShotTarget { Enemy({required EnemyType type, required Vector2 position, double difficulty = 1}); EnemyState state; double health, stateTime, facing; void takeDamage(double amount); }`. `difficulty` multiplies health and damage. `canBeHit` is false once destroyed.
- `class FlowField { FlowField(LevelGrid grid); void rebuild(int targetX, int targetY); Vector2? directionFrom(Vector2 position); int distanceAt(int x, int y); }`: one breadth-first search shared by all enemies. Unreachable is null and -1.
- `class EnergyBolt { Vector2 position, velocity; double damage; bool spent; void update(double dt, LevelGrid grid); }`, speed 7.
- `sealed class EnemyAction`, with `MeleeStrike(double damage)` and `FireBolt(EnergyBolt bolt)`.
- `class EnemyBrain { EnemyBrain(math.Random random); EnemyAction? update(Enemy enemy, {required LevelGrid grid, required Player player, required FlowField field, required List<Enemy> others, required bool heardShot, required double dt}); }`

**Transitions:**
- idle to patrol after 1 to 3 s; patrol walks to a random open cell within 4 cells, then idles.
- idle or patrol to detect: sees the player (10 cells, 120° cone, line of sight) or hears a shot within 8 cells.
- detect to chase after 0.35 s.
- chase to attack: within `attackRange` with line of sight. Back to chase when either is lost. Chase to patrol after 5 s without line of sight.
- attack strikes once per `attackInterval`, the first after a 0.3 s wind-up. Line of sight is rechecked at the strike. A sentinel backs away when closer than 4 cells.
- any living state to hurt when damaged, for 0.18 s (guardians: only when one hit deals 40 or more), then chase.
- any to destroyed at zero health. A wreck neither moves nor blocks.

- [ ] **Step 1: Write the failing tests**

```dart
test('leads around a wall, never through it', () {
  final grid = LevelGrid.parse(['#####', '#P#.#', '#.#.#', '#...#', '#####']);
  final field = FlowField(grid)..rebuild(1, 1);
  expect(field.distanceAt(3, 1), 6);
  expect(field.directionFrom(Vector2(3.5, 1.5))!.y, greaterThan(0.9));
});
test('a closed door is not a path', () { /* player and enemy split by D:
  directionFrom is null; after opening and rebuild it points at the door */ });
test('sees, detects, chases, then attacks', () {
  // Scout 4 cells away in an open row, facing the player. Step 1/60 s.
  expect(statesVisited, containsAllInOrder([EnemyState.detect,
    EnemyState.chase, EnemyState.attack]));
});
test('never attacks through a wall', () {
  // Sentinel and player either side of a wall, 10 s of steps, heardShot true.
  expect(actions.whereType<FireBolt>(), isEmpty);
});
test('a sentinel fires a bolt that a wall stops', () { /* FireBolt within
  2.5 s in an open row; a bolt aimed at a wall ends spent */ });
test('damage staggers, and zero health destroys', () {
  final scout = Enemy(type: EnemyType.scout, position: Vector2(2.5, 1.5))
    ..takeDamage(10);
  expect(scout.state, EnemyState.hurt);
  scout.takeDamage(30);
  expect((scout.state, scout.canBeHit), (EnemyState.destroyed, false));
});
test('difficulty scales health', () {
  expect(Enemy(type: EnemyType.guardian, position: Vector2.zero(),
      difficulty: 1.5).health, 240);
});
```

- [ ] **Step 2:** Run `flutter test test/features/neon_protocol/domain`. Expected: new tests FAIL.
- [ ] **Step 3: Implement.** Enemies move with `moveCircle` and push apart when their circles overlap. With direct line of sight they steer straight at the player instead of along the field.
- [ ] **Step 4:** Run again. Expected: PASS.
- [ ] **Step 5:** Commit `feat(neon): add enemy navigation and state machine`.

### Task 6: World rules and three levels

**Files:** Create `game_event`, `game_world`, the four `data/levels` files; tests `domain/game_world_test.dart`, `data/campaign_test.dart`.

**Interfaces, produces:**
- `enum GameEventType { shotFired, emptyClip, reloadStarted, wallHit, enemyHit, enemyDestroyed, enemyAlerted, boltFired, playerHurt, pickupCollected, cellCollected, weaponCollected, doorOpened, chargerUsed, extractionUnlocked }`
- `class GameEvent { final GameEventType type; final Vector2 position; final WeaponType? weapon; final double bearing; }`. `bearing` is the attacker's direction relative to the player's view, for `playerHurt`.
- `enum WorldStatus { running, playerDestroyed, extracted }`, `enum Interaction { door, charger }`
- `class GameWorld { GameWorld(LevelDefinition level, {WeaponInventory? weapons, int score = 0, math.Random? random}); LevelDefinition level; LevelGrid grid; Player player; List<Enemy> enemies; List<EnergyBolt> bolts; List<Pickup> pickups; int score, cellsCollected, cellsTotal; double elapsed; WorldStatus status; Interaction? get availableInteraction; String get objective; void step(double dt, PlayerIntent intent); List<GameEvent> takeEvents(); }`
- `const List<LevelDefinition> campaign`

**Rules:**
- `step` clamps `dt` to 0.05 s and clears the intent's one-shots when done.
- Interact reaches the door or charger the player faces within 1.4 cells. A charger refills the shield once.
- Objective text: `Collect energy cells: 2 / 5`, then `Reach the extraction point`. The extraction tile only works once every cell is collected.
- Score: robots by type, 150 per cell, and on extraction `500 + 5 * max(0, parSeconds - elapsed)`, rounded.
- Rebuild the flow field only when the player changes cell or a door changes passability.

**Levels:** hand-drawn, each closed by walls, mostly 1 to 3 cell corridors joining rooms, each with at least two loops so enemies can flank.

| | Research Facility | Reactor Chamber | Cybernetic Command Centre |
| --- | --- | --- | --- |
| theme / difficulty / par | facility / 1.0 / 150 s | reactor / 1.25 / 210 s | command / 1.5 / 270 s |
| size | 24×24 | 28×28 | 32×32 |
| rooms / doors | 5 / 4+ | 6 / 6+ | 8 / 8+ |
| cells | 3 | 4 | 5 |
| scout / guardian / sentinel | 5 / 1 / 0 | 6 / 2 / 3 | 8 / 4 / 6 |
| health / ammo / chargers | 3 / 3 / 1 | 4 / 5 / 2 | 5 / 7 / 2 |
| weapon | Arc Repeater | Rail Lance | none |
| look | steel, cyan neon | hazard red, central core | server walls, both colours |

- [ ] **Step 1: Write the failing tests**

```dart
test('extraction needs every cell', () {
  final world = GameWorld(levelOf(['######', '#PXc.#', '######']));
  walkTo(world, x: 2.5);
  expect(world.status, WorldStatus.running);
  walkTo(world, x: 3.5);
  expect(world.takeEvents().map((e) => e.type),
      contains(GameEventType.extractionUnlocked));
  expect(world.objective, 'Reach the extraction point');
  walkTo(world, x: 2.5);
  expect(world.status, WorldStatus.extracted);
});
test('interact opens the door ahead', () { /* 'PD.': availableInteraction is
  door; one step with interact emits doorOpened */ });
test('destroying a scout scores 100', () { /* fire down an open row until
  enemyDestroyed; score == 100 */ });
test('weapons and score carry into the next level', () { /* construct with
  score: 300 and an inventory owning arcRepeater; both survive */ });

for (final level in campaign) {
  group(level.name, () {
    test('everything is reachable from the start', () { /* open all doors,
      FlowField from the player spawn: distanceAt >= 0 for every spawn and
      the extraction tile */ });
    test('every door sits between two opposite walls', () { ... });
    test('no robot sees the player at the start', () { ... });
  });
}
test('matches the level table', () { /* sizes and exact counts above */ });
test('names and order', () {
  expect(campaign.map((l) => l.name), ['Research Facility',
    'Reactor Chamber', 'Cybernetic Command Centre']);
});
```

`levelOf` and `walkTo` go in `test_levels.dart`. "Between two opposite walls" means `isWall` on both sides of one axis and not on the other.

- [ ] **Step 2:** Run `flutter test test/features/neon_protocol`. Expected: new tests FAIL.
- [ ] **Step 3: Implement**, then draw the maps until the campaign tests pass. Point `NeonProtocolGame` at `GameWorld(campaign.first)`.
- [ ] **Step 4:** Run again. Expected: PASS.
- [ ] **Step 5:** Commit `feat(neon): add world rules and three levels`.

### Task 7: Robots, weapons and visual feedback

**Files:** Create `robot_sprites`, `item_sprites`, `sprite_renderer`, `weapon_renderer`, `particle_pool`, `screen_effects`, `minimap_renderer`; modify `game_art`, `neon_protocol_game`; tests `presentation/engine/sprite_renderer_test.dart`, `presentation/engine/particle_pool_test.dart`.

**Interfaces, produces:**
- `List<({int start, int end})> visibleRuns({required Float32List depth, required int first, required int last, required double spriteDepth})`, end exclusive.
- `class SpriteRenderer { void render(Canvas canvas, Size size, GameWorld world, CameraView camera, Float32List depth, int columns, double time); }`
- `class ParticlePool { ParticlePool(int capacity); int get activeCount; void burst(Vector2 position, {required int count, required int color}); void update(double dt); }`: preallocated; when full, the oldest is reused.
- `class ScreenEffects { void onEvent(GameEvent event); void update(double dt); void render(Canvas canvas, Size size); double get recoil, shake; }`
- `class WeaponRenderer { void render(Canvas canvas, Size size, Player player, {required double recoil, required bool reducedMotion}); }`
- `class MinimapRenderer { bool visible; void render(Canvas canvas, Size size, GameWorld world); }`

- [ ] **Step 1: Write the failing tests**

```dart
test('a sprite is cut where a wall is nearer', () {
  final depth = Float32List.fromList([5, 5, 2, 2, 5]);
  expect(visibleRuns(depth: depth, first: 0, last: 5, spriteDepth: 3),
      [(start: 0, end: 2), (start: 4, end: 5)]);
});
test('particles never exceed the pool', () {
  final pool = ParticlePool(20)
    ..burst(Vector2.zero(), count: 50, color: 0xFFFFFFFF);
  expect(pool.activeCount, 20);
});
```

- [ ] **Step 2:** Run `flutter test test/features/neon_protocol/presentation`. Expected: new tests FAIL.
- [ ] **Step 3: Implement.**
  - Robots: 96×96 frames painted by code. Two walk frames, attack, hurt, and three break-up frames each. Scout: low two-legged machine with one cyan eye. Guardian: broad plated body with a red core. Sentinel: hovering turret with a ring and an amber lens.
  - Items: energy cell, health, ammo and weapon pickups that float and turn; bolts; a glowing extraction beam, red until unlocked, then cyan.
  - Sprites: skip those behind the camera or past 24 cells, sort far to near, draw one quad per visible run, tint toward the fog colour.
  - Weapon view: three distinct blasters, with bob and sway from `bobPhase`, recoil kick, reload dip and muzzle flash.
  - Effects: impact sparks, hit marker (red on a kill), an arc pointing at the attacker from `bearing`, red edge flash on damage, small shake.
  - Reduced motion: no bob, sway or shake; the damage flash fades at half strength.
  - Minimap: top right, 140 px (100 px under 600 px wide), showing only cells the player has been within 6 cells of. The crosshair is drawn here too, so aiming never rebuilds a widget.
- [ ] **Step 4:** Run again. Expected: PASS.
- [ ] **Step 5: Look in the browser.** Fight one of each robot. Expected: robots are hidden correctly behind corners and half-open doors, every effect above shows, no console errors.
- [ ] **Step 6:** Commit `feat(neon): draw robots, weapons and combat feedback`.

### Task 8: Session controller, settings and high scores

**Files:** Create `game_settings`, `high_score`, both repository contracts and implementations, `neon_protocol_controller`, `hud_state`; modify `service_locator.dart`, `site_test_harness.dart`, `neon_protocol_game`; tests `data/local_repositories_test.dart`, `presentation/neon_protocol_controller_test.dart`.

**Interfaces, produces:**
- `enum GraphicsQuality { auto, low, medium, high }`
- `class GameSettings extends Equatable { const GameSettings({double sensitivity = 1, double volume = 0.7, GraphicsQuality quality = GraphicsQuality.auto, bool? reducedMotion, double fieldOfView = 70}); GameSettings copyWith(...); }`. Null `reducedMotion` follows the system setting. Ranges: sensitivity 0.3 to 2.5, volume 0 to 1, field of view 60 to 95.
- `class HighScore extends Equatable { const HighScore({required int score, required int levelReached, required bool completed, required DateTime achievedAt}); }`
- `abstract class GameSettingsRepository { GameSettings read(); void write(GameSettings settings); }`
- `abstract class HighScoreRepository { List<HighScore> read(); List<HighScore> add(HighScore score); }`: best first, at most 10.
- `LocalGameSettingsRepository({Map<String, String> Function()? storage})` and `LocalHighScoreRepository(...)`: keys `neonProtocol.settings` and `neonProtocol.highScores`, default storage `html.window.localStorage`.
- `enum GameScreen { mainMenu, controls, settings, highScores, playing, paused, levelComplete, gameOver, campaignComplete }`
- `class HudState extends Equatable`: `health, shield, clip` (int), `reserve` (int?), `weapon`, `isReloading`, `score`, `objective`, `interaction`.
- `class NeonProtocolController extends ChangeNotifier { NeonProtocolController({required GameSettingsRepository settingsRepository, required HighScoreRepository highScoreRepository, List<LevelDefinition> levels = campaign}); GameScreen screen; GameWorld? world; PlayerIntent intent; int levelIndex; GameSettings settings; List<HighScore> highScores; ValueNotifier<HudState?> hud; void startNewGame(); void pause(); void resume(); void restartLevel(); void nextLevel(); void open(GameScreen screen); void back(); void quitToMenu(); void updateSettings(GameSettings settings); List<GameEvent> tick(double dt); }`

**Rules:** `tick` steps only while `playing`. `pause` clears the intent and does nothing unless `playing`. `open` accepts controls, settings and high scores, and `back` returns to the menu or pause screen they came from. `restartLevel` restores the score and weapons held when the level began. A score of zero is not recorded; game over and campaign completion each record once. `notifyListeners` fires on screen or settings changes only, never per frame.

- [ ] **Step 1: Write the failing tests**

```dart
test('keeps the ten best scores, best first', () { ... });
test('corrupt or blocked storage falls back to defaults', () {
  final corrupt = {'neonProtocol.highScores': '{oops',
    'neonProtocol.settings': '[]'};
  expect(LocalHighScoreRepository(storage: () => corrupt).read(), isEmpty);
  expect(LocalGameSettingsRepository(storage: () => corrupt).read(),
      const GameSettings());
  Map<String, String> blocked() => throw StateError('denied');
  expect(LocalHighScoreRepository(storage: blocked).add(score), [score]);
  LocalGameSettingsRepository(storage: blocked).write(const GameSettings());
});
test('pausing stops time and drops held input', () {
  controller..startNewGame()..intent.forward = 1..pause();
  final elapsed = controller.world!.elapsed;
  controller.tick(1);
  expect(controller.world!.elapsed, elapsed);
  expect(controller.intent.forward, 0);
});
test('settings opened from pause returns to pause', () { ... });
test('a finished level leads to the next, then to the end', () { /* two tiny
  levels: levelComplete, nextLevel, campaignComplete; one score recorded */ });
test('restarting restores the score and weapons from level start', () { ... });
test('the HUD notifies only when a value changes', () { /* 10 idle ticks
  after the first: hud listener not called */ });
```

- [ ] **Step 2:** Run `flutter test test/features/neon_protocol`. Expected: new tests FAIL.
- [ ] **Step 3: Implement.** Register both repositories as lazy singletons and the controller as a factory, in `service_locator.dart` and with in-memory storage in `registerSiteFakes`. `NeonProtocolGame` now takes `{required NeonProtocolController controller}`, calls `tick` from `update`, passes events to `ScreenEffects` and `ParticlePool`, and applies settings (`auto` quality means high until Task 13). Set `pauseWhenBackgrounded = false`: Flame would otherwise resume by itself when the tab returns.
- [ ] **Step 4:** Run `flutter test test/features/neon_protocol test/app`. Expected: PASS.
- [ ] **Step 5:** Commit `feat(neon): add game session, settings and high scores`.

### Task 9: Keyboard, mouse and touch

**Files:** Create `game_input`, the three `pointer_lock` files, `touch_controls`; modify `neon_protocol_game`, `neon_protocol_game_view`; tests `presentation/engine/game_input_test.dart`, `presentation/neon_protocol_focus_test.dart`, `presentation/touch_controls_test.dart`.

**Interfaces, produces:**
- `class PointerLock { bool get isLocked; Future<bool> request(); void release(); Stream<double> get horizontalMovement; Stream<bool> get changes; void dispose(); }`. The stub returns false and empty streams.
- `class GameInput { GameInput({required NeonProtocolController controller, required PointerLock pointerLock}); KeyEventResult onKeyEvent(KeyEvent event); void onPointerDown(PointerDownEvent event); void onPointerMove(PointerMoveEvent event); void onPointerUp(PointerEvent event); void toggleMinimap(); ValueListenable<bool> minimapVisible; void releaseAll(); void dispose(); }`

**Rules:**
- Keys: W, A, S, D and arrows (left and right turn), Shift, R, E, 1, 2, 3, M, Esc. While playing they return `handled`; every other key, and every key on any other screen, returns `ignored` so the site keeps working.
- Turning: 0.0025 rad per pixel × sensitivity.
- Mouse: the first left press while playing requests pointer lock. Locked: movement looks, left press fires. Refused or unsupported: dragging looks and a press fires, with no error shown.
- The browser swallows Esc when leaving pointer lock, so `changes` emitting false while playing calls `pause`.
- Focus loss, app lifecycle leaving `resumed`, and dispose all pause, release the lock and clear input. Resume requests the game's focus node again.
- Touch controls appear on Android and iOS, or after the first touch: a joystick bottom left (sprint at full push or by the Sprint button), look-drag anywhere else, and Fire, Reload, Sprint, Swap, Pause and a contextual Use button. They use raw `Listener`s so several fingers work at once.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('keys only reach the game while it is playing', (tester) async {
  expect(input.onKeyEvent(keyDown(LogicalKeyboardKey.keyW)),
      KeyEventResult.ignored);
  controller.startNewGame();
  expect(input.onKeyEvent(keyDown(LogicalKeyboardKey.keyW)),
      KeyEventResult.handled);
  expect(controller.intent.forward, 1);
  expect(input.onKeyEvent(keyDown(LogicalKeyboardKey.tab)),
      KeyEventResult.ignored);
});
testWidgets('dragging still looks around when pointer lock is refused', ...);
testWidgets('losing the lock pauses', ...);
testWidgets('losing focus with W held pauses, and resuming stands still', ...);
testWidgets('moving and firing with two fingers', ...);
```

Use a `FakePointerLock` with a settable `request` result and controllable streams. The focus test pumps the game view beside a `TextField`, holds W, focuses the field, then resumes.

- [ ] **Step 2:** Run `flutter test test/features/neon_protocol/presentation`. Expected: new tests FAIL.
- [ ] **Step 3: Implement.** The web version requests lock on the document element, awaits its promise and maps rejection to false.
- [ ] **Step 4:** Run again. Expected: PASS.
- [ ] **Step 5:** Commit `feat(neon): add keyboard, mouse and touch input`.

### Task 10: HUD and overlay screens

**Files:** Create `widgets/hud/game_hud.dart` and, in `widgets/overlays/`, `overlay_frame`, `main_menu_overlay`, `controls_overlay`, `pause_overlay`, `settings_overlay`, `game_over_overlay`, `mission_complete_overlay`, `high_scores_overlay`; modify `neon_protocol_game_view`; test `presentation/overlays_test.dart`.

**Interfaces, produces:** each overlay is `const XOverlay({required NeonProtocolController controller})`; `GameHud({required ValueListenable<HudState?> hud})`. The game view maps `controller.screen` to Flame's `overlayBuilderMap`, one overlay at a time, keyed by `GameScreen.name`, with the HUD shown while playing or paused.

**Settings overlay:** sliders for look sensitivity, volume and field of view over the ranges in Task 8; a Graphics choice of Auto, Low, Medium, High; a Reduced motion switch that starts at the system value. Changes apply and save at once.

**Copy:**
- Menu: "Neon Protocol", "Something woke the machines. Collect the energy cells and get out.", buttons Play, Controls, Settings, High scores.
- Pause: "Paused", buttons Resume, Restart level, Controls, Settings, Quit to menu.
- Game over: "Unit lost", the score, buttons Try again, High scores, Quit to menu.
- Mission completed: "Mission completed", the level name, score and time, button Next level. After level 3: "You made it out", buttons Play again, High scores, Quit to menu.
- High scores: rank, score, level reached, date. Empty: "No scores yet. Finish a run to set one."

- [ ] **Step 1: Write the failing tests:** Play leads to the HUD; pause, settings, back, resume; dragging the volume slider writes to the repository; the empty high-score text; reload shows "Reloading"; an unlimited reserve shows "∞"; and no overflow for all seven overlays at 375×400, 768×432 and 1080×608.
- [ ] **Step 2:** Run `flutter test test/features/neon_protocol/presentation/overlays_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement.** Dark panel, `SiteText` type, square cut corners. Cyan marks the primary action; red is only for danger. Overlays scroll when short. Each focuses its first button and can be worked by keyboard. Health and shield bars have `Semantics` values.
- [ ] **Step 4:** Run again. Expected: PASS.
- [ ] **Step 5:** Commit `feat(neon): add HUD and game screens`.

### Task 11: Sound

**Files:** Create `tool/generate_neon_audio.dart`, `assets/audio/neon_protocol/*.wav`, `game_sound`, `game_audio`; modify `pubspec.yaml`, `neon_protocol_game`; test `presentation/engine/game_audio_test.dart`.

**Interfaces, produces:**
- `enum GameSound { pulseShot, repeaterShot, lanceShot, emptyClip, reload, wallHit, enemyHit, enemyDestroyed, enemyAlert, boltShot, playerHurt, pickup, cell, door, charger, unlocked, missionComplete, gameOver, ambience }`, each with a `file` name in snake case.
- `GameSound? soundFor(GameEvent event)`
- `abstract interface class SoundPlayer { Future<void> load(GameSound sound); Future<void> play(GameSound sound, double volume); Future<void> startLoop(GameSound sound, double volume); Future<void> stopLoop(); Future<void> dispose(); }`, implemented by `FlameSoundPlayer` with one `AudioPool` per effect (at most 4 players) and `FlameAudio.loop` for ambience.
- `class GameAudio { GameAudio({required SoundPlayer player}); double volume; void unlock(); void onEvent(GameEvent event); void setPaused({required bool paused}); Future<void> dispose(); }`

- [ ] **Step 1: Write the failing tests:** every `GameEventType` maps to a sound; every `GameSound` has a file on disk; at volume 0 nothing plays; nothing loads before `unlock`; and with a player whose every method throws, `unlock`, `onEvent` and `dispose` all complete without an error.
- [ ] **Step 2:** Run `flutter test test/features/neon_protocol/presentation/engine/game_audio_test.dart`. Expected: FAIL.
- [ ] **Step 3: Write the tool.** It synthesises 16-bit mono 22,050 Hz WAV files from swept sines, square waves and filtered noise with decay envelopes; the ambience is a 6 s seamless loop. Run `dart run tool/generate_neon_audio.dart`. Expected: 19 files, under 600 KB in total. List `assets/audio/neon_protocol/` in `pubspec.yaml`.
- [ ] **Step 4: Implement playback.** `unlock` runs from the Play button's tap, since browsers need a gesture. Limit repeats of the same sound to one per 40 ms.
- [ ] **Step 5:** Run again. Expected: PASS.
- [ ] **Step 6:** Commit `feat(neon): add synthesised sound`.

### Task 12: Portfolio page and playable card

**Files:** Create `neon_protocol_card`; modify `neon_protocol_page`, `all_projects_page.dart`, `.github/workflows/main.yml`, `web/.htaccess`, `README.md`; tests `presentation/neon_protocol_page_test.dart`, `presentation/neon_protocol_card_test.dart`, additions to `all_projects_page_test.dart`.

**Interfaces, produces:** `NeonProtocolPage({WidgetBuilder? gameBuilder})`, `NeonProtocolCard({required VoidCallback onOpenFullGame, WidgetBuilder? gameBuilder})`; `gameBuilder` defaults to `NeonProtocolLoader` and exists for tests.

**Behaviour:**
- Embedded: `SiteTopBar`, a "Back to work" link, the title, then the game filling the remaining height, at most 1080 wide and 16:9.
- Expanded: only the game, filling the window. An Expand/Collapse button sits at the game's top left and never takes keyboard focus, so using it does not pause the game. Below `Breakpoints.tablet` the page starts expanded and Collapse shows the way back.
- Expanding must not restart the game: keep the game at the same place in the widget tree in both modes, changing only its siblings, padding and constraints.
- "Back to work" pops when it can, otherwise goes to `/work`.
- Card, above the All projects grid: poster, "Neon Protocol", "A first-person shooter I built in Flutter, running right here on the page.", a Play button and "Open full game". From `Breakpoints.tablet` Play swaps the poster for the live game; narrower, it opens the route. "Open full game" unmounts the live game first.

- [ ] **Step 1: Write the failing tests:** expanding keeps the same `State` for a stateful fake game; Back goes to `/work` from a deep link and pops when pushed; at 1440 Play builds the game once and not before; at 375 Play calls `onOpenFullGame`; "Open full game" removes the inline game; no overflow at the three constraint sizes. The existing All projects tests must pass unchanged.
- [ ] **Step 2:** Run `flutter test test/features/neon_protocol test/features/projects`. Expected: new tests FAIL.
- [ ] **Step 3: Implement.** Until Task 13 the poster is a painted dark panel with the title. Add the game to the README's feature list and folder tree.
- [ ] **Step 4: Keep deploys from mixing builds.** Deferred code ships as `main.dart.js_1.part.js`, which has no version in its URL and matches no cache rule, so a returning visitor could pair a new `main.dart.js` with an old part. In the workflow's `.htaccess` block, and in `web/.htaccess`, add:

```apache
            # Deferred parts have no hash in their URL, so always revalidate them.
            <FilesMatch "\.part\.js$">
                Header set Cache-Control "no-cache"
            </FilesMatch>
```

- [ ] **Step 5:** Run the full suite, `flutter test`, together with `flutter analyze`. Expected: all PASS, no new issues.
- [ ] **Step 6:** Commit `feat(neon): add the game page and playable project card`.

### Task 13: Adaptive quality and release verification

**Files:** Create `adaptive_quality`; modify `neon_protocol_game`; add `assets/projects/neon_protocol_poster.jpg`; test `presentation/engine/adaptive_quality_test.dart`.

**Interfaces, produces:** `class AdaptiveQuality { AdaptiveQuality({RenderDetail initial = RenderDetail.high}); RenderDetail get detail; void addFrame(double seconds); void reset(); }`

**Rules:** look at windows of 90 frames. A 95th percentile above 20 ms steps down one level. Below 17.5 ms for four windows in a row steps up one. After a step up that is undone, never try that level again until `reset`. Ignore frames over 250 ms. Used only when quality is `auto`.

- [ ] **Step 1: Write the failing tests:** slow frames step high to medium to low and stop there; steady 16.7 ms frames step back up after 360 frames; a single 2 s hitch changes nothing; an undone step up is not retried.
- [ ] **Step 2:** Run `flutter test test/features/neon_protocol/presentation/engine/adaptive_quality_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement.** Also add a frame readout (median and 95th percentile interval, Dart cost, rays) shown only when built with `--dart-define=NEON_STATS=true`.
- [ ] **Step 4:** Run again. Expected: PASS.
- [ ] **Step 5: Verify a release build the way CI ships it.** Build with `flutter build web --release --dart-define=NEON_STATS=true`, apply the workflow's `main.dart.js?v=<hash>` rewrite to the copy, and serve it with a fallback to `index.html`. Check in a visible browser window:
  - `main.dart.js_*.part.js` is not requested on `/`, `/work` or `/work/all`, and is requested on Play and on a deep link to `/work/neon-protocol`.
  - `main.dart.js` grew by less than 60 KB against a build of the base commit.
  - All three levels can be finished, from menu to "You made it out", and the score is still listed after a reload.
  - Pointer lock, Esc, tab switch, browser Back, expand and collapse, and restart all behave as specified.
  - A phone-sized touch window can move, look and fire.
  - At 1440×900 on high, the median frame interval is at most 16.8 ms during a fight in level 3. If not, profile before changing anything.
  - After opening and leaving the game five times, there are no console errors and no sound is still playing.
- [ ] **Step 6: Make the poster.** Capture a real level 2 fight at 1600×900, save as JPEG under 150 KB, and use it in the card.
- [ ] **Step 7:** Rebuild without the define. Run `flutter test` and `flutter analyze` together. Expected: all PASS, no new issues.
- [ ] **Step 8:** Commit `feat(neon): adapt quality to the device and add the poster`.
