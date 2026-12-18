extends SceneTree

const InputRouter = preload("res://scripts/input_router.gd")
const PlayerController = preload("res://scripts/player_controller.gd")
const Main = preload("res://scripts/main.gd")
const CharacterData = preload("res://scripts/character_data.gd")
const ColorCircuit = preload("res://scripts/color_circuit.gd")
const ColorCircuitScene = preload("res://scenes/color_circuit.tscn")
const ModeProfilesRef = preload("res://scripts/mode_profiles.gd")
const GameFeelRef = preload("res://scripts/game_feel.gd")

var failures: Array[String] = []
## Every assertion is counted so an aborted test can never report a clean run.
var assertions_run := 0
var test_reports: Array[Dictionary] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var circuit_script: GDScript = ResourceLoader.load("res://scripts/color_circuit.gd") as GDScript
    if circuit_script == null or not circuit_script.can_instantiate():
        push_error("Color Circuit script failed to compile; aborting regression suite.")
        quit(1)
        return
    _run_test("input_resolution", 6, _test_input_resolution)
    _run_test("keyboard_layouts", 5, _test_keyboard_layouts)
    _run_test("ability_mappings", 12, _test_ability_mappings)
    _run_test("touch_routing", 6, _test_touch_routing)
    _run_test("player_controller", 5, _test_player_controller)
    _run_test("main_control_compatibility", 3, _test_main_control_compatibility)
    _run_test("responsive_layout", 4, _test_responsive_layout)
    _run_test("responsive_menu_breakpoint", 4, _test_responsive_menu_breakpoint)
    _run_test("android_ui_input_and_branding", 3, _test_android_ui_input_and_branding)
    _run_test("licensed_music_assets", 8, _test_licensed_music_assets)
    _run_test("ability_buffering", 2, _test_ability_buffering)
    _run_test("tie_aware_scoring", 7, _test_tie_aware_scoring)
    _run_test("mode_result_regressions", 7, _test_mode_result_regressions)
    _run_test("additional_mode_edge_cases", 9, _test_additional_mode_edge_cases)
    _run_test("character_data", 8, _test_character_data)
    _run_test("color_circuit_rules", 9, _test_color_circuit_rules)
    await _run_async_test("color_circuit_scene", 15, _test_color_circuit_scene)
    await _run_async_test("all_mode_launches", 71, _test_all_mode_launches)
    _run_test("mode_profiles", 80, _test_mode_profiles)
    _run_test("game_feel", 11, _test_game_feel)
    _run_test("touch_dead_zone", 5, _test_touch_dead_zone)
    _run_test("movement_response", 5, _test_movement_response)
    _run_test("leap_guard", 5, _test_leap_guard)
    await _run_async_test("round_clock", 17, _test_round_clock)
    _print_test_report()
    if failures.is_empty():
        print("REGRESSION TESTS: PASS (%d assertions across %d tests)" % [assertions_run, test_reports.size()])
        quit(0)
    else:
        for failure in failures:
            push_error(failure)
        print("REGRESSION TESTS: FAIL (%d assertions across %d tests, %d failures)" % [assertions_run, test_reports.size(), failures.size()])
        quit(1)

func _run_test(test_name: String, minimum: int, callable: Callable) -> void:
    var before := assertions_run
    callable.call()
    _record_test(test_name, before, minimum)

func _run_async_test(test_name: String, minimum: int, callable: Callable) -> void:
    var before := assertions_run
    await callable.call()
    _record_test(test_name, before, minimum)

## Fails the run when a test executed fewer assertions than expected, which is the
## signature of a test that aborted on a runtime error instead of completing.
func _record_test(test_name: String, before: int, minimum: int) -> void:
    var executed := assertions_run - before
    test_reports.append({"name": test_name, "executed": executed, "minimum": minimum})
    if executed < minimum:
        failures.append("Test '" + test_name + "' executed " + str(executed) + " assertions but at least " + str(minimum) + " are required. The test aborted early, so its result cannot be trusted.")

func _print_test_report() -> void:
    for report in test_reports:
        print("TEST_RESULT ", report.name, " executed=", report.executed, " minimum=", report.minimum)

func _expect(condition: bool, message: String) -> void:
    assertions_run += 1
    if not condition:
        failures.append(message)

func _near_vector(actual: Vector2, expected: Vector2, tolerance: float = 0.001) -> bool:
    return actual.distance_to(expected) <= tolerance

func _test_input_resolution() -> void:
    var router := InputRouter.new()
    _expect(_near_vector(router.resolve_direction(Vector2.LEFT, Vector2.RIGHT, Vector2.UP), Vector2.LEFT), "Keyboard must retain priority over gamepad and touch.")
    _expect(_near_vector(router.resolve_direction(Vector2.ZERO, Vector2(0.1, 0.0), Vector2.DOWN), Vector2.DOWN), "Gamepad drift below the 0.22 dead zone must fall through to touch.")
    _expect(_near_vector(router.resolve_direction(Vector2.ZERO, Vector2(0.23, 0.0), Vector2.DOWN), Vector2(0.23, 0.0)), "Gamepad input at the dead-zone threshold must remain active.")
    _expect(_near_vector(router.resolve_direction(Vector2.ZERO, Vector2(0.8, 0.8), Vector2.DOWN), Vector2(0.7071068, 0.7071068)), "Gamepad diagonals must remain normalized.")
    _expect(_near_vector(router.resolve_direction(Vector2.ZERO, Vector2.ZERO, Vector2(0.8, 0.8)), Vector2(0.7071068, 0.7071068)), "Touch diagonals must remain normalized.")
    _expect(_near_vector(router.resolve_direction(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO), Vector2.ZERO), "No input must resolve to zero.")


func _test_touch_routing() -> void:
    var router := InputRouter.new()
    var sticks: Array[Vector2] = [Vector2(100, 100), Vector2(300, 100), Vector2(100, 300), Vector2(300, 300)]
    var abilities: Array[Vector2] = [Vector2(220, 100), Vector2(420, 100), Vector2(220, 300), Vector2(420, 300)]
    var p1 := InputEventScreenTouch.new()
    p1.index = 11
    p1.position = Vector2(100, 100)
    p1.pressed = true
    _expect(router.handle_touch_event(p1, 2, sticks, abilities) == -1, "Joystick touch must not trigger an ability.")
    var p2 := InputEventScreenTouch.new()
    p2.index = 22
    p2.position = Vector2(300, 100)
    p2.pressed = true
    router.handle_touch_event(p2, 2, sticks, abilities)
    var drag1 := InputEventScreenDrag.new()
    drag1.index = 11
    drag1.position = Vector2(182, 100)
    router.handle_touch_event(drag1, 2, sticks, abilities)
    var drag2 := InputEventScreenDrag.new()
    drag2.index = 22
    drag2.position = Vector2(300, 18)
    router.handle_touch_event(drag2, 2, sticks, abilities)
    _expect(_near_vector(router.touch_vectors[0], Vector2.RIGHT), "First touch pointer must stay assigned to player one.")
    _expect(_near_vector(router.touch_vectors[1], Vector2.UP), "Second touch pointer must stay assigned to player two.")
    var ability := InputEventScreenTouch.new()
    ability.index = 33
    ability.position = abilities[1]
    ability.pressed = true
    _expect(router.handle_touch_event(ability, 2, sticks, abilities) == 1, "Ability touch must route to the matching player.")
    p1.pressed = false
    router.handle_touch_event(p1, 2, sticks, abilities)
    _expect(router.touch_pointer_ids[0] == -1 and router.touch_pointer_ids[1] == 22, "Releasing one finger must not release another player's control.")
    router.reset_touch()
    _expect(router.touch_pointer_ids == [-1, -1, -1, -1] and router.touch_vectors[0] == Vector2.ZERO, "Touch reset must clear all pointers and vectors.")

func _test_player_controller() -> void:
    var controller := PlayerController.new()
    var player := {"stun": 0.1, "ability_cd": 0.2, "dash": 0.3, "hop_time": 0.4, "laser_lock": 0.5, "vel": Vector2(100.0, 0.0)}
    player = controller.tick_timers(player, 0.15)
    _expect(is_equal_approx(player.stun, 0.0) and is_equal_approx(player.ability_cd, 0.05), "Player timers must decay and clamp at zero.")
    _expect(is_equal_approx(player.dash, 0.15) and is_equal_approx(player.hop_time, 0.25) and is_equal_approx(player.laser_lock, 0.35), "All player movement protection timers must decay consistently.")
    player = controller.apply_stun_braking(player, 0.1)
    _expect(_near_vector(player.vel, Vector2.ZERO), "Stun braking must stop the player decisively so a hit reads as a hit.")
    player.vel = Vector2.ZERO
    player = controller.apply_movement(player, Vector2.RIGHT, 220.0, 0.1)
    _expect(_near_vector(player.vel, Vector2(220.0, 0.0)), "Player acceleration must reach the target speed inside a tenth of a second.")
    player = controller.apply_movement(player, Vector2.ZERO, 220.0, 0.1)
    _expect(_near_vector(player.vel, Vector2.ZERO), "Neutral movement must bring the player to a complete stop.")

func _test_main_control_compatibility() -> void:
    var main := Main.new()
    main.selected_players = 2
    _expect(main._touch_slot(0) == 0 and main._touch_slot(1) == 3, "Two-player touch layout must preserve diagonal joystick placement.")
    main.ability_taps[0] = true
    _expect(main._ability_just_pressed(0), "A queued ability tap must be consumed.")
    _expect(not main._ability_just_pressed(0), "An ability tap must not repeat on the following frame.")
    main.free()

func _test_android_ui_input_and_branding() -> void:
    _expect(bool(ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", false)), "Android touch must be translated into GUI mouse events so menu buttons and controls are clickable.")
    _expect(ResourceLoader.exists("res://assets/branding/stickdorm_wordmark.svg"), "The menu wordmark asset must be included in the project.")
    _expect(ResourceLoader.exists("res://assets/branding/app_icon.svg"), "The Android launcher icon asset must be included in the project.")

func _test_licensed_music_assets() -> void:
    for path in ["res://assets/audio/main_menu_loop.mp3.b64", "res://assets/audio/arcade_loop.mp3.b64"]:
        _expect(FileAccess.file_exists(path), "Licensed music asset must be bundled: " + path)
        var file := FileAccess.open(path, FileAccess.READ)
        _expect(file != null, "Licensed music asset must be readable: " + path)
        if file != null:
            var raw := Marshalls.base64_to_raw(file.get_as_text().strip_edges())
            file.close()
            _expect(raw.size() > 1024, "Licensed MP3 data must decode to a non-empty stream: " + path)
            var stream := AudioStreamMP3.new()
            stream.data = raw
            stream.loop = true
            _expect(stream.data.size() > 1024 and stream.loop, "Licensed MP3 stream must be loop-enabled and retain its audio data.")

func _test_responsive_menu_breakpoint() -> void:
    var main := Main.new()
    _expect(not main._should_stack_menu(Vector2(1280.0, 720.0)), "Standard landscape should retain the side-by-side party menu.")
    _expect(not main._should_stack_menu(Vector2(1600.0, 720.0)), "Wide landscape should retain the side-by-side party menu.")
    _expect(main._should_stack_menu(Vector2(960.0, 720.0)), "Compact landscape should stack the party menu to prevent horizontal clipping.")
    _expect(main._should_stack_menu(Vector2(800.0, 600.0)), "Small displays should use the compact stacked party menu.")
    main.free()

func _test_responsive_layout() -> void:
    var main := Main.new()
    var standard: Dictionary = main._calculate_world_transform(Vector2(1280.0, 720.0))
    var standard_offset: Vector2 = standard["offset"]
    _expect(is_equal_approx(float(standard["scale"]), 1.0) and _near_vector(standard_offset, Vector2.ZERO), "The 16:9 reference viewport must retain the original world scale.")
    var wide: Dictionary = main._calculate_world_transform(Vector2(1600.0, 720.0))
    var wide_offset: Vector2 = wide["offset"]
    _expect(is_equal_approx(float(wide["scale"]), 1.0) and _near_vector(wide_offset, Vector2(160.0, 0.0)), "Wide displays must centre the unchanged playfield without stretching it.")
    var compact: Dictionary = main._calculate_world_transform(Vector2(960.0, 720.0))
    var compact_offset: Vector2 = compact["offset"]
    _expect(is_equal_approx(float(compact["scale"]), 0.75) and _near_vector(compact_offset, Vector2(0.0, 90.0)), "Compact landscape displays must scale the playfield proportionally.")
    main.world_scale = float(wide["scale"])
    main.world_offset = wide_offset
    _expect(_near_vector(main._screen_to_world(Vector2(800.0, 360.0)), Vector2(640.0, 360.0)), "Touch coordinates must map back to the centre of the logical playfield.")
    main.free()

func _test_ability_buffering() -> void:
    var main := Main.new()
    main.selected_players = 1
    main.players = [{
        "alive": true,
        "stun": 1.0,
        "ability_cd": 0.0,
        "dash": 0.0,
        "hop_time": 0.0,
        "laser_lock": 0.0,
        "character": {"id": "pip", "speed": 1.0, "weight": 1.0},
        "pos": Vector2(640.0, 360.0),
        "vel": Vector2.ZERO
    }]
    main.ability_taps[0] = true
    main._update_players(0.016)
    _expect(not main.ability_taps[0], "An ability tapped while stunned must be consumed instead of buffered.")
    _expect(is_equal_approx(float(main.players[0].ability_cd), 0.0), "A stunned player must not trigger a buffered ability after the stun check.")
    main.free()

func _test_tie_aware_scoring() -> void:
    var main := Main.new()
    main.mode = 1 # Meteor Catch: rank by score.
    main.players.append({"score": 10})
    main.players.append({"score": 10})
    main.players.append({"score": 5})
    main.players.append({"score": 0})
    main._award_match_points()
    _expect(main.match_points == [3, 3, 1, 0], "Tied first place must share three points and skip second place.")

    main.players = [{"score": 10}, {"score": 5}]
    main._award_match_points()
    _expect(main.match_points == [3, 2, 0, 0], "A two-player match must award three and two points, not zero to second place.")
    main.players = [{"score": 10}, {"score": 5}, {"score": 1}]
    main._award_match_points()
    _expect(main.match_points == [3, 2, 1, 0], "A three-player match must award three, two, and one points.")
    main.players = [{"score": 10}, {"score": 10}, {"score": 1}]
    main._award_match_points()
    _expect(main.match_points == [3, 3, 1, 0], "A first-place tie in a three-player match must still award one point to third place.")
    main.players = [{"score": 10}, {"score": 5}, {"score": 5}, {"score": 0}]
    main._award_match_points()
    _expect(main.match_points == [3, 2, 2, 0], "Tied second place must share two points and skip third place.")
    main.players = [{"score": 10}, {"score": 8}, {"score": 5}, {"score": 5}]
    main._award_match_points()
    _expect(main.match_points == [3, 2, 1, 1], "Tied third place must share one point.")
    main.cup_active = true
    main.cup_points = [4, 4, 0, 0]
    main.players = [{"score": 10}, {"score": 10}, {"score": 0}, {"score": 0}]
    main._award_match_points()
    _expect(main.cup_points == [7, 7, 1, 1], "Party Cup must accumulate tie-aware round awards exactly once.")
    main.free()

func _test_mode_result_regressions() -> void:
    var main := Main.new()

    # Laser survivors with equal hit counts share the same placement.
    main.mode = 8
    main.players = [{"alive": true, "laser_hits": 0}, {"alive": true, "laser_hits": 0}, {"alive": false, "laser_hits": 3}]
    main.elimination_order = [2]
    main.match_time = 0.0
    main._award_match_points()
    _expect(main.match_points == [3, 3, 1, 0], "Laser Sweeper survivors tied on hits must share first place and award third place.")

    # If no one survives, the draw message and placement awards must agree.
    main.players = [
        {"alive": false, "laser_hits": 3},
        {"alive": false, "laser_hits": 3},
        {"alive": false, "laser_hits": 3}
    ]
    main.elimination_order = [0, 1, 2]
    main._award_match_points()
    _expect(main.match_points == [3, 3, 3, 0], "A complete Laser Sweeper draw must award equal points to all players.")

    main.mode = 3
    main.players = [
        {"alive": false, "pos": Vector2(400.0, 300.0)},
        {"alive": false, "pos": Vector2(600.0, 300.0)},
        {"alive": false, "pos": Vector2(800.0, 300.0)}
    ]
    main.match_time = 0.0
    main.elimination_order = [0, 1, 2]
    main._award_match_points()
    _expect(main.match_points == [3, 3, 3, 0], "An empty Bumper Ring draw must not rank players by loop order.")

    main.mode = 0
    main.players = [
        {"alive": false},
        {"alive": false},
        {"alive": false}
    ]
    main.elimination_order = [0, 1, 2]
    main._award_match_points()
    _expect(main.match_points == [3, 3, 3, 0], "A no-survivor Rooftop draw must award equal points.")

    # Colour-pad rankings prefer survivors, then safe rounds, then fewer misses.
    main.mode = 6
    main.players = [{"alive": true, "score": 4, "pad_misses": 1}, {"alive": true, "score": 3, "pad_misses": 0}, {"alive": false, "score": 5, "pad_misses": 0}]
    main._award_match_points()
    _expect(main.match_points == [3, 2, 1, 0], "Color Pad Freeze must rank survivors ahead of eliminated players and award third place.")

    # All runners still alive when time expires tie for first.
    main.mode = 7
    main.match_time = 0.0
    main.players = [{"is_ghost": true}, {"is_ghost": false}, {"is_ghost": false}, {"is_ghost": true}]
    main.ghost_order = [0, 3]
    main._award_match_points()
    _expect(main.match_points == [1, 3, 3, 0], "Ghost Tag timer expiry must award shared first place to all surviving runners.")

    # Equal-distance survivors share first place in the shrinking ring timeout.
    main.mode = 3
    main.match_time = 0.0
    main.players = [{"alive": true, "pos": Vector2(500, 360)}, {"alive": true, "pos": Vector2(780, 360)}, {"alive": false, "pos": Vector2(640, 360)}, {"alive": false, "pos": Vector2(640, 360)}]
    main.elimination_order = [3, 2]
    main._award_match_points()
    _expect(main.match_points == [3, 3, 1, 0], "Bumper Ring timeout must tie equal-distance survivors and rank eliminations in reverse order.")

    main.free()

func _test_additional_mode_edge_cases() -> void:
    var main := Main.new()
    var p1_start := Vector2(360.0, 300.0)
    var p2_start := Vector2(920.0, 300.0)
    var p1_first := Main.DUEL_SWITCH_ROUTES[0][0]
    var p2_first := Main.DUEL_SWITCH_ROUTES[1][0]
    _expect(is_equal_approx(p1_start.distance_to(p1_first), p2_start.distance_to(p2_first)), "Twin Switch Sprint must give both players an equally distant first checkpoint.")

    main.mode = 10
    main.players = [
        {"alive": true, "score": 0, "pos": Vector2(300.0, 300.0)},
        {"alive": true, "score": 0, "pos": Vector2(980.0, 300.0)}
    ]
    main.lantern_holder = 0
    main.lantern_score_clock = 1.0
    main.match_time = 60.0
    main._update_ghost_lantern_tag(2.5)
    _expect(int(main.players[0].score) == 2, "Ghost Lantern Tag must award every elapsed full second, including long frames.")
    main.mode = 0
    main.players = [
        {"alive": true, "pos": Vector2(400.0, 300.0), "vel": Vector2.ZERO, "character": {"weight": 1.0}},
        {"alive": true, "pos": Vector2(400.0, 300.0), "vel": Vector2.ZERO, "character": {"weight": 1.0}}
    ]
    main._resolve_player_contacts()
    _expect(main.players[0].pos.distance_to(main.players[1].pos) > 0.01, "Players at exactly the same position must be separated by collision resolution.")

    main.mode = 2
    main.crown_holder = 0
    main.tag_lock = 0.0
    main.players[0].pos = Vector2(500.0, 300.0)
    main.players[1].pos = Vector2(500.0, 300.0)
    main._resolve_player_contacts()
    _expect(main.crown_holder == 1, "Hot Potato Crown must still transfer when two players overlap exactly.")

    main.mode = 13
    main.players = [{"alive": true, "pos": Vector2.ZERO}, {"alive": true, "pos": Vector2.ZERO}]
    main.duel_orb_pos = Vector2(500.0, 360.0)
    main.result_text = "P2 wins Mirror Tug on centre control!"
    _expect(main._get_results_ranking() == [1, 0], "Mirror Tug timeout winner must receive first-place ranking points.")
    main.result_text = "Mirror Tug ends in a draw!"
    _expect(main._players_tied(0, 1), "A Mirror Tug timeout draw must award equal placement.")
    
    main.mode = 14
    main.match_time = 0.0
    main.duel_switch_points = [2, 2]
    main.duel_switch_progress = [0, 0]
    main.players = [
        {"alive": true, "pos": Main.DUEL_SWITCH_ROUTES[0][0]},
        {"alive": true, "pos": Main.DUEL_SWITCH_ROUTES[1][0]}
    ]
    _expect(main._twin_switch_timeout_winner() == -1 and main._players_tied(0, 1), "Twin Switch must draw when checkpoint progress and distance are equal.")
    main.players[1].pos += Vector2(80.0, 0.0)
    _expect(main._twin_switch_timeout_winner() == 0, "Twin Switch timeout must favour the player closer to the next checkpoint.")
    _expect(main._get_results_ranking() == [0, 1] and not main._players_tied(0, 1), "Twin Switch distance tiebreaker must affect final placement.")
    main.free()

func _test_mode_profiles() -> void:
    _expect(ModeProfilesRef.PROFILES.size() == 15, "ModeProfiles must describe all fifteen minigames.")
    var names: Array[String] = []
    for i in range(ModeProfilesRef.PROFILES.size()):
        var profile: Dictionary = ModeProfilesRef.PROFILES[i]
        _expect(str(profile.name) != "", "Every mode profile needs a display name.")
        _expect(not names.has(str(profile.name)), "Mode display names must stay unique.")
        names.append(str(profile.name))
        _expect(float(profile.duration) >= 40.0 and float(profile.duration) <= 90.0, "Mode durations must stay inside the short round window.")
        _expect(str(profile.objective) != "", "Every mode profile needs a player facing objective.")
        _expect(profile.accent is Color, "Every mode profile needs an accent colour.")
    _expect(ModeProfilesRef.duration(0) == 70.0, "Crumbling Rooftop must run a seventy second round.")
    _expect(ModeProfilesRef.duration(-1) == ModeProfilesRef.duration(0), "An out of range mode index must fall back to the first profile.")
    _expect(ModeProfilesRef.objective(99) != "", "An out of range mode index must still return an objective.")
    _expect(ModeProfilesRef.accent(3) != ModeProfilesRef.accent(4), "Adjacent minigames must carry distinct accent colours.")

func _test_game_feel() -> void:
    var feel := GameFeelRef.new()
    feel.shake(0.5)
    _expect(feel.trauma > 0.0, "A shake request must register trauma.")
    var offset := feel.shake_offset()
    _expect(offset.length() > 0.0, "Active trauma must produce a camera offset.")
    _expect(offset.length() <= 16.01, "Camera shake must stay inside the readability limit.")
    feel.update(1.0)
    _expect(feel.trauma == 0.0, "Trauma must decay to zero.")
    _expect(feel.shake_offset() == Vector2.ZERO, "A settled screen must not shake.")
    feel.freeze(0.1)
    _expect(feel.hit_stop >= 0.1, "A hit stop request must register.")
    feel.burst(Vector2(10.0, 10.0), Color.WHITE, 5, 100.0)
    _expect(feel.particles.size() == 5, "A burst must create one particle per request.")
    feel.ring(Vector2(20.0, 20.0), Color.WHITE, 30.0, 0.2)
    _expect(feel.rings.size() == 1, "Impact rings must be tracked.")
    feel.popup(Vector2(30.0, 30.0), "TEST")
    _expect(feel.popups.size() == 1, "Floating text must be tracked.")
    feel.update(2.0)
    _expect(feel.particles.is_empty() and feel.rings.is_empty() and feel.popups.is_empty(), "Feedback elements must expire.")
    for i in range(40):
        feel.burst(Vector2.ZERO, Color.WHITE, 10, 100.0)
    _expect(feel.particles.size() <= GameFeelRef.MAX_PARTICLES, "The particle budget must stay bounded on low end devices.")

func _test_touch_dead_zone() -> void:
    var router := InputRouter.new()
    var sticks: Array[Vector2] = [Vector2(100.0, 100.0)]
    var abilities: Array[Vector2] = [Vector2(220.0, 100.0)]
    var touch := InputEventScreenTouch.new()
    touch.index = 3
    touch.position = Vector2(100.0, 100.0)
    touch.pressed = true
    router.handle_touch_event(touch, 1, sticks, abilities)
    var small_drag := InputEventScreenDrag.new()
    small_drag.index = 3
    small_drag.position = Vector2(104.0, 100.0)
    router.handle_touch_event(small_drag, 1, sticks, abilities)
    _expect(router.touch_vectors[0] == Vector2.ZERO, "Movement inside the touch dead zone must not drift the player.")
    var full_drag := InputEventScreenDrag.new()
    full_drag.index = 3
    full_drag.position = Vector2(182.0, 100.0)
    router.handle_touch_event(full_drag, 1, sticks, abilities)
    _expect(router.touch_vectors[0].length() > 0.9, "A full length drag must reach full deflection.")
    _expect(router.touch_vectors[0].x > 0.0 and absf(router.touch_vectors[0].y) < 0.01, "Touch deflection must stay on the drag axis.")
    var far_drag := InputEventScreenDrag.new()
    far_drag.index = 3
    far_drag.position = Vector2(400.0, 100.0)
    router.handle_touch_event(far_drag, 1, sticks, abilities)
    _expect(router.touch_vectors[0].length() <= 1.0, "Touch deflection must never exceed the unit vector.")
    _expect(router.touch_origins[0].x > 100.0, "The stick origin must recentre when the finger travels past the ring.")

func _test_movement_response() -> void:
    var controller := PlayerController.new()
    var forward := {"vel": Vector2(220.0, 0.0)}
    forward = controller.apply_movement(forward, Vector2.LEFT, 220.0, 0.02)
    var turn_speed := absf(forward.vel.x)
    var fresh := {"vel": Vector2.ZERO}
    fresh = controller.apply_movement(fresh, Vector2.LEFT, 220.0, 0.02)
    var pickup_speed := absf(fresh.vel.x)
    _expect(turn_speed > pickup_speed, "Reversing direction must bite harder than picking up speed.")
    var braking := {"vel": Vector2(220.0, 0.0)}
    braking = controller.apply_movement(braking, Vector2.ZERO, 220.0, 0.1)
    _expect(braking.vel.x == 0.0, "Releasing the stick must bring the player to a full stop quickly.")
    var stunned := {"vel": Vector2(100.0, 0.0)}
    stunned = controller.apply_stun_braking(stunned, 0.1)
    _expect(stunned.vel.x == 0.0, "Stun braking must stop the player quickly.")
    _expect(PlayerController.ACCELERATION > 0.0 and PlayerController.TURN_ACCELERATION > PlayerController.ACCELERATION, "Turning must use a stronger rate than plain acceleration.")
    _expect(PlayerController.BRAKE >= PlayerController.ACCELERATION, "Friction must be at least as strong as acceleration so a released stick always stops the player.")

func _test_leap_guard() -> void:
    var controller := PlayerController.new()
    var grounded := {"hop_time": 0.0, "hop_span": 0.0, "hop_guard": 0.0}
    _expect(not controller.is_guarded(grounded), "A grounded player cannot be guarded.")
    var leaping := {"hop_time": 0.3, "hop_span": 0.3, "hop_guard": 0.3}
    _expect(controller.is_guarded(leaping), "A leaping player must be protected from damage.")
    _expect(controller.hop_height(leaping) >= 0.0, "The hop arc must never push a player below the floor.")
    var midpoint := {"hop_time": 0.15, "hop_span": 0.3, "hop_guard": 0.15}
    _expect(controller.hop_height(midpoint) > controller.hop_height(leaping), "The hop arc must peak in the middle of the leap.")
    var landed := {"hop_time": 0.0, "hop_span": 0.3, "hop_guard": 0.0}
    _expect(controller.hop_height(landed) == 0.0, "A finished leap must return the player to the floor.")

func _test_round_clock() -> void:
    var main := Main.new()
    root.add_child(main)
    await process_frame
    for mode_index in range(15):
        main._start_game(mode_index)
        _expect(is_equal_approx(main.match_time, ModeProfilesRef.duration(mode_index)), "Every minigame must start with the round duration declared by its profile.")
    _expect(ModeProfilesRef.duration(0) != ModeProfilesRef.duration(1), "Minigames must not all share one round length.")
    _expect(ModeProfilesRef.duration(0) > 0.0, "Every minigame must declare a playable round length.")
    main.queue_free()
    await process_frame

func _test_color_circuit_rules() -> void:
    var deck := ColorCircuit.build_deck_data()
    _expect(deck.size() == 116, "Color Circuit must build the complete 116-card original deck.")
    var zero_count := 0
    var wild_count := 0
    var swap_count := 0
    for card in deck:
        if card.kind == "number" and int(card.value) == 0:
            zero_count += 1
        elif card.kind == "wild" or card.kind == "wild4":
            wild_count += 1
        elif card.kind == "swap":
            swap_count += 1
    _expect(zero_count == 4, "Color Circuit must include one zero card in each colour.")
    _expect(wild_count == 8, "Color Circuit must include four wilds and four wild-four cards.")
    _expect(swap_count == 8, "Color Circuit must include two original swap cards per colour.")
    var top := {"color": 1, "kind": "number", "value": 5}
    _expect(ColorCircuit.can_play_card({"color": 1, "kind": "number", "value": 2}, top, 1), "A matching colour must be playable.")
    _expect(ColorCircuit.can_play_card({"color": 3, "kind": "number", "value": 5}, top, 1), "A matching number must be playable.")
    _expect(not ColorCircuit.can_play_card({"color": 2, "kind": "number", "value": 8}, top, 1), "An unrelated number and colour must be rejected.")
    _expect(ColorCircuit.can_play_card({"color": -1, "kind": "wild", "value": -1}, top, 1), "A wild card must always be playable.")
    _expect(ColorCircuit.can_play_card({"color": 2, "kind": "skip", "value": -1}, {"color": 1, "kind": "skip", "value": -1}, 1), "Matching action types must be playable.")
    
func _test_color_circuit_scene() -> void:
    var game = ColorCircuitScene.instantiate()
    game.player_count = 3
    var _typed_player_names_1: Array[String] = ["Pip", "Bramble", "Zuzu"]
    game.player_names = _typed_player_names_1
    root.add_child(game)
    await process_frame
    _expect(game.hands.size() == 3, "Color Circuit scene must initialize the requested local player count.")
    _expect(game.hands[0].size() == 7 and game.hands[1].size() == 7 and game.hands[2].size() == 7, "Every Color Circuit player must start with seven cards.")
    _expect(game.draw_pile.size() == 94, "The 116-card deck must leave 94 cards after three seven-card hands and one discard.")

    game.hands = [
        [{"color": 1, "kind": "skip", "value": -1}, {"color": 2, "kind": "number", "value": 3}],
        [{"color": 2, "kind": "number", "value": 4}],
        [{"color": 3, "kind": "number", "value": 6}]
    ]
    var _typed_discard_pile_2: Array[Dictionary] = [{"color": 1, "kind": "number", "value": 7}]
    game.discard_pile = _typed_discard_pile_2
    game.current_color = 1
    game.current_player = 0
    game.awaiting_ready = false
    game._play_card(0)
    _expect(game.current_player == 2, "A Skip card must skip exactly one player in a three-player game.")

    game.hands[2] = [{"color": -1, "kind": "wild", "value": -1}, {"color": 0, "kind": "number", "value": 2}]
    game.current_player = 2
    game.awaiting_ready = false
    game._play_card(0)
    _expect(game.choosing_color, "Playing a Wild card must open the colour-selection step.")
    game._choose_color(3)
    _expect(game.current_color == 3 and game.current_player == 0, "Wild colour selection must set the active colour and advance the turn.")

    game.hands = [
        [{"color": 1, "kind": "draw2", "value": -1}, {"color": 2, "kind": "number", "value": 3}],
        [{"color": 2, "kind": "number", "value": 4}],
        [{"color": 3, "kind": "number", "value": 6}]
    ]
    var _typed_discard_pile_3: Array[Dictionary] = [{"color": 1, "kind": "number", "value": 7}]
    game.discard_pile = _typed_discard_pile_3
    game.current_color = 1
    game.current_player = 0
    game.awaiting_ready = false
    game._play_card(0)
    _expect(game.current_player == 1 and game.pending_draw == 2, "Draw Two must assign the penalty to the next player.")
    var hand_before: int = game.hands[1].size()
    game._reveal_turn()
    game._draw_action()
    _expect(game.hands[1].size() == hand_before + 2 and game.current_player == 2 and game.pending_draw == 0, "Draw Two must draw the correct amount and skip the penalized turn.")

    game.hands = [
        [{"color": 1, "kind": "reverse", "value": -1}, {"color": 2, "kind": "number", "value": 3}],
        [{"color": 2, "kind": "number", "value": 4}],
        [{"color": 3, "kind": "number", "value": 6}]
    ]
    var _typed_discard_pile_4: Array[Dictionary] = [{"color": 1, "kind": "number", "value": 7}]
    game.discard_pile = _typed_discard_pile_4
    game.current_color = 1
    game.current_player = 0
    game.direction = 1
    game.awaiting_ready = false
    game._play_card(0)
    _expect(game.direction == -1 and game.current_player == 2, "Reverse must change direction and send a three-player turn to the previous player.")

    game.player_count = 2
    game.hands = [
        [{"color": 1, "kind": "reverse", "value": -1}, {"color": 2, "kind": "number", "value": 3}],
        [{"color": 2, "kind": "number", "value": 4}]
    ]
    var _typed_discard_pile_5: Array[Dictionary] = [{"color": 1, "kind": "number", "value": 7}]
    game.discard_pile = _typed_discard_pile_5
    game.current_color = 1
    game.current_player = 0
    game.direction = 1
    game.awaiting_ready = false
    game._play_card(0)
    _expect(game.current_player == 0 and game.direction == -1 and game.awaiting_ready, "Reverse in a two-player game must act as a skip and give the same player another turn.")

    game.player_count = 3
    game.hands = [
        [{"color": 1, "kind": "swap", "value": -1}, {"color": 2, "kind": "number", "value": 3}],
        [{"color": 2, "kind": "number", "value": 4}, {"color": 3, "kind": "number", "value": 8}],
        [{"color": 3, "kind": "number", "value": 6}]
    ]
    var _typed_discard_pile_6: Array[Dictionary] = [{"color": 1, "kind": "number", "value": 7}]
    game.discard_pile = _typed_discard_pile_6
    game.current_color = 1
    game.current_player = 0
    game.direction = 1
    game.awaiting_ready = false
    var swap_total_before: int = game.hands[0].size() + game.hands[1].size() + game.hands[2].size()
    game._play_card(0)
    var swap_total_after: int = game.hands[0].size() + game.hands[1].size() + game.hands[2].size()
    _expect(swap_total_before - 1 == swap_total_after and game.current_player == 1, "Swap must preserve the total remaining hand count and advance the turn.")

    game.hands = [
        [{"color": -1, "kind": "wild4", "value": -1}, {"color": 2, "kind": "number", "value": 3}],
        [{"color": 2, "kind": "number", "value": 4}],
        [{"color": 3, "kind": "number", "value": 6}]
    ]
    var _typed_discard_pile_7: Array[Dictionary] = [{"color": 1, "kind": "number", "value": 7}]
    game.discard_pile = _typed_discard_pile_7
    game.current_color = 1
    game.current_player = 0
    game.awaiting_ready = false
    game._play_card(0)
    game._choose_color(2)
    _expect(game.pending_draw == 4 and game.current_player == 1, "Wild Four must assign four cards to the next player.")
    var wild4_hand_before: int = game.hands[1].size()
    game._reveal_turn()
    game._draw_action()
    _expect(game.hands[1].size() == wild4_hand_before + 4 and game.current_player == 2, "Wild Four must draw four cards and skip the penalized turn.")

    game.draw_pile.clear()
    var _typed_discard_pile_8: Array[Dictionary] = [
        {"color": 0, "kind": "number", "value": 1},
        {"color": 1, "kind": "number", "value": 2},
        {"color": 2, "kind": "number", "value": 3}
        ]
    game.discard_pile = _typed_discard_pile_8
    var recycled_top: Dictionary = game.discard_pile.back()
    var recycled_card: Dictionary = game._draw_from_pile()
    _expect(recycled_card.size() > 0 and game.discard_pile.size() == 1 and game.discard_pile.back() == recycled_top and game.draw_pile.size() == 1, "Empty draw piles must recycle old discards while preserving the top card.")

    game.hands = [[{"color": 1, "kind": "number", "value": 5}], [{"color": 2, "kind": "number", "value": 4}]]
    var _typed_discard_pile_9: Array[Dictionary] = [{"color": 1, "kind": "number", "value": 7}]
    game.discard_pile = _typed_discard_pile_9
    game.current_color = 1
    game.player_count = 2
    game.current_player = 0
    game.awaiting_ready = false
    game._play_card(0)
    _expect(game.round_over and game.hands[0].is_empty(), "Playing the final card must end the round immediately.")

    game.queue_free()
    await process_frame

func _test_character_data() -> void:
    var roster: Array = CharacterData.ROSTER
    _expect(roster.size() == 4, "The original four-character roster must remain intact.")
    var names: Array[String] = []
    for character in roster:
        names.append(str(character.name))
        _expect(float(character.speed) > 0.0 and float(character.weight) > 0.0, "Every character must retain positive movement stats.")
    _expect(names == ["Pip", "Bramble", "Zuzu", "Mochi"], "Character names and roster order must remain stable.")
    var first := CharacterData.get_character(0)
    first.name = "Changed"
    _expect(CharacterData.get_character(0).name == "Pip", "Character selection must return a deep copy, not mutate the shared roster.")
    _expect(CharacterData.get_character(4).name == "Pip", "Character lookup must wrap safely around the roster.")

func _test_keyboard_layouts() -> void:
    var router := InputRouter.new()
    _expect(router.keyboard_layout(0) == [KEY_A, KEY_D, KEY_W, KEY_S], "Player one must retain WASD controls.")
    _expect(router.keyboard_layout(1) == [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN], "Player two must retain arrow-key controls.")
    _expect(router.keyboard_layout(2) == [KEY_J, KEY_L, KEY_I, KEY_K], "Player three must retain IJKL controls.")
    _expect(router.keyboard_layout(3) == [KEY_F, KEY_H, KEY_T, KEY_G], "Player four must retain TFGH controls.")
    _expect(router.keyboard_layout(-1).is_empty() and router.keyboard_layout(4).is_empty(), "Invalid player indices must not access keyboard layouts.")

func _test_ability_mappings() -> void:
    var router := InputRouter.new()
    _expect(router.ability_player_for_key(KEY_V) == 0, "V must activate Player one's ability.")
    _expect(router.ability_player_for_key(KEY_CTRL) == 1, "Right Ctrl must remain Player two's ability key.")
    _expect(router.ability_player_for_key(KEY_U) == 2, "U must activate Player three's ability.")
    _expect(router.ability_player_for_key(KEY_R) == 3, "R must activate Player four's ability.")
    _expect(router.ability_player_for_key(KEY_SPACE) == -1, "Unmapped keys must not activate an ability.")
    router.sync_joypad_slots([10, 20], 2)
    _expect(router.joypad_slots.get(10, -1) == 0 and router.joypad_slots.get(20, -1) == 1, "Connected controllers must receive distinct player slots.")
    router.sync_joypad_slots([20], 2)
    _expect(router.joypad_slots.get(20, -1) == 1 and not router.joypad_slots.has(10), "Disconnecting one controller must not renumber the remaining player's slot.")
    router.sync_joypad_slots([20, 30], 2)
    _expect(router.joypad_slots.get(20, -1) == 1 and router.joypad_slots.get(30, -1) == 0, "A newly connected controller must take the freed slot without moving existing players.")
    _expect(router.is_ability_joypad_button(JOY_BUTTON_X), "Gamepad X must remain the ability button.")
    _expect(not router.is_ability_joypad_button(JOY_BUTTON_A), "Other gamepad buttons must not activate abilities.")
    var sticks: Array[Vector2] = [Vector2(100, 100)]
    var abilities: Array[Vector2] = [Vector2(220, 100)]
    var touch := InputEventScreenTouch.new()
    touch.index = 5
    touch.position = Vector2(100, 100)
    touch.pressed = true
    _expect(router.handle_touch_event(touch, 4, sticks, abilities) == -1, "Touch routing must safely clamp to the supplied player-position arrays.")
    _expect(router.touch_pointer_ids[0] == 5, "A valid player slot must still receive a touch when fewer position slots are supplied.")

func _test_all_mode_launches() -> void:
    var main := Main.new()
    root.add_child(main)
    await process_frame
    for mode_index in range(15):
        main.selected_players = 4
        main.lobby_player_count = 4
        main._start_game(mode_index)
        main._process(0.016)
        var expected_players := 2 if mode_index >= 11 else 4
        if mode_index >= 11:
            _expect(main.lobby_player_count == 4, "Starting a duel must not overwrite the saved lobby player-count preference.")
        _expect(main.screen == 1, "Every minigame must enter the playing state.")
        _expect(main.mode == mode_index, "Every minigame must retain its selected mode index.")
        _expect(main.players.size() == expected_players, "Every minigame must create the expected number of players.")
        _expect(main.players.size() >= 2, "Every minigame must start with at least two players.")
    main.input_router.touch_pointer_ids[0] = 77
    main.input_router.touch_vectors[0] = Vector2.RIGHT
    main.ability_taps[0] = true
    main._show_pause()
    _expect(paused, "Opening pause must pause the game tree.")
    _expect(main.input_router.touch_pointer_ids[0] == -1 and main.input_router.touch_vectors[0] == Vector2.ZERO, "Opening pause must release all virtual joystick pointers.")
    _expect(not main.ability_taps[0], "Opening pause must clear queued ability taps.")
    main._on_android_back_pressed()
    _expect(not paused, "Android Back while paused must resume the match.")

    main._show_pause()
    main._show_settings(true)
    _expect(main.settings_open and paused, "Opening settings from pause must retain the paused state.")
    main._on_android_back_pressed()
    _expect(not main.settings_open and paused and main.pause_panel.visible, "Android Back from pause settings must return to the pause panel without resuming.")
    main._on_android_back_pressed()
    _expect(not paused, "Android Back from the pause panel must resume the match.")
    main.queue_free()
    await process_frame
