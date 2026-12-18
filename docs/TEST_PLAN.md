# First-Pass Test Plan

## Lobby
- [ ] Select 2, 3, and 4 players.
- [ ] Launch each listed minigame from the menu.
- [ ] Confirm player colours and character names are consistent.

## Crumbling Rooftop
- [ ] Move every player.
- [ ] Tiles crack on first entry and disappear after about 1.5 seconds.
- [ ] Players leaving the playable tile field are eliminated.
- [ ] Last survivor wins.

## Meteor Catch
- [ ] Stars award +1.
- [ ] Magma hazards apply -1 and a brief stun.
- [ ] Round ends after 45 seconds.
- [ ] Highest score wins.

## Hot Potato Crown
- [ ] Crown is visible over its current holder.
- [ ] Bumping an active player passes the crown.
- [ ] Tag cooldown prevents immediate bounce-back.
- [ ] Fuse expiry eliminates its holder.
- [ ] Last survivor wins.

## Bumper Ring Push
- [ ] Confirm 2, 3, and 4 player spawn positions are spaced around the ring.
- [ ] Bumping applies knockback and players outside the shrinking ring are eliminated.
- [ ] Last player inside the ring wins; if time expires, the player closest to the centre wins.
- [ ] Confirm ring radius, timer, and results reset when starting another round.

## Relay Crate Rush
- [ ] Crates spawn in the arena and remain limited to a readable maximum count.
- [ ] A player can carry only one crate at a time.
- [ ] Carrying a crate to that player's colour-coded delivery zone awards exactly one point.
- [ ] The carried crate follows its player; delivery removes it and new crates continue spawning.
- [ ] The 60-second timer ends the round and ranks players by deliveries, with stable player-slot tie breaks.
- [ ] Restarting the round resets crates, carrying state, score, and timer.

## Ricochet Dodge
- [ ] Confirm the mode is selectable with 2, 3, and 4 players.
- [ ] Discs spawn from arena edges and bounce off all four arena boundaries.
- [ ] A disc hit increments the affected player's hit count once and triggers brief invulnerability.
- [ ] Three hits eliminate a player; eliminated players no longer move or receive hits.
- [ ] The last survivor wins, or the 50-second timer ranks remaining players by fewest hits.
- [ ] Restarting resets discs, hit counts, hit locks, eliminations, and timer.

## Color Pad Freeze
- [ ] Confirm the mode is selectable with 2, 3, and 4 players.
- [ ] One of four colour pads is clearly highlighted as the called target.
- [ ] Players within the target pad zone when the four-second call expires earn one safe-round point.
- [ ] Players outside the target zone receive one miss; three misses eliminate them.
- [ ] The target changes between calls, the timer ends after 48 seconds, and the winner is ranked by safe rounds.
- [ ] Restarting resets the target, countdown, scores, misses, and elimination order.

## Shockwave Stand-Off
- [ ] Starting the duel forces exactly two players and positions them on opposite sides of the arena.
- [ ] Ability activation creates an expanding shockwave ring with a visible radius.
- [ ] A shockwave can hit the opponent only once per activation and applies knockback.
- [ ] Players can be pushed beyond the arena boundary; a single ring-out awards one point to the opponent and resets both players.
- [ ] Simultaneous ring-outs award one point to each player and never incorrectly declare a winner when the score is tied.
- [ ] First to three ring-outs wins; if 60 seconds expires first, the higher score wins and equal scores draw.
- [ ] Shockwave cooldown, active duration, radius and hit state reset correctly after a ring-out and on restart.
- [ ] HUD, results ranking and tie-aware placement points reflect the final ring-out score.

## Wall Bounce Volley
- [ ] Starting the duel forces exactly two players and assigns one vertical paddle to each side.
- [ ] Players can move their paddle vertically but cannot leave their assigned side or the arena bounds.
- [ ] The orb bounces from the top and bottom arena boundaries.
- [ ] Paddle contact returns the orb; impact offset and paddle movement influence its outgoing angle.
- [ ] Missing the orb awards exactly one point to the opponent and resets the serve toward the player who missed.
- [ ] First to five points wins; if time expires first, the higher score wins and equal scores draw.
- [ ] Ability temporarily increases paddle reach and respects its cooldown.
- [ ] HUD, results ranking, tie scoring and restart state reflect the duel score.

## Ghost Lantern Tag
- [ ] Confirm the mode is selectable and supports 2–4 local players.
- [ ] A random player starts with the lantern and the HUD identifies the current holder.
- [ ] The holder earns exactly 1 point per full second of possession.
- [ ] Contact transfers the lantern to a chaser, with a transfer lock preventing immediate repeat transfers.
- [ ] The holder's ability performs an escape burst; chasers' ability performs a short chase burst.
- [ ] If the holder is unavailable, the lantern transfers to a remaining active player.
- [ ] The 60-second timer ends the round; highest possession score wins.
- [ ] Equal possession scores share placement points; restarting resets holder, timer and scores.

## Gem Hoard Scramble
- [ ] Confirm the mode is selectable with 2, 3, and 4 players.
- [ ] Common gems award exactly 1 point and golden gems award exactly 3 points.
- [ ] Gems spawn within arena bounds, remain visible, and are collected only once.
- [ ] The object count remains capped and the 60-second timer ends the round.
- [ ] Players are ranked by gem points; equal scores share placement points.
- [ ] Restarting resets gems, spawn timing, scores, and timer.

## Ghost Tag
- [ ] Confirm the mode is selectable with 2, 3, and 4 players.
- [ ] Exactly one random player starts as a ghost; all other players start as runners.
- [ ] Runners move faster than ghosts and can use their ability button for a short escape dash.
- [ ] Ghosts convert runners by contact and by a short-range directional ability pulse.
- [ ] Converted players change appearance and join the ghost team; converted players can no longer be infected again.
- [ ] If all players become ghosts, the latest converted player ranks first; if the timer expires, all remaining runners tie for first.
- [ ] Restarting resets infection state, conversion order, ability cooldowns, and timer.

## Placement points and ties
- [ ] Every minigame awards 3 points for first, 2 for second, 1 for third, and 0 for last; in two- and three-player matches, the last player still receives 0.
- [ ] Bumper Ring timeout ranks surviving players by distance from the centre, and equal distances share placement points.
- [ ] Players tied for first each receive 3 points; the next awarded position is third place (1 point).
- [ ] Players tied for second each receive 2 points; the next player receives fourth-place points (0).
- [ ] Players tied for third each receive 1 point; the remaining player receives 0.
- [ ] Party Cup adds each round's placement points to cumulative totals and correctly rolls back points when a completed round is restarted.

## Laser Sweeper Hop
- [ ] Confirm the mode is selectable with 2, 3, and 4 players.
- [ ] The rotating laser beam visibly sweeps across the arena.
- [ ] Pressing the ability button triggers a short hop window with a visible indicator and cooldown.
- [ ] Contact with the active beam outside the hop window adds one hit and brief hit protection.
- [ ] Three hits eliminate a player; eliminated players cannot be hit again.
- [ ] The last survivor wins, or at 60 seconds surviving players rank by fewest hits; ties share placement points.
- [ ] Restarting resets beam angle, player hits, hop timers, hit locks, and elimination order.

## Two-player duels
- [ ] Verify every duel automatically starts with exactly two active players, regardless of the previous party player-count selection.
- [ ] Mirror Tug: push the core to each goal and verify the correct player wins.
- [ ] Twin Switch Sprint: each player must touch five sequential switches to win.
- [ ] Confirm duel state resets when returning to the menu and starting again.
- [ ] After leaving a duel, verify the player-count selection remains usable for a 2–4 player party round.

## Party Cup
- [ ] Start a cup with 2, 3, and 4 players.
- [ ] Confirm the cup rotates Rooftop → Meteor Catch → Hot Potato Crown.
- [ ] Confirm each round awards 3, 2, 1, and 0 points by placement, with ties sharing the points for the tied position.
- [ ] Restarting a completed cup round rolls back that round's points before replay.
- [ ] Completing the replay awards exactly one set of placement points.
- [ ] Continue through all three rounds and verify the champion uses cumulative points.
- [ ] Verify tied final cup scores are shown as shared champions.

