# First-Pass Test Plan

## Lobby
- [ ] Select 2, 3, and 4 players.
- [ ] Launch all three minigames from the menu.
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

## Regression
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
