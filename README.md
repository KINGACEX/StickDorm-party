# StickDorm Party

An original Godot 4 local multiplayer party-game collection for Android-first development.

## First playable slice
- Four original characters: Pip, Bramble, Zuzu, and Mochi, with per-player colour and headgear selection saved locally.
- 2–4 local players with per-player character selection; all four duel modes automatically use exactly two players.
- Crumbling Rooftop: tile-collapse survival.
- Meteor Catch: 45-second star collection and hazard dodge.
- Hot Potato Crown: timed tag-and-keep-away elimination.
- Bumper Ring Push: a shrinking circular arena where players bump opponents beyond the boundary.
- Relay Crate Rush: collect crates from the arena and deliver them to your own colour-coded goal before the 60-second timer expires.
- Ricochet Dodge: survive a 50-second round of bouncing discs; three hits eliminate a player.
- Color Pad Freeze: reach the called colour pad every four seconds; three missed calls eliminate a player in a 48-second round.
- Ghost Tag: one player starts as a ghost; runners flee, ghosts can tag by contact or use a short-range directional pulse, and converted players join the ghost team. Runners escape by surviving 65 seconds.
- Laser Sweeper Hop: dodge a rotating beam and use a timed hop to avoid hits; three hits eliminate a player in a 60-second round.
- Gem Hoard Scramble: collect common gems for 1 point and rare golden gems for 3 points in a 60-second round.
- Ghost Lantern Tag: keep possession of a passing lantern to score seconds; contact transfers it to another player in a 60-second round.
- Every minigame awards placement points: 1st = 3, 2nd = 2, 3rd = 1, 4th = 0. Tied players share the points for their tied position, and the next position is skipped. Two- and three-player matches use the first two or three values respectively.
- Mirror Tug: two-player head-to-head core-pushing duel.
- Twin Switch Sprint: two-player sequential checkpoint race with mirrored routes. Both Mirror Tug and Twin Switch Sprint now have a 75-second limit with deterministic score/position tiebreakers, preventing stalled matches.
- Wall Bounce Volley: return a bouncing orb with a vertical paddle; first to five points wins.
- Shockwave Stand-Off: use expanding shockwave rings to push opponents beyond the arena; first to three ring-outs wins.
- Party Cup: a fixed three-round tournament (Crumbling Rooftop, Meteor Catch, and Hot Potato Crown) with cumulative placement points, tie sharing, and a final champion.
- Shared-screen playfield, basic HUD, ranked post-round results podium, and cumulative Party Cup standings.
- A redesigned party lobby with an animated four-character crew showcase, clear 2–4 player selection, individual character/colour/headgear setup, and a 3-column minigame selection grid.
- Color Circuit: an original 2–4 player local hot-seat card game with colour/number matching, skip, reverse, draw, wild, and random-swap cards; it uses its own original visual identity and does not reproduce third-party branding or assets.
- Animated stickman bodies during matches, plus distinct colour themes and subtle floor markings for different arena families.
- A saturated purple/cosmic menu art direction with original vector-drawn accents; no third-party game screenshots, logos, or extracted assets are used.
- Four keyboard layouts plus four independent touch joystick/action zones.

## Color Circuit rules\n- Each player starts with seven cards. Match the active colour, number, or action type; otherwise draw and pass.\n- Wild cards let the player choose the next colour. Draw-two and wild-four cards make the next player draw and lose that turn.\n- Reverse changes turn direction; Skip passes over the next player; Swap exchanges one random card with the next player.\n- The first player to empty their hand wins. The game uses local hot-seat turns with a private hand reveal step before each turn.\n\n## Run locally
1. Install Godot 4.3 or newer.
2. Clone or download this repository.
3. Open `project.godot` in Godot.
4. Press F6/F5 or Run Project.

## Keyboard controls
| Player | Movement | Ability |
|---|---|---|
| P1 | WASD | V |
| P2 | Arrow keys | Right Ctrl |
| P3 | IJKL | U |
| P4 | TFGH | R |

Escape or a connected controller's Start button opens the pause menu during a match. On touchscreen devices, use the on-screen Pause button. Android system Back opens the pause menu during play, resumes from the pause menu, returns to the lobby from results, and asks for exit confirmation from the lobby. Resume, restart the round, or return to the lobby from pause. The results podium ranks players and highlights the current Party Cup leader. During a Party Cup, use Next Round to continue manually or Finish Match after the third cup round.

## Gamepad controls
The first connected controllers are assigned to players in connection order. Use the left stick to move and the X button to activate the character ability. Start opens the pause menu. Controller hot-plug reassignment and per-player remapping are not yet implemented.

## Reusable runtime systems
- `scripts/input_router.gd` centralises all four keyboard movement layouts, per-player ability keys, gamepad X ability mapping, keyboard/gamepad/touch priority, independent multi-touch pointers, safe touch-slot bounds, and touch-state reset.
- `scripts/player_controller.gd` centralises player timer decay, stun braking, acceleration, and friction while leaving mode-specific rules in the game controller.
- `scripts/character_data.gd` provides the original four-character roster and safe deep-copy selection.
- `autoloads/music_manager.gd` generates an original procedural background soundtrack and manages Music/SFX volume buses.
- `autoloads/android_platform_helper.gd` handles Android Back, safe-area measurements, screen-awake behaviour, and short haptic pulses.
- `tests/regression.gd` exercises input arbitration, keyboard/action mappings, multitouch, movement constants, pause lifecycle, ability buffering, placement scoring, selected mode edge cases, character data, and launch integration checks for all 15 minigames.
- GitHub Actions validates project import, main-scene startup, and the headless regression suite, then attempts a private Android debug APK export.

## Project status
This remains an early source prototype, not a finished release. It includes a procedural vector lobby and character showcase, animated in-game stick figures, 15 integrated minigames, the separate Color Circuit card-table mode, a three-round Party Cup, local cosmetics and player-count preferences, a procedural soundtrack, and a settings screen. Gameplay arenas and props are still intentionally simple.

The settings screen covers master/music/SFX levels, mute, frame-rate cap, visual detail, VSync, vibration, and touch sensitivity. The soundtrack is procedural; a full set of gameplay sound effects is not yet implemented. Android export configuration is present in `export_presets.cfg`, including Vibrate and Wake Lock permissions. A private GitHub Actions workflow is being used to validate and export a debug APK; an installable artifact is not considered available until export and upload both pass.

Touchscreen multi-pointer controls and Android safe-area handling are implemented as an initial prototype but still require physical-device testing. Controller hot-plug reassignment, remapping, broader accessibility work, richer character animation, gameplay SFX, and low-memory device profiling remain outstanding. Android rendering uses GL Compatibility; 60 FPS is a configured cap, not a measured performance guarantee. The project has automated Godot import, main-scene startup, and regression checks. Full manual gameplay acceptance and physical Android QA remain pending. Color Circuit has automated deck/rule checks but still needs full human playtesting.

## Original-IP boundary
The project uses original character concepts and code. It does not include Stickman Party proprietary assets, source code, branding, or extracted content.
