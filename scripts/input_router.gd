extends RefCounted
## Shared input resolution for keyboard, controller and touchscreen players.
## Priority and dead-zone values intentionally preserve the original controls.

const JOYSTICK_DEADZONE := 0.22
## Touch stick tuning: a small dead zone stops resting thumbs from drifting and a
## mild response curve keeps fine control near the centre of the stick.
const TOUCH_DEADZONE := 0.16
const TOUCH_RADIUS := 82.0
const TOUCH_CURVE := 1.15
const TOUCH_RECENTER_FACTOR := 1.7
const ABILITY_KEYS := [KEY_V, KEY_CTRL, KEY_U, KEY_R]
const KEY_LAYOUTS := [
    [KEY_A, KEY_D, KEY_W, KEY_S],
    [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN],
    [KEY_J, KEY_L, KEY_I, KEY_K],
    [KEY_F, KEY_H, KEY_T, KEY_G]
]

var touch_vectors: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var touch_origins: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var touch_pointer_ids: Array[int] = [-1, -1, -1, -1]
var touch_sensitivity := 1.0
var joypad_slots: Dictionary = {}

func sync_joypad_slots(connected_devices: Array, player_count: int) -> void:
    for assigned_device in joypad_slots.keys():
        if not connected_devices.has(int(assigned_device)):
            joypad_slots.erase(assigned_device)
    for device_value in connected_devices:
        var device_id := int(device_value)
        if joypad_slots.has(device_id):
            continue
        var used_slots: Array[int] = []
        for slot_value in joypad_slots.values():
            var slot := int(slot_value)
            if slot < player_count:
                used_slots.append(slot)
        for player_index in range(player_count):
            if not used_slots.has(player_index):
                joypad_slots[device_id] = player_index
                break

func joypad_player_index(device_id: int, player_count: int) -> int:
    sync_joypad_slots(Input.get_connected_joypads(), player_count)
    return int(joypad_slots.get(device_id, -1))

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
    var safe_player_count: int = mini(player_count, mini(stick_positions.size(), mini(ability_positions.size(), touch_vectors.size())))
    if event is InputEventScreenTouch:
        if event.pressed:
            for i in range(safe_player_count):
                if event.position.distance_to(ability_positions[i]) <= 58.0:
                    return i
            var best_player := -1
            var best_distance := 130.0
            for i in range(safe_player_count):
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
                var offset: Vector2 = event.position - touch_origins[i]
                var distance: float = offset.length()
                # Recentre the stick once the finger travels past the ring so the
                # control never feels stuck at full deflection.
                if distance > TOUCH_RADIUS * TOUCH_RECENTER_FACTOR:
                    var pull: float = (distance - TOUCH_RADIUS * TOUCH_RECENTER_FACTOR) / maxf(1.0, distance)
                    touch_origins[i] += offset * pull
                    offset = event.position - touch_origins[i]
                    distance = offset.length()
                var magnitude: float = distance / TOUCH_RADIUS
                if magnitude <= TOUCH_DEADZONE:
                    touch_vectors[i] = Vector2.ZERO
                else:
                    var scaled := pow(clampf((magnitude - TOUCH_DEADZONE) / (1.0 - TOUCH_DEADZONE), 0.0, 1.0), TOUCH_CURVE)
                    touch_vectors[i] = (offset / maxf(0.001, distance)) * scaled * touch_sensitivity
                    touch_vectors[i] = touch_vectors[i].limit_length(1.0)
    return -1

func keyboard_layout(player_index: int) -> Array:
    if player_index < 0 or player_index >= KEY_LAYOUTS.size():
        return []
    return KEY_LAYOUTS[player_index]

func keyboard_direction(player_index: int) -> Vector2:
    var keys := keyboard_layout(player_index)
    if keys.is_empty():
        return Vector2.ZERO
    var direction := Vector2.ZERO
    if Input.is_key_pressed(keys[0]): direction.x -= 1.0
    if Input.is_key_pressed(keys[1]): direction.x += 1.0
    if Input.is_key_pressed(keys[2]): direction.y -= 1.0
    if Input.is_key_pressed(keys[3]): direction.y += 1.0
    return direction

func gamepad_direction(player_index: int) -> Vector2:
    var connected := Input.get_connected_joypads()
    sync_joypad_slots(connected, touch_vectors.size())
    for device_value in connected:
        var device_id := int(device_value)
        if int(joypad_slots.get(device_id, -1)) == player_index:
            return Vector2(
                Input.get_joy_axis(device_id, JOY_AXIS_LEFT_X),
                Input.get_joy_axis(device_id, JOY_AXIS_LEFT_Y)
            )
    return Vector2.ZERO

func player_direction(player_index: int) -> Vector2:
    if player_index < 0 or player_index >= touch_vectors.size():
        return Vector2.ZERO
    return resolve_direction(keyboard_direction(player_index), gamepad_direction(player_index), touch_vectors[player_index])

func ability_player_for_key(keycode: int) -> int:
    for i in range(ABILITY_KEYS.size()):
        if keycode == ABILITY_KEYS[i]:
            return i
    return -1

func is_ability_joypad_button(button_index: int) -> bool:
    return button_index == JOY_BUTTON_X
