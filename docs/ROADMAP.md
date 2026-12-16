# Production Roadmap

## Stage 1 — Core prototype
- [x] Godot 4 project skeleton.
- [x] Four character data profiles.
- [x] Three original party minigame prototypes.
- [x] First two-player duel vertical slice: Mirror Tug and Twin Switch Sprint.
- [x] First additional party mode: Bumper Ring Push.
- [x] Second additional party mode: Relay Crate Rush.
- [x] Third additional party mode: Ricochet Dodge.
- [x] Fourth additional party mode: Color Pad Freeze.
- [x] Add original Ghost Tag infection-survival mode with runner escape and ghost attack abilities.
- [x] Add Laser Sweeper Hop with a rotating beam, timed hop ability, and hit-based elimination.
- [x] Complete all fourteen supplied minigame concepts with Gem Hoard Scramble, Ghost Lantern Tag, Wall Bounce Volley, and Shockwave Stand-Off.
- [x] Enforce exactly two players for all duel modes.
- [x] Add tie-aware 3–2–1–0 placement scoring across the expanded roster.
- [x] Shared-screen player movement and basic HUD.
- [ ] Complete headless CI validation for the final expanded roster and resolve any parser/runtime issues.
- [ ] Run every mode through manual gameplay acceptance on desktop and Android.

## Stage 2 — Reusable architecture
- [ ] Split player controller, input router, lobby, game manager, and minigame rules into independent scripts/scenes.
- [x] Add pause menu, resume, restart, rematch, and return-to-menu actions.
- [x] Add three-round Party Cup progression and cumulative 3–2–1–0 placement scoring with tie sharing.
- [ ] Add further state-transition regression tests.
- Add consistent collision layers and knockback rules.
- Add original sprite art and animation states.

## Stage 3 — Android input
- [x] Implement initial multi-touch pointer-ID ownership for each player control zone.
- [x] Position HUD and touch controls using the Android display safe-area rectangle (physical-device validation remains pending).
- [x] Add initial gamepad discovery, connection-order player assignment, left-stick movement, X ability, and Start pause.
- [ ] Add controller hot-plug reassignment and per-player remapping.
- [x] Add initial safe-area layout for HUD and touch controls; broader aspect-ratio QA remains pending.
- Test simultaneous touch limits on target phones and gracefully cap player slots where needed.

## Stage 4 — Minigame polish
- Rooftop: tile warning animation, falling feedback, arena variants, spectator state.
- Meteor: object pooling, hazard balancing, clear hit feedback, round-end scoreboard.
- Crown: transfer grace window, tag-back protection, fuse escalation, spectator state.
- [x] Add tournament/cup mode and match rotation.

## Stage 5 — Release readiness
- Settings, audio controls, remappable controls, local save preferences.
- Performance profiling on low-memory Android devices.
- APK build and install tests on real devices.
- Accessibility, privacy, store compliance, and release checklist.

No paid services, paid assets, public deployment, or purchases are part of the approved baseline.
