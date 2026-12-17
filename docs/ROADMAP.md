# Production Roadmap

## Stage 1 — Core prototype
- [x] Godot 4 project skeleton.
- [x] Four character data profiles.
- [x] Fifteen integrated minigame modes and a three-round Party Cup.
- [x] Enforce exactly two players for all duel modes.
- [x] Add tie-aware 3–2–1–0 placement scoring across the expanded roster.
- [x] Shared-screen player movement and basic HUD.
- [x] Headless CI validation for project import, main-scene startup, and regression tests.
- [ ] Run every mode through manual gameplay acceptance on desktop and Android.

## Stage 2 — Reusable architecture
- [ ] Split player controller, input router, lobby, game manager, and minigame rules into independent scripts/scenes.
- [x] Add pause menu, resume, restart, rematch, and return-to-menu actions.
- [x] Add three-round Party Cup progression and cumulative 3–2–1–0 placement scoring with tie sharing.
- [x] Add regression coverage for input arbitration, pause lifecycle, ability buffering, player-count preference, score ties, mode launch, and selected mode edge cases.
- [ ] Expand gameplay simulation tests to cover scoring, collision, end conditions, and reset behaviour in every mode.
- Add consistent collision layers and knockback rules.
- Add richer original sprite art and animation states.

## Stage 3 — Android input
- [x] Implement initial multi-touch pointer-ID ownership for each player control zone.
- [x] Position HUD and touch controls using the Android display safe-area rectangle (physical-device validation remains pending).
- [x] Add initial gamepad discovery, connection-order player assignment, left-stick movement, X ability, and Start pause.
- [ ] Add controller hot-plug reassignment and per-player remapping.
- [ ] Test simultaneous touch limits on target phones and gracefully cap player slots where needed.

## Stage 4 — Minigame polish
- [ ] Rooftop: tile warning animation, falling feedback, arena variants, spectator state.
- [ ] Meteor: object pooling, hazard balancing, clear hit feedback, round-end scoreboard.
- [ ] Crown: transfer grace window, tag-back protection, fuse escalation, spectator state.
- [x] Add tournament/cup mode and match rotation.
- [x] Give Twin Switch Sprint mirrored checkpoint routes with equal first-checkpoint distances.

## Stage 5 — Release readiness
- [x] Add settings for volume, mute, frame-rate cap, visual detail, VSync, vibration, and touch sensitivity.
- [x] Save player cosmetics and lobby player-count preference locally.
- [x] Add an original procedural background soundtrack.
- [ ] Add gameplay sound effects and richer character animation.
- [ ] Profile performance on low-memory Android devices.
- [ ] Verify debug APK export, installation, and play on real devices.
- [ ] Complete accessibility, remappable controls, privacy, store compliance, and release checklist.

No paid services, paid assets, public deployment, or purchases are part of the approved baseline.
