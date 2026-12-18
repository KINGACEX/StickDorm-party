# Local Development Environment

This note records the development toolchain that has been verified for StickDorm Party, together with the exact commands used to import, test, and export the project without a desktop editor. It complements `docs/ANDROID_BUILD.md`, which describes the CI build and the manual steps for a machine that already has Godot installed.

## Verified toolchain

| Component | Version | Notes |
| --- | --- | --- |
| Godot Engine | 4.3.stable.official.77dcf97d8 | Official Linux headless binary. Matches `config/features` in `project.godot`. |
| Export templates | 4.3.stable | Must match the engine build exactly. Mixed versions break Android export. |
| OpenJDK | 17 | Required by the Godot 4.3 Android exporter and by `apksigner`. |
| Android SDK | platform `android-34`, `build-tools 34.0.0` | `platform-tools` is installed for `adb`. |
| Debug keystore | generated locally, RSA 2048 | Never committed. Regenerated per machine. |

All components are free and open source. No paid service is required for import, testing, or a debug APK.

## Commands

Run these from the repository root.

```sh
# 1. Import the project and validate every script.
godot --headless --editor --path . --quit

# 2. Launch the main scene headlessly for a short smoke test.
godot --headless --path . --quit-after 3

# 3. Run the regression suite.
godot --headless --path . --script res://tests/regression.gd

# 4. Export a signed Android debug APK.
godot --headless --path . --export-debug "Android Debug" build/android/StickDormParty-debug.apk
```

For step 4 the exporter needs the Java and Android SDK paths in the editor settings, plus a debug keystore:

```sh
export ANDROID_HOME="<android-sdk>"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="<path>/stickdorm-debug.keystore"
export GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android
```

The keystore is created once per machine with `keytool -genkeypair`. It stays outside the repository.

## Verified results

The following were run end to end on Linux against commit `84d31d46` on 2026-12-18:

| Check | Result |
| --- | --- |
| Project import and script validation | Exit code 0, no script errors |
| Headless main-scene startup | Exit code 0 |
| Regression suite | `REGRESSION TESTS: PASS`, no runtime errors |
| Android debug export | Exit code 0, APK signed by `apksigner` |

The exported debug APK contains the `arm64-v8a` and `armeabi-v7a` libraries requested by the `Android Debug` preset. `x86` and `x86_64` remain disabled. Install it with `adb install` and confirm that it launches on a physical device before trusting a local build.

## Regression suite integrity

The regression runner is a plain `SceneTree` script, so a runtime error inside a test function aborts that function without failing the run. An aborted function leaves the failure list empty, and the suite still prints `REGRESSION TESTS: PASS`.

This hid real coverage. `scripts/color_circuit.gd` declares `player_names` as `Array[String]` and `discard_pile` as `Array[Dictionary]`. Assigning an untyped array literal to either property raises `Invalid assignment of property or key`, which aborted `_test_color_circuit_scene()` before any of its assertions ran. The card rules were verified by `_test_color_circuit_rules()`, but the scene-level behaviour, including hand sizes, deck depletion, Skip, Reverse, Draw Two, Swap, Wild Four, discard recycling, and round completion, was never executed by CI.

The fix assigns through a typed local variable. The scene assertions now run, and the underlying card rules pass unchanged.

When adding tests, keep the suite honest:

- Give every typed array property a typed local instead of an untyped literal.
- Count executed assertions per test function and fail the run when a count drops, so an aborted function cannot pass silently.
- Treat a green run as unproven until the assertion count confirms the expected coverage executed.

## Credentials

No token, keystore, or other credential belongs in this repository. Store GitHub tokens in a secret manager and reference them through the environment. The CI workflow generates its own temporary signing key and uploads the APK as a short-lived private artifact.
