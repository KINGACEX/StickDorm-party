extends SceneTree

const InputRouter = preload("res://scripts/input_router.gd")
const PlayerController = preload("res://scripts/player_controller.gd")
const Main = preload("res://scripts/main.gd")
const CharacterData = preload("res://scripts/character_data.gd")
const ColorCircuit = preload("res://scripts/color_circuit.gd")
const ColorCircuitScene = preload("res://scenes/color_circuit.tscn")
const MusicManager = preload("res://autoloads/music_manager.gd")

var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var circuit_script: GDScript = ResourceLoader.load("res://scripts/color_circuit.gd") as GDScript
    if circuit_script == null or not circuit_script.can_instantiate():
        push_error("Color Circuit script failed to compile; aborting regression suite.")
        quit(1)
        return
    _test_input_resolution()
    _test_keyboard_layouts()
    _test_ability_mappings()
    _test_touch_routing()
    _test_player_controller()
    _test_main_control_compatibility()
    _test_responsive_layout()
    _test_responsive_menu_breakpoint()
    _test_android_ui_input_and_branding()
    _test_licensed_music_assets()
    await _test_procedural_music_library()
    _test_ability_buffering()
    _test_tie_aware_scoring()
    _test_mode_result_regressions()
    _test_additional_mode_edge_cases()
    _test_character_data()
    _test_color_circuit_rules()
    await _test_color_circuit_scene()
    await _test_all_mode_launches()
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
    _expect(_near_vector(player.vel, Vector2(35.0, 0.0)), "Stun braking must preserve the existing 650 units/s² deceleration.")
    player.vel = Vector2.ZERO
    player = controller.apply_movement(player, Vector2.RIGHT, 220.0, 0.1)
    _expect(_near_vector(player.vel, Vector2(110.0, 0.0)), "Player acceleration must preserve the existing 1100 units/s² acceleration.")
    player = controller.apply_movement(player, Vector2.ZERO, 220.0, 0.1)
    _expect(_near_vector(player.vel, Vector2.ZERO), "Neutral movement must preserve the existing combined acceleration and friction response.")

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

func _test_procedural_music_library() -> void:
    var manager := MusicManager.new()
    root.add_child(manager)
    for _frame in range(8):
        await process_frame
        if manager._tracks.size() >= 4:
            break
    _expect(manager._tracks.size() >= 4, "Music manager must provide the licensed arcade loop plus three original loops.")
    if manager._tracks.size() >= 4:
        var track_a := manager._tracks[1] as AudioStreamWAV
        var track_b := manager._tracks[2] as AudioStreamWAV
        var track_c := manager._tracks[3] as AudioStreamWAV
        _expect(track_a != null and track_b != null and track_c != null, "All three additional arcade tracks must load as playable WAV streams.")
        if track_a != null and track_b != null and track_c != null:
            _expect(track_a.data.size() > 100000 and track_b.data.size() > 100000 and track_c.data.size() > 100000, "Each procedural loop must contain a full-length audio buffer.")
            _expect(track_a.data != track_b.data and track_b.data != track_c.data, "The three procedural arcade tracks must have distinct arrangements and audio data.")
            _expect(track_a.loop_mode == AudioStreamWAV.LOOP_FORWARD and track_b.loop_mode == AudioStreamWAV.LOOP_FORWARD and track_c.loop_mode == AudioStreamWAV.LOOP_FORWARD, "All original arcade tracks must loop forward.")
    manager.queue_free()
    await process_frame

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
    game.player_names = ["Pip", "Bramble", "Zuzu"]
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
    game.discard_pile = [{"color": 1, "kind": "number", "value": 7}]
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
    game.discard_pile = [{"color": 1, "kind": "number", "value": 7}]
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
    game.discard_pile = [{"color": 1, "kind": "number", "value": 7}]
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
    game.discard_pile = [{"color": 1, "kind": "number", "value": 7}]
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
    game.discard_pile = [{"color": 1, "kind": "number", "value": 7}]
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
    game.discard_pile = [{"color": 1, "kind": "number", "value": 7}]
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
    game.discard_pile = [
        {"color": 0, "kind": "number", "value": 1},
        {"color": 1, "kind": "number", "value": 2},
        {"color": 2, "kind": "number", "value": 3}
    ]
    var recycled_top: Dictionary = game.discard_pile.back()
    var recycled_card: Dictionary = game._draw_from_pile()
    _expect(recycled_card.size() > 0 and game.discard_pile.size() == 1 and game.discard_pile.back() == recycled_top and game.draw_pile.size() == 1, "Empty draw piles must recycle old discards while preserving the top card.")

    game.hands = [[{"color": 1, "kind": "number", "value": 5}], [{"color": 2, "kind": "number", "value": 4}]]
    game.discard_pile = [{"color": 1, "kind": "number", "value": 7}]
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
