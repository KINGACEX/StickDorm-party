# Android Build and Device Test Notes

## Current state
The project has a Godot 4.3 Android Debug export preset in `export_presets.cfg`. The preset targets landscape, includes ARMv7 and ARM64, and enables Vibrate and Wake Lock permissions. GitHub Actions installs matching export templates, a JDK, and Android SDK packages, then attempts a private debug APK export. A successful APK is not confirmed until the workflow's export and artifact-upload steps pass. Physical-device testing remains outstanding.

## Automated build
The workflow is `.github/workflows/godot-validation.yml`. It:
1. Imports the project and validates scripts.
2. Starts the main scene headlessly.
3. Runs `tests/regression.gd`.
4. Installs Godot 4.3 Android export templates.
5. Installs OpenJDK 17 and Android SDK components compatible with Godot 4.3.
6. Creates a temporary debug signing key, exports the APK, and uploads it as a short-lived private artifact.

The signing key is generated during CI and is not committed to the repository. This is a private debug build, not a release-signed store package.

## Manual build preparation
1. Install Godot 4.3 and its matching export templates.
2. Install OpenJDK 17 and the Android SDK packages recommended for Godot 4.3.
3. In Godot Editor Settings, configure the Java SDK and Android SDK paths.
4. Open the project and select the `Android Debug` export preset.
5. Export a debug APK for private device testing.

Do not mix export templates from a different Godot version. For the Godot 4.3 build, use the matching 4.3 stable templates and SDK platform/build-tools supported by that release.

## Touch controls
Four joystick zones are placed at the screen corners. Four ability buttons sit inward from those corners. A Pause button is displayed during play so touchscreen players can open the pause menu without a keyboard. Each movement pointer is tracked independently, so one finger should not steal another player's active joystick. Pausing clears active virtual joystick pointers and queued ability taps.

## Device validation
- Test 1, 2, 3, and 4 player control configurations.
- Confirm the phone reports enough simultaneous touch points for the selected player count.
- Check that touch points remain assigned to the same player until release.
- Check ability taps while other fingers are moving.
- Test screen cutouts, safe areas, and different landscape aspect ratios.
- Test with the device's actual touch hardware; emulator results are not sufficient.
- Verify installation, launch, audio, haptics, pause/resume, and sustained frame pacing on the target phone.

## Known limitations
- Touch-zone anchors derive from the Android safe-area rectangle while retaining the 1280×720 logical viewport. Physical-device validation is still required across notches, rounded corners, and 20:9 aspect ratios.
- Basic gamepad support assigns connected controllers to players in connection order. The left stick moves, X activates the ability, and Start pauses. Hot-plug reassignment and remapping are not yet implemented.
- The frame-rate cap is set to 60 FPS; sustained 60 FPS has not been measured on the target device.

## Current Android integration
- The lobby includes Quick Play, a three-round Party Cup tournament, 15 original minigames, Color Circuit, player-count selection, four character previews, per-player character/colour/headgear selectors, and Settings. The menu is hosted inside a vertical ScrollContainer so smaller phone viewports can reach lower controls.
- Branding includes a wordmark on the loading splash and lobby plus Android launcher/adaptive icon assets.
- Two bundled CC0 music assets provide a menu theme and an arcade track; source and licence notes are in `assets/audio/README.md`. The arcade playlist currently contains one imported track, so more varied music and actual listening tests remain follow-up work.
- The project remains landscape at a 1280×720 logical viewport, uses `canvas_items` stretching with `expand`, and keeps GL Compatibility for broad Android GPU support.
- Mouse emulation from touch is enabled so standard Godot GUI controls receive Android taps. Keep this enabled unless all GUI controls are replaced with native touch handling; otherwise buttons, selectors and settings may not respond.
- `AndroidPlatform` is registered as an autoload. It handles Android system Back, screen-awake behaviour, safe-area measurements, and short haptic pulses.
- The main HUD and Pause control are positioned using the safe-area rectangle. The playfield and touch zones still need validation on phones with cutouts and unusual aspect ratios.
- Player colours, headgear, and the lobby player-count preference are saved locally.
- Vibrate and Wake Lock permissions are already enabled in the committed Android export preset.
