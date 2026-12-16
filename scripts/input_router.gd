extends RefCounted
## Shared input resolution for keyboard, controller and touchscreen players.
## Priority and dead-zone values intentionally preserve the original controls.

const JOYSTICK_DEADZONE := 0.22

var touch_vectors: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var touch_origins: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var touch_pointer_ids: Array[int] = [-1, -1, -1, -1]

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

func reset_touch() -> void:
    touch_vectors = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
    touch_origins = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
    touch_pointer_ids = [-1, -1, -1, -1]

## Returns the player index when an ability button is tapped, otherwise -1.
func handle_touch_event(event: InputEvent, player_count: int, stick_positions: Array, ability_positions: Array) -> int:
    if event is InputEventScreenTouch:
        if event.pressed:
            for i in range(player_count):
                if event.position.distance_to(ability_positions[i]) <= 58.0:
                    return i
            var best_player := -1
            var best_distance := 130.0
            for i in range(player_count):
                if touch_pointer_ids[i] != -1:
                    continue
                var distance: float = event.position.distance_to(stick_positions[i])
                if distance < best_distance:
                    best_distance = distance
                    best_player = i
            if best_player >= 0:
                touch_pointer_ids[best_player] = event.index
                touch_origins[best_player] = event.position
                touch_vectors[best_player] = Vector2.ZERO
        else:
            for i in range(touch_pointer_ids.size()):
                if touch_pointer_ids[i] == event.index:
                    touch_pointer_ids[i] = -1
                    touch_vectors[i] = Vector2.ZERO
    elif event is InputEventScreenDrag:
        for i in range(touch_pointer_ids.size()):
            if touch_pointer_ids[i] == event.index:
                touch_vectors[i] = ((event.position - touch_origins[i]) / 82.0).limit_length(1.0)
    return -1
