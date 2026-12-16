# Android Build and Device Test Notes

## Current state
The game project is configured for landscape orientation and includes an initial four-zone multi-touch control implementation. It has not yet been exported or tested on a physical Android device.

## Build preparation
1. Install a stable Godot 4 release compatible with the project.
2. Install the Android SDK and JDK versions recommended by that Godot release.
3. In Godot Editor Settings, configure the Android SDK path and Java SDK path.
4. Install the matching Godot export templates.
5. Create an Android export preset and choose the required package identifier and signing settings.
6. Export a debug APK for private device testing.

Do not copy SDK/JDK version numbers from unrelated tutorials: use the versions supported by the exact Godot release selected for this project.

## Touch controls
Four joystick zones are placed at the screen corners. Four ability buttons sit inward from those corners. A Pause button is displayed during play so touchscreen players can open the pause menu without a keyboard. Each movement pointer is tracked independently, so one finger should not steal another player's active joystick.

## Device validation
- Test 1, 2, 3, and 4 player control configurations.
- Confirm the phone reports enough simultaneous touch points for the selected player count.
- Check that touch points remain assigned to the same player until release.
- Check ability taps while other fingers are moving.
- Test screen cutouts, safe areas, and different landscape aspect ratios.
- Test with the device's actual touch hardware; emulator results are not sufficient.

## Known limitations
- Touch-zone anchors now derive from the Android safe-area rectangle while retaining the 1280×720 logical viewport. Physical-device validation is still required across notches, rounded corners, and 20:9 aspect ratios.
- Basic gamepad support assigns connected controllers to players in connection order. The left stick moves, X activates the ability, and Start pauses. Hot-plug reassignment and remapping are not yet implemented.
- No APK build or physical-device test has been completed.


## Current Android integration
- The project remains landscape at a 1280×720 logical viewport, uses `canvas_items` stretching with `expand`, and keeps GL Compatibility for broad Android GPU support.
- The frame-rate cap is configured to 60 FPS. This is a target cap, not a verified performance result; profile on the actual target phone.
- Mouse emulation from touch is disabled so touch interactions are not duplicated as mouse clicks.
- `AndroidPlatform` is registered as an autoload. It handles Android system Back, screen-awake behavior, safe-area measurements, and short haptic pulses.
- The main HUD and Pause control are positioned using the safe-area rectangle. The playfield and touch zones still need validation on phones with cutouts and unusual aspect ratios.
- Player colours and headgear are saved in `user://stickdorm_cosmetics.cfg`.

## Export preset permission
In the Android export preset, enable **Vibrate** under Permissions before exporting. The permission is not embedded by the source script alone. No export preset, APK, signing key, or Android SDK path is committed by this change.
