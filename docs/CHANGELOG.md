# Changelog

All notable changes to StickDorm Party are recorded here. The project follows a simple rule: **a change is only listed as done when it has been verified by a build or a test.**

## [Unreleased] - Gameplay overhaul, phase 1 and 2

### Added

- `scripts/game_feel.gd`: a feedback bus with trauma based screen shake, hit stop, bounded particle bursts, impact rings and floating score text.
- `scripts/mode_profiles.gd`: one profile per minigame with display name, round duration, player facing objective, accent colour and ruleset.
- **Leap Guard**: every character ability is now a short airborne leap that cannot be hit.
- **Global round clock**: every minigame now has a hard time limit declared by its profile.
- **Rooftop collapse**: the floor opens on its own after a grace period and the crack timer shortens as the round runs out.
- **Impact feedback**: screen shake, hit stop, particle bursts and floating text on bumps, hits and eliminations.
- Five new procedural sound effects: jump, countdown, bump, eliminate, pickup.
- **Touch dead zone, response curve and origin recentering.**
- **Frame delta clamp** so a device hitch cannot teleport a player or skip a round.
- `tools/benchmark.gd` for headless per mode performance measurement.
- `tools/screenshot.gd` for deterministic reference captures under a virtual display.
- The regression runner now counts assertions per test and **fails the run when a test executed fewer assertions than expected**.
- The CI workflow now fails on script errors in the import, smoke and test steps.

### Changed

- Movement retuned: acceleration 1100 to 2600 u/s², braking 900 to 2800 u/s², turning uses a 5400 u/s² rate, stun braking 650 to 1700 u/s².
- Round durations moved into the mode profiles. Crumbling Rooftop and Hot Potato Crown gained a real clock.
- Every mode now shows its objective in the HUD and carries its own accent colour.
- The HUD shows a countdown for the modes that previously had no visible timer.

### Fixed

- **The regression suite could report PASS while executing nothing.** Untyped array literals assigned to typed Color Circuit properties aborted the scene test on its first statement.
- Crumbling Rooftop could run forever.
- Duplicate accent colour between Bumper Ring Push and Relay Crate Rush.

## [0.1.0] - Baseline

- 15 minigames, Color Circuit, three round Party Cup, four character roster.
- Android debug export pipeline, headless CI validation, regression suite.