extends RefCounted
## Shared input resolution for keyboard, controller and touchscreen players.
## Priority and dead-zone values intentionally preserve the original controls.

const JOYSTICK_DEADZONE := 0.22

func joypad_player_index(device_id: int, player_count: int) -> int:
    var connected := Input.get_connected_joypads()
    for i in range(mini(player_count, connected.size())):
        if connected[i] == device_id:
            return i
    return -1

func resolve_direction(keyboard: Vector2, joystick: Vector2, touch: Vector2) -> Vector2:
    var direction := keyboard
    if direction == Vector2.ZERO:
        direction = joystick
        if direction.length() < JOYSTICK_DEADZONE:
            direction = Vector2.ZERO
        else:
            direction = direction.limit_length(1.0)
    if direction == Vector2.ZERO:
        direction = touch
    return direction.normalized() if direction.length() > 1.0 else direction
