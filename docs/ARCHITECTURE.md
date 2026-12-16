# Runtime Architecture

## Main scene
`scenes/main.tscn` remains the entry point and attaches `scripts/main.gd`. The main controller owns lobby/results flow, mode-specific rules, scoring, HUD, arena bounds, and Android platform integration.

## InputRouter
`scripts/input_router.gd` is a reusable input component. It owns:
- Keyboard/gamepad/touch direction arbitration.
- The established 0.22 gamepad dead zone and 1.0 direction cap.
- Four independent touch pointer slots, origin tracking, and joystick vectors.
- Touch joystick and ability hit routing.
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
`tests/regression.gd` is a dependency-free Godot SceneTree test runner. CI executes it after project import and main-scene startup. Expand tests before moving additional responsibilities out of the main controller. Physical Android testing remains mandatory for multitouch, safe areas, frame pacing, and touch feel.
