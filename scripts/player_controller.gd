extends RefCounted
## Reusable player movement/timer component.
## Game-mode-specific speed modifiers, abilities and arena bounds stay in main.gd.

## Movement rates were retuned in the 2026-12-18 gameplay pass so that a direction
## change reads instantly on a phone screen. Pickup, braking and turning are now
## roughly twice as fast as the original prototype values.
const ACCELERATION := 2600.0
const TURN_ACCELERATION := 5400.0
const BRAKE := 2800.0
const STUN_BRAKE := 1700.0
const HOP_TIME := 0.30

func tick_timers(player: Dictionary, delta: float) -> Dictionary:
    player.stun = maxf(0.0, float(player.stun) - delta)
    player.ability_cd = maxf(0.0, float(player.ability_cd) - delta)
    player.dash = maxf(0.0, float(player.dash) - delta)
    player.hop_time = maxf(0.0, float(player.hop_time) - delta)
    player.laser_lock = maxf(0.0, float(player.laser_lock) - delta)
    player.hop_guard = maxf(0.0, float(player.get("hop_guard", 0.0)) - delta)
    player.bump_lock = maxf(0.0, float(player.get("bump_lock", 0.0)) - delta)
    return player

func apply_stun_braking(player: Dictionary, delta: float) -> Dictionary:
    player.vel = Vector2(player.vel).move_toward(Vector2.ZERO, STUN_BRAKE * delta)
    return player

## Moves a player toward the requested direction.
## Reversing or turning sharply bites harder so the stick never feels like it
## is sliding through tar.
func apply_movement(player: Dictionary, direction: Vector2, speed: float, delta: float) -> Dictionary:
    var current := Vector2(player.vel)
    if direction == Vector2.ZERO:
        player.vel = current.move_toward(Vector2.ZERO, BRAKE * delta)
        return player
    var desired := direction * speed
    var rate := ACCELERATION
    if current.length() > 8.0 and desired.normalized().dot(current.normalized()) < -0.2:
        rate = TURN_ACCELERATION
    player.vel = current.move_toward(desired, rate * delta)
    return player

## Returns the visual hop arc for a player, in logical pixels above the floor.
func hop_height(player: Dictionary) -> float:
    var hop_time := float(player.get("hop_time", 0.0))
    var hop_span := float(player.get("hop_span", 0.0))
    if hop_time <= 0.0 or hop_span <= 0.0:
        return 0.0
    var progress := clampf(1.0 - hop_time / hop_span, 0.0, 1.0)
    return sin(progress * PI) * 26.0

## True while the player is airborne and cannot be hit.
func is_guarded(player: Dictionary) -> bool:
    return float(player.get("hop_guard", 0.0)) > 0.0