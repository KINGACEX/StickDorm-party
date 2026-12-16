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
- Stun, ability cooldown, dash, hop, and laser-lock timer decay.
- Stun braking at 650 units/s².
- Acceleration at 1100 units/s².
- Neutral friction at 900 units/s².

Mode-specific movement modifiers, ability effects, collision response, and arena clamping intentionally remain in `main.gd` until their behaviour has broader regression coverage.

## Regression strategy
`tests/regression.gd` is a dependency-free Godot SceneTree test runner. CI executes it after project import and main-scene startup. Current coverage includes:
- All four keyboard layouts, ability-key/gamepad-button mappings, keyboard/gamepad/touch priority, controller dead-zone behaviour, and diagonal normalisation.
- Independent touch pointer assignment, ability tap routing, release isolation, safe slot bounds, and reset.
- Player timer decay, stun braking, acceleration, and neutral friction.
- Two-player touch layout and one-shot ability consumption.
- Tie-aware placement points and Party Cup accumulation.
- Laser Sweeper, Color Pad Freeze, Ghost Tag, and Bumper Ring timeout ranking.
- Character roster order, positive base stats, deep-copy isolation, and wrapped lookup.
- Headless integration launch plus one simulated gameplay frame for all 15 minigames, including automatic two-player duel sizing.

Expand tests before moving additional responsibilities out of the main controller. Physical Android testing remains mandatory for multitouch, safe areas, frame pacing, controller behaviour, and touch feel.
