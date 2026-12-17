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
- Laser Sweeper Hop: dodge a rotating laser beam and use a timed hop to avoid hits; three hits eliminate a player in a 60-second round.
- Gem Hoard Scramble: collect common gems for 1 point and rare golden gems for 3 points in a 60-second round.
- Ghost Lantern Tag: keep possession of a passing lantern to score seconds; contact transfers it to another player in a 60-second round.
- Every minigame awards placement points: 1st = 3, 2nd = 2, 3rd = 1, 4th = 0. Tied players share the points for their tied position, and the next position is skipped.
- Mirror Tug: two-player head-to-head core-pushing duel.
- Twin Switch Sprint: two-player sequential checkpoint race.
- Wall Bounce Volley: return a bouncing orb with a vertical paddle; first to five points wins.
- Shockwave Stand-Off: launch expanding shockwaves to knock opponents out of the arena; first to three ring-outs wins.
- Party Cup: a three-round tournament rotating through all minigames, with cumulative 3–2–1–0 placement points, tie sharing, and a final champion.
- Shared-screen playfield, basic HUD, ranked post-round results podium, and cumulative Party Cup standings.
- A redesigned, full-width party lobby with an animated four-character crew showcase, clear 2–4 player selection, individual character/colour/headgear setup, and a 3-column minigame selection grid.
- Animated stickman bodies during matches, plus distinct colour themes and subtle floor markings for different arena families.
- A saturated purple/cosmic menu art direction with original vector-drawn accents; no third-party game screenshots, logos, or extracted assets are used.
- Four keyboard layouts plus four independent touch joystick/action zones, with selectable character assignments.

## Run locally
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

Escape or a connected controller's Start button opens the pause menu during a match. On touchscreen devices, use the on-screen Pause button. Android system Back opens the pause menu during play, returns to the lobby from results, and asks for exit confirmation from the lobby. Resume, restart the round, or return to the lobby from pause. The results podium ranks players and highlights the current Party Cup leader. During a Party Cup, use Next Round to continue manually or Finish Match after the third round.

## Gamepad controls
The first connected controllers are assigned to players in connection order. Use the left stick to move and the X button to activate the character ability. Start opens the pause menu. Controller hot-plug reassignment and per-player remapping are not yet implemented.

## Reusable runtime systems
- `scripts/input_router.gd` centralises all four keyboard movement layouts, per-player ability keys, gamepad X ability mapping, keyboard/gamepad/touch priority, independent multi-touch pointers, safe touch-slot bounds, and touch-state reset.
- `scripts/player_controller.gd` centralises player timer decay, stun braking, acceleration, and friction while leaving mode-specific rules in the game controller.
- `scripts/character_data.gd` provides the original four-character roster and safe deep-copy selection.
- `tests/regression.gd` exercises input arbitration, all keyboard/action mappings, multitouch, movement constants, player state, tie-aware scoring, survival-mode rankings, character roster integrity, and launch integration checks plus one simulated gameplay frame for all 15 minigames.
- GitHub Actions validates project import, main-scene startup, and the headless regression suite.

## Project status
This is an early source prototype, not a finished release. The lobby, stickman animation and arena presentation have been upgraded with lightweight procedural vector art; gameplay environments and props remain intentionally simple while the core game systems are developed. Touchscreen multi-pointer controls are implemented as an initial prototype but still need real-device testing. Controller hot-plug reassignment and remapping, audio, character animations, additional settings screens and audio controls, Android export presets (including the Vibrate permission), and physical-device QA remain to be implemented. The Android platform helper now handles system Back, safe-area-aware HUD positioning, screen-awake behavior, and short haptic feedback. Android rendering remains on GL Compatibility for broader low-end device support; the project targets 60 FPS but this is not a measured performance guarantee. Initial connection-order gamepad assignment is available. The project is checked by automated Godot headless import, main-scene startup, and focused regression tests in GitHub Actions. Full gameplay acceptance and physical Android device testing remain pending.

## Original-IP boundary
The project uses original character concepts and code. It does not include Stickman Party proprietary assets, source code, branding, or extracted content.
