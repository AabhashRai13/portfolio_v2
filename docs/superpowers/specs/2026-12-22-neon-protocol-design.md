# Neon Protocol: Design

A browser-playable first-person shooter inside the portfolio. Section numbers below match the original brief, so the plan can cite them.

## Requirements (from the brief)

1. **Technical.** Flutter, Dart and Flame. A custom raycasting renderer on Flutter Canvas. `vector_math` where needed, `flame_audio` for sound. No Unity, Unreal, Three.js, JavaScript game engines or iframes. The whole game runs inside a Flame `GameWidget`, works in Flutter Web release builds, and preserves the portfolio's architecture and design.
2. **Concept.** Original futuristic FPS. The player is trapped in an abandoned cybernetic research facility overrun by hostile robots: survive, collect energy cells, reach the extraction point. Dark industrial rooms, neon cyan and red light, metallic walls, textured floors, atmospheric fog, retro-futuristic look, energy blasters, original robots, smooth animation, strong visual feedback.
3. **Rendering.** 2.5D, entirely in Dart: grid levels, DDA raycasting, perspective-projected textured walls, distance shading, ceiling and floor, fish-eye correction, configurable field of view, depth buffer for sprite occlusion, billboard enemies, animated environmental objects, distance fog, camera bob, weapon sway, configurable render resolution. Must feel first-person, not top-down.
4. **Controls.** Desktop: WASD move, mouse or mouse drag look, left click fire, R reload, Shift sprint, E interact, Escape pause and release focus, M minimap. Mobile: virtual joystick, touch-drag look, fire, reload and sprint buttons. Keyboard input only while the game is focused.
5. **Combat.** Multiple energy weapons, ammunition and reloading, hit detection with wall occlusion, recoil, muzzle flashes, impact particles, hit markers, damage indicators, health and shield, health and ammunition packs.
6. **Enemies.** Scout (fast, light), Guardian (slow, durable), Sentinel (ranged). State machine: idle, patrol, detect player, chase, attack, take damage, destroyed. They navigate around walls and attack only with line of sight.
7. **Levels.** Research Facility, Reactor Chamber, Cybernetic Command Centre. Corridors, connected rooms, interactive doors, pickups, encounters, extraction points. Difficulty rises level by level.
8. **Interface.** HUD: crosshair, health, shield, ammunition, current weapon, score, minimap, objective. Flutter overlays: main menu, controls, pause, settings, game over, mission completed, high scores. Settings: sensitivity, volume, graphics quality, reduced motion.
9. **Portfolio integration.** Playable preview card on the projects page, dedicated route, embedded and expanded modes, responsive layout, lazy-loaded game assets, automatic pause on leaving, proper disposal, local high scores, restart, clear way back. No unrelated portfolio changes.
10. **Performance.** 60 FPS on capable desktop browsers: configurable ray count, texture caching, reusable buffers, frustum and distance culling, efficient collision, limited particles, delta-time movement, adaptive quality, no needless widget rebuilds.
11. **Process.** Incremental, modular, null-safe. Rendering, game logic, input, entities and UI kept apart. No placeholders. Verified compiling and playable in a browser.

## Decisions

| Question | Decision | Why |
| --- | --- | --- |
| How to draw pixels | `Canvas.drawVertices` with textured quads: one per wall column, one per floor row, runs of columns per sprite | A floor row has constant depth and a wall column constant distance, so plain linear texture mapping is exact. A release-build spike spent 0.3 ms (p95 0.5 ms) of Dart time per frame at 480 columns. No per-pixel buffer upload. |
| Where rules live | `domain/` is pure Dart (plus `vector_math`): no Flutter, no Flame | Matches the repo's layering and makes the whole game testable without a browser. |
| Art and sound | Textures and robots painted by code at load; sounds synthesised by a Dart tool into small WAV files | Original, licence-free, tiny download. |
| Download cost | Flame, the engine and the art sit behind a Dart deferred import | Visitors who never play download almost nothing extra. |
| Route | `/work/neon-protocol`, a child of Work | Deep-linkable, and Back leads to Work. |
| Preview card | On `/work/all`, above the grid. From 720 px wide, Play runs the real game inside the card; narrower screens open the route. | The brief asks for a *playable* card, but a phone-width card is too small to play in. |
| Embedded and expanded | The route shows the game under the site's top bar; Expand fills the window | Same `GameWidget` throughout, so expanding never restarts the run. |
| Running dry | The Pulse Blaster has unlimited reserve ammunition | The player can never be stuck without a weapon. |
| Added controls | 1, 2, 3 switch weapon; arrow keys also move and turn; mobile gets Swap and a contextual Use button | Several weapons and doors need them. |
| Interactive objects | Doors, plus single-use shield chargers on walls | Covers "doors and objects". |

## Out of scope

Online leaderboards, player names, save games mid-level, gamepads, multiplayer, vertical aiming.
