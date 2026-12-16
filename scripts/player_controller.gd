extends RefCounted
## Reusable player movement/timer component.
## Game-mode-specific speed modifiers, abilities and arena bounds stay in main.gd.

func tick_timers(player: Dictionary, delta: float) -> Dictionary:
    player.stun = maxf(0.0, float(player.stun) - delta)
    player.ability_cd = maxf(0.0, float(player.ability_cd) - delta)
    player.dash = maxf(0.0, float(player.dash) - delta)
    player.hop_time = maxf(0.0, float(player.hop_time) - delta)
    player.laser_lock = maxf(0.0, float(player.laser_lock) - delta)
    return player

func apply_stun_braking(player: Dictionary, delta: float) -> Dictionary:
    player.vel = player.vel.move_toward(Vector2.ZERO, 650.0 * delta)
    return player

func apply_movement(player: Dictionary, direction: Vector2, speed: float, delta: float) -> Dictionary:
    player.vel = player.vel.move_toward(direction * speed, 1100.0 * delta)
    if direction == Vector2.ZERO:
        player.vel = player.vel.move_toward(Vector2.ZERO, 900.0 * delta)
    return player
