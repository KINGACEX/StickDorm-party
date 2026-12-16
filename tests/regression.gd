extends SceneTree

const InputRouter = preload("res://scripts/input_router.gd")
const PlayerController = preload("res://scripts/player_controller.gd")

var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    _test_input_resolution()
    _test_player_controller()
    if failures.is_empty():
        print("REGRESSION TESTS: PASS")
        quit(0)
    else:
        for failure in failures:
            push_error(failure)
        quit(1)

func _expect(condition: bool, message: String) -> void:
    if not condition:
        failures.append(message)

func _near_vector(actual: Vector2, expected: Vector2, tolerance: float = 0.001) -> bool:
    return actual.distance_to(expected) <= tolerance

func _test_input_resolution() -> void:
    var router := InputRouter.new()
    _expect(_near_vector(router.resolve_direction(Vector2.LEFT, Vector2.RIGHT, Vector2.UP), Vector2.LEFT), "Keyboard must retain priority over gamepad and touch.")
    _expect(_near_vector(router.resolve_direction(Vector2.ZERO, Vector2(0.1, 0.0), Vector2.DOWN), Vector2.DOWN), "Gamepad drift below the 0.22 dead zone must fall through to touch.")
    _expect(_near_vector(router.resolve_direction(Vector2.ZERO, Vector2(0.22, 0.0), Vector2.DOWN), Vector2(0.22, 0.0)), "Gamepad input at the dead-zone threshold must remain active.")
    _expect(_near_vector(router.resolve_direction(Vector2.ZERO, Vector2(0.8, 0.8), Vector2.DOWN), Vector2(0.7071068, 0.7071068)), "Gamepad diagonals must remain normalized.")
    _expect(_near_vector(router.resolve_direction(Vector2.ZERO, Vector2.ZERO, Vector2(0.8, 0.8)), Vector2(0.7071068, 0.7071068)), "Touch diagonals must remain normalized.")
    _expect(_near_vector(router.resolve_direction(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO), Vector2.ZERO), "No input must resolve to zero.")

func _test_player_controller() -> void:
    var controller := PlayerController.new()
    var player := {"stun": 0.1, "ability_cd": 0.2, "dash": 0.3, "hop_time": 0.4, "laser_lock": 0.5, "vel": Vector2(100.0, 0.0)}
    player = controller.tick_timers(player, 0.15)
    _expect(is_equal_approx(player.stun, 0.0) and is_equal_approx(player.ability_cd, 0.05), "Player timers must decay and clamp at zero.")
    _expect(is_equal_approx(player.dash, 0.15) and is_equal_approx(player.hop_time, 0.25) and is_equal_approx(player.laser_lock, 0.35), "All player movement protection timers must decay consistently.")
    player = controller.apply_stun_braking(player, 0.1)
    _expect(_near_vector(player.vel, Vector2(35.0, 0.0)), "Stun braking must preserve the existing 650 units/s² deceleration.")
    player.vel = Vector2.ZERO
    player = controller.apply_movement(player, Vector2.RIGHT, 220.0, 0.1)
    _expect(_near_vector(player.vel, Vector2(110.0, 0.0)), "Player acceleration must preserve the existing 1100 units/s² acceleration.")
    player = controller.apply_movement(player, Vector2.ZERO, 220.0, 0.1)
    _expect(_near_vector(player.vel, Vector2(20.0, 0.0)), "Neutral movement must preserve the existing 900 units/s² friction.")