## Regression
- [ ] Every completed standalone match displays the correct 3–2–1–0 match points.
- [ ] Escape returns to menu.
- [ ] Starting a new round resets scores, timers, and objects.
- [ ] Eliminated players cannot move or receive points.
- [ ] Check four simultaneous keyboard players.\n- [ ] Connect one or more gamepads and verify connection-order player assignment.\n- [ ] Verify left-stick movement, X ability activation, and Start pause.\n- [ ] On touchscreen, tap the on-screen Pause button and verify Resume works.
- [ ] Run project in Godot and record parser/runtime errors before calling this stage verified.


## Android multi-touch (pending physical-device test)
- [ ] Four joystick corners respond independently.
- [ ] Each finger remains assigned to its original player until release.
- [ ] Ability buttons work while other players move.
- [ ] Test two, three, and four simultaneous fingers.
- [ ] Confirm safe-area and screen-cutout behavior.

## Results podium
- [ ] Results are sorted by round performance for Meteor Catch and by survival order for elimination games.
- [ ] Mirror Tug, Twin Switch Sprint, Wall Bounce Volley and Shockwave Stand-Off place the correct duel winner first.
- [ ] Party Cup podium sorts by cumulative cup points and crowns all tied leaders.
- [ ] Next Round advances only when tapped; Finish Match appears after the third cup round.
- [ ] Back to Lobby returns to the menu and Restart Round does not double-award cup points.

## Android platform integration (automated import only; device checks pending)
- [ ] Android system Back pauses a live match, returns from results, and asks before exiting from the lobby.
- [ ] HUD labels and pause control remain inside the display safe area on devices with cutouts.
- [ ] Haptic feedback is triggered on elimination and round completion when the Android Vibrate permission is enabled.
- [ ] Confirm the device remains awake during a match and returns to normal behavior after app exit.
- [ ] Verify 60 FPS on physical devices; the configured frame cap is not proof of sustained performance.

## Player cosmetics
- [ ] Each active player can select a distinct colour from the lobby.
- [ ] Colour selection skips colours already selected by another active player.
- [ ] Each player can select None, Beanie, Crown, Headphones, or Headband.
- [ ] Selected colour and headgear appear on the player during play.
- [ ] Colour and headgear selections persist after returning to the menu and restarting the app.


## Automated regression coverage
- [ ] GitHub Actions imports the project and parses all scripts.
- [ ] GitHub Actions launches the main scene in headless mode.
- [ ] Headless integration tests start all 15 minigames, simulate one gameplay frame, and verify the playing state and expected player count.
- [ ] All four duel modes force exactly two players even after a four-player party selection.
- [ ] Input priority remains keyboard → gamepad → touch.
- [ ] P1–P4 keyboard movement and ability key mappings remain unchanged.
- [ ] Gamepad X remains the ability button; unrelated buttons do not trigger abilities.
- [ ] Gamepad drift below the 0.22 dead zone is ignored; active axes are capped and diagonals normalized.
- [ ] Independent touch pointers remain bound to their original player until release.
- [ ] Ability taps route to the correct player without releasing another player's joystick.
- [ ] Touch routing safely bounds player slots when supplied position arrays are shorter than the selected player count.
- [ ] Touch reset clears all active pointer assignments and vectors.
- [x] Touch dead zone stops a resting thumb from drifting the player.
- [x] A full length drag reaches full deflection and never exceeds it.
- [x] The stick origin recentres when the finger travels past the ring.
- [x] Turning bites harder than acceleration, and friction stops a released player.
- [x] Every minigame starts with the round duration declared by its mode profile.
- [x] Every minigame shows a unique name, objective and accent colour.
- [x] Screen shake, hit stop, particles and floating text expire and stay inside their budgets.
- [x] The regression runner fails when a test executes fewer assertions than its declared floor.
- [ ] Player stun, ability, dash, hop and laser-lock timers decay and clamp at zero.
- [ ] Player stun braking, acceleration and neutral friction retain their established rates.
- [ ] Two-player touch layout keeps Player 2 in the diagonally opposite control slot.
- [ ] Ability tap state is consumed once, not repeated across frames.
