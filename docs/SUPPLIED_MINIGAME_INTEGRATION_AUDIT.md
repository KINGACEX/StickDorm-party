# Supplied Mini-game Pack — Integration Audit

## Decision

The supplied scripts are a useful design reference, but they are **not a drop-in addition** to the current repository. The existing game is a single-scene, single-controller implementation in `scripts/main.gd`; it does not currently contain the proposed autoload, player scenes, arena scenes, or touch-controller class. Replacing the current entry point with the supplied scene manager would break the existing playable slice.

Integration will therefore be incremental: preserve the current build, implement and validate one new mode at a time, then extract shared systems only after the mode contracts are stable.

## Repository facts

- The configured entry point is `res://scenes/main.tscn`, which attaches `scripts/main.gd`.
- `project.godot` targets Godot 4.3 and has no `GameManager` autoload.
- The current controller is a dictionary-based player simulation in `main.gd`; there is no `PartyPlayer.tscn` or `party_player.gd`.
- Touch input is handled directly by `main.gd`; `FourPlayerCornerTouchController` is not present.
Ten supplied party modes and all four supplied duel modes are currently wired into the menu and draw/update loop; Ghost Tag is an additional original mode outside the supplied 14-mode pack.
- The supplied scene paths for the ten party games and four duels do not exist yet.

## Important corrections before using the supplied code

1. **Scene references:** all listed `.tscn` paths must be created before a scene-based rotation manager can load them. Adding only the `.gd` files will not create playable games.
2. **Autoload and class dependencies:** `GameManager`, `PartyPlayer`, `BaseMinigame`, and `FourPlayerCornerTouchController` must be registered or defined consistently. The current project has none of that scene architecture.
3. **Timer ownership:** the proposed manager owns a 70-second timer while Meteor Catch also maintains a separate 45-second timer. Pick one authoritative clock per mode; otherwise HUD and end conditions can disagree.
4. **Round completion:** several proposed modes call `end_current_round` from elimination and scoring paths. They need a single idempotent finish gate and deterministic tie handling.
5. **Meteor Catch:** the supplied version does not resolve a winner when the 70-second manager timer expires; its 12-star threshold can end the round early, and its per-player score dictionary assumes default player IDs.
6. **Rooftop:** the proposed `sudden_death_time` comment says 30 seconds after start, but the value 40 means sudden death begins with 40 seconds remaining. Confirm intended timing and align the comment/config.
7. **Touch controls:** the proposed base scene expects a named controller node and signals not found in this repository. It cannot connect to the existing corner controls without an adapter or a deliberate input-system migration.
8. **Player physics:** the proposed jump toggles collision-mask bit 2, but the supplied examples do not define a matching collision-layer contract. Jumping therefore cannot reliably bypass hazards until layers and hazard checks are explicitly specified.
9. **Duel assumptions:** the four duel scripts expect exactly two active players in several scoring paths. Their scenes and lobby rules must enforce that precondition, including when players are eliminated.
10. **Visual/runtime validation:** script parsing alone cannot verify collision behavior, scene wiring, touch ownership, round transitions, or Android performance.

## Proposed roster

### Party rotation — 10
1. Crumbling Rooftop
2. Meteor Catch
3. Hot Potato Crown
4. Bumper Ring Push
5. Relay Crate Rush
6. Ricochet Dodge
7. Color Pad Freeze
8. Laser Sweeper Hop
9. Gem Hoard Scramble
10. Ghost Lantern Tag

### Head-to-head — 4
1. Mirror Tug
2. Twin Switch Sprint
3. Wall Bounce Volley
4. Shockwave Stand-Off

The current playable roster contains all fourteen supplied concepts: ten party modes (Crumbling Rooftop, Meteor Catch, Hot Potato Crown, Bumper Ring Push, Relay Crate Rush, Ricochet Dodge, Color Pad Freeze, Laser Sweeper Hop, Gem Hoard Scramble, and Ghost Lantern Tag) plus four duels (Mirror Tug, Twin Switch Sprint, Wall Bounce Volley, and Shockwave Stand-Off). Ghost Tag is an additional original mode outside that supplied pack. All duel modes force exactly two players at match start. The game also includes a three-round Party Cup, tie-aware 3–2–1–0 placement scoring, a ranked results screen, player cosmetics, and initial Android platform handling.

## Integration sequence

- [ ] Define a shared mode contract: setup, update, draw, timer policy, finish condition, result ranking, and reset.
- [x] Enforce exactly two players when any duel mode starts, without changing four-player Party Cup behavior.
- [x] Implement Mirror Tug in the existing controller architecture as the first duel vertical slice.
- [x] Implement Twin Switch Sprint in the existing controller architecture; physical scoring/reset tests remain pending.
- [x] Add Relay Crate Rush as the second additional party mode; gameplay acceptance and physical QA remain pending.
- [x] Add Ricochet Dodge as the third additional party mode; gameplay acceptance and physical QA remain pending.
- [x] Add Color Pad Freeze as the fourth additional party mode; gameplay acceptance and physical QA remain pending.
- [x] Add Ghost Tag as an additional original party mode; gameplay acceptance and physical QA remain pending.
- [x] Add Laser Sweeper Hop as an additional original party mode; gameplay acceptance and physical QA remain pending.
- [x] Add Gem Hoard Scramble as the ninth supplied party mode; gameplay acceptance and physical QA remain pending.
- [x] Add Ghost Lantern Tag as the tenth supplied party mode; gameplay acceptance and physical QA remain pending.
- [x] Add Wall Bounce Volley as the third supplied duel; gameplay acceptance and physical QA remain pending.
- [x] Replace placement awards with tie-aware 3–2–1–0 scoring for all modes.
- [x] Add Shockwave Stand-Off as the fourth supplied duel; gameplay acceptance and physical QA remain pending.
- [ ] Extract a shared player controller and input adapter only after parity with the current keyboard, touch, and gamepad controls is demonstrated.
- [ ] Move to scene-based rotation only when every roster entry has a valid scene and automated smoke test.
- [ ] Export and physically test an Android debug APK before calling the expanded roster playable.

## Acceptance criteria

A mode is not marked complete merely because a script exists. It must be selectable from the lobby, run with 2–4 supported players (or exactly 2 for a duel), end exactly once, display a meaningful result, reset cleanly, and pass a Godot headless import/parser check. Touch and performance acceptance still require a physical Android test.
