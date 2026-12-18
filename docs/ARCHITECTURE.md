# Runtime Architecture

## Main scene
`scenes/main.tscn` remains the entry point and attaches `scripts/main.gd`. The main controller owns lobby/results flow, mode-specific rules, scoring, HUD, arena bounds, and Android platform integration.

## InputRouter
`scripts/input_router.gd` is a reusable input component. It owns:
- All four original keyboard movement layouts and per-player ability keys.
- Gamepad connection-order movement and X-button ability mapping.
- Keyboard/gamepad/touch direction arbitration.
- The established 0.22 gamepad dead zone and 1.0 direction cap.
- Four independent touch pointer slots, origin tracking, and joystick vectors.
- Touch joystick and ability hit routing with bounds checks against supplied player slots.
- Explicit touch-state reset between rounds.

The current keyboard layouts, connection-order controller assignment, ability buttons, touch-zone positions, and two-player diagonal layout are compatibility constraints. Do not change them without a dedicated control redesign and regression update.

## PlayerController
`scripts/player_controller.gd` is a reusable movement/timer component. It owns:
- Stun, ability cooldown, dash, hop, laser-lock, leap-guard and bump-lock timer decay.
- Stun braking at 1700 units/s².
- Acceleration at 2600 units/s².
- Turning at 5400 units/s² when the requested direction opposes the current velocity.
- Neutral friction at 2800 units/s², so a released stick always stops the player.
- The Leap Guard arc height used to draw an airborne player.

Mode-specific movement modifiers, ability effects, collision response, and arena clamping intentionally remain in `main.gd` until their behaviour has broader regression coverage.

## ModeProfiles
`scripts/mode_profiles.gd` is the single source of truth for minigame identity. Each of the fifteen modes declares its display name, round duration, player facing objective, accent colour and ruleset. The main controller reads durations from here and the HUD reads names, objectives and accents from here, so adding a mode no longer means editing three separate tables.

## GameFeel
`scripts/game_feel.gd` owns feedback state for the whole game: trauma based screen shake, hit stop, particle bursts, impact rings and floating score text. The main controller owns drawing, this class owns timing and budgets. Particle, ring and popup counts are capped so low memory Android devices keep a stable frame budget.

## Frame pacing
The simulation step is clamped to `MAX_FRAME_STEP` (0.05 s) in `main.gd`. A long frame from a device hitch must never teleport a player, collapse a whole floor or skip a round.

## Regression strategy
`tests/regression.gd` is a dependency-free Godot SceneTree test runner. CI executes it after project import and main-scene startup.

Every test declares a minimum number of assertions it must execute. The runner counts the assertions that actually ran and **fails the build when a test executed fewer than its floor**, because a runtime error inside a test function aborts that function silently and used to produce a clean PASS report. Each floor is set to the count the test executes today, so an aborted test can never hide behind a green build. When coverage grows, raise the floor in the same commit.

Current coverage includes:
- All four keyboard layouts, ability-key/gamepad-button mappings, keyboard/gamepad/touch priority, controller dead-zone behaviour, and diagonal normalisation.
- Independent touch pointer assignment, ability tap routing, release isolation, safe slot bounds, and reset.
- Player timer decay, stun braking, acceleration, and neutral friction.
- Two-player touch layout and one-shot ability consumption.
- Tie-aware placement points and Party Cup accumulation.
- Laser Sweeper, Color Pad Freeze, Ghost Tag, and Bumper Ring timeout ranking.
- Character roster order, positive base stats, deep-copy isolation, and wrapped lookup.
- Headless integration launch plus one simulated gameplay frame for all 15 minigames, including automatic two-player duel sizing.
- Mode profiles: fifteen unique names, playable durations, player facing objectives and distinct accent colours.
- The round clock: every minigame starts with the duration declared by its profile.
- Game feel: shake decay and limits, hit stop, particle and popup budgets and expiry.
- Touch dead zone, response curve, stick recentering and deflection limits.
- Movement response: turning must bite harder than acceleration, friction must stop a released player.
- Leap Guard: the hop arc peaks mid leap and the player is protected while airborne.

Expand tests before moving additional responsibilities out of the main controller. Physical Android testing remains mandatory for multitouch, safe areas, frame pacing, controller behaviour, and touch feel.
