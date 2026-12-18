extends Node2D

const CharacterData = preload("res://scripts/character_data.gd")
const InputRouter = preload("res://scripts/input_router.gd")
const PlayerController = preload("res://scripts/player_controller.gd")
const GameFeel = preload("res://scripts/game_feel.gd")
const ModeProfiles = preload("res://scripts/mode_profiles.gd")
const StickmanShowcase = preload("res://scripts/stickman_showcase.gd")
const ARENA := Rect2(150, 100, 980, 520)
## Longest simulation step allowed in one frame, so a device hitch cannot teleport a player.
const MAX_FRAME_STEP := 0.05
const PLAYER_RADIUS := 22.0
const PLAYER_COLORS := [Color("#4aa3ff"), Color("#f05b67"), Color("#69c779"), Color("#f3c94d")]
const COLOR_NAMES := ["Coral Red", "Electric Blue", "Neon Mint", "Sun Gold", "Violet Pop", "Tangerine"]
const COLOR_OPTIONS := [Color("#ff4d4d"), Color("#4da6ff"), Color("#4dff88"), Color("#ffd24d"), Color("#b86bff"), Color("#ff944d")]
const HAT_OPTIONS := ["None", "Beanie", "Crown", "Headphones", "Headband"]
const SPAWNS := [Vector2(360, 300), Vector2(920, 300), Vector2(510, 470), Vector2(770, 470)]

enum Mode { ROOFTOP, METEOR, CROWN, BUMPER_RING, RELAY_CRATE, RICOCHET_DODGE, COLOR_PAD_FREEZE, GHOST_TAG, LASER_SWEEPER_HOP, GEM_HOARD, GHOST_LANTERN_TAG, WALL_BOUNCE_VOLLEY, SHOCKWAVE_STAND_OFF, MIRROR_TUG, TWIN_SWITCH }
enum Screen { MENU, PLAYING, RESULTS }

var input_router := InputRouter.new()
var player_controller := PlayerController.new()
var game_feel := GameFeel.new()

var screen := Screen.MENU
var mode := Mode.ROOFTOP
var selected_players := 4
var lobby_player_count := 4
var selected_character_indices := [0, 1, 2, 3]
var character_selectors: Array[OptionButton] = []
var color_selectors: Array[OptionButton] = []
var hat_selectors: Array[OptionButton] = []
var character_previews: Array[Control] = []
var player_color_indices: Array[int] = [0, 1, 2, 3]
var player_hat_indices: Array[int] = [1, 2, 3, 4]
var players: Array[Dictionary] = []
var tiles: Array[Dictionary] = []
var objects: Array[Dictionary] = []
var elapsed := 0.0
var match_time := 45.0
var spawn_clock := 0.0
var crown_holder := 0
var crown_fuse := 15.0
var tag_lock := 0.0
var crown_pending := false
var bumper_ring_radius := 245.0
var relay_spawn_clock := 0.0
var ricochet_spawn_clock := 0.8
var color_pad_timer := 4.0
var color_pad_target := 0
var color_pad_round := 0
var ghost_attack_lock := 0.0
var ghost_order: Array[int] = []
var ghost_escape_time := 65.0
var laser_angle := 0.0
var laser_speed := 0.82
var laser_hits_to_eliminate := 3
var gem_spawn_clock := 0.35
var lantern_holder := 0
var lantern_score_clock := 1.0
var lantern_transfer_lock := 0.0
var duel_volley_points := [0, 0]
var duel_volley_guard := [0.0, 0.0]
var shockwave_points := [0, 0]
var shockwave_radius := [0.0, 0.0]
var shockwave_origin := [Vector2(430.0, 360.0), Vector2(850.0, 360.0)]
var shockwave_time := [0.0, 0.0]
var shockwave_hit := [false, false]
var match_points := [0, 0, 0, 0]
const COLOR_PAD_POSITIONS := [Vector2(400, 235), Vector2(880, 235), Vector2(400, 485), Vector2(880, 485)]
const COLOR_PAD_COLORS := [Color("#f05b67"), Color("#4aa3ff"), Color("#58c98b"), Color("#f0c45b")]
const COLOR_PAD_NAMES := ["RED", "BLUE", "GREEN", "YELLOW"]
var relay_goal_positions := [Vector2(205, 155), Vector2(1075, 155), Vector2(205, 565), Vector2(1075, 565)]
var banner := ""
var banner_time := 0.0
var result_text := ""
var cup_active := false
var cup_round_index := 0
var cup_points := [0, 0, 0, 0]
var cup_round_awards := [0, 0, 0, 0]
var cup_modes := [Mode.ROOFTOP, Mode.METEOR, Mode.CROWN]
var elimination_order: Array[int] = []
var duel_orb_pos := Vector2(640, 360)
var duel_orb_vel := Vector2.ZERO
var duel_switch_progress := [0, 0]
var duel_switch_points := [0, 0]
const DUEL_SWITCH_ROUTES := [
    [Vector2(250, 160), Vector2(1030, 560), Vector2(1030, 160), Vector2(250, 560)],
    [Vector2(1030, 160), Vector2(250, 560), Vector2(250, 160), Vector2(1030, 560)]
]
var rng := RandomNumberGenerator.new()
var ability_taps := [false, false, false, false]
var last_countdown_tick := -1
var rooftop_collapse_clock := 6.0
var rooftop_grace_period := 12.0
const TOUCH_STICKS := [Vector2(105, 605), Vector2(1175, 605), Vector2(105, 115), Vector2(1175, 115)]
const TOUCH_ABILITIES := [Vector2(270, 605), Vector2(1010, 605), Vector2(270, 115), Vector2(1010, 115)]

var ui_layer: CanvasLayer
var menu_panel: PanelContainer
var menu_columns: BoxContainer
var menu_header: BoxContainer
var splash_box: VBoxContainer
var pause_panel: PanelContainer
var pause_button: Button
var hud: Label
var sub_hud: Label
var exit_dialog: ConfirmationDialog
var creator_splash: ColorRect
var settings_return_to_pause := false
var settings_open := false
var settings_config := ConfigFile.new()
var settings_values := {
    "master_volume": 1.0,
    "music_volume": 0.8,
    "sfx_volume": 1.0,
    "muted": false,
    "fps_limit": 60,
    "graphics_quality": 1,
    "vsync": false,
    "haptics": true,
    "touch_sensitivity": 1.0
}
var graphics_star_count := 28
const SETTINGS_PATH := "user://stickdorm_settings.cfg"
var splash_progress: ProgressBar
var world_scale := 1.0
var world_offset := Vector2.ZERO

func _ready() -> void:
    rng.randomize()
    _load_settings()
    _setup_audio_buses()
    _apply_all_settings()
    _load_cosmetics()
    _build_ui()
    _update_responsive_layout()
    _show_menu()
    _show_creator_splash()
    var platform := get_node_or_null("/root/AndroidPlatform")
    if platform and platform.has_signal("android_back_pressed"):
        platform.android_back_pressed.connect(_on_android_back_pressed)

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_SIZE_CHANGED:
        _update_responsive_layout()

func _calculate_world_transform(viewport_size: Vector2) -> Dictionary:
    var safe_size := Vector2(maxf(1.0, viewport_size.x), maxf(1.0, viewport_size.y))
    var factor := minf(safe_size.x / 1280.0, safe_size.y / 720.0)
    return {
        "scale": factor,
        "offset": (safe_size - Vector2(1280.0, 720.0) * factor) * 0.5
    }

func _update_world_transform() -> void:
    var transform_data: Dictionary = _calculate_world_transform(get_viewport_rect().size)
    world_scale = float(transform_data["scale"])
    var calculated_offset: Vector2 = transform_data["offset"]
    world_offset = calculated_offset

func _screen_to_world(screen_position: Vector2) -> Vector2:
    return (screen_position - world_offset) / maxf(world_scale, 0.001)

func _should_stack_menu(viewport_size: Vector2) -> bool:
    return viewport_size.x < 1040.0

func _update_responsive_layout() -> void:
    _update_world_transform()
    if menu_panel:
        menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        menu_panel.offset_left = 18.0
        menu_panel.offset_top = 16.0
        menu_panel.offset_right = -18.0
        menu_panel.offset_bottom = -16.0
    if pause_panel:
        pause_panel.anchor_left = 0.5
        pause_panel.anchor_top = 0.5
        pause_panel.anchor_right = 0.5
        pause_panel.anchor_bottom = 0.5
        var pause_width := minf(400.0, maxf(300.0, get_viewport_rect().size.x - 40.0))
        pause_panel.offset_left = -pause_width * 0.5
        pause_panel.offset_top = -130.0
        pause_panel.offset_right = pause_width * 0.5
        pause_panel.offset_bottom = 130.0
    if menu_columns:
        var compact_layout := _should_stack_menu(get_viewport_rect().size)
        menu_columns.vertical = compact_layout
        menu_columns.add_theme_constant_override("separation", 14 if compact_layout else 20)
        if menu_header:
            menu_header.vertical = get_viewport_rect().size.x < 900.0
        if splash_box:
            var viewport_size := get_viewport_rect().size
            var splash_width := minf(560.0, maxf(300.0, viewport_size.x - 32.0))
            var splash_height := minf(380.0, maxf(260.0, viewport_size.y - 32.0))
            splash_box.offset_left = -splash_width * 0.5
            splash_box.offset_top = -splash_height * 0.5
            splash_box.offset_right = splash_width * 0.5
            splash_box.offset_bottom = splash_height * 0.5
    _apply_safe_area_to_hud()
    queue_redraw()

func _apply_safe_area_to_hud() -> void:
    if hud == null or sub_hud == null or pause_button == null:
        return
    var viewport_size := get_viewport_rect().size
    var safe := Rect2(Vector2.ZERO, viewport_size)
    var platform := get_node_or_null("/root/AndroidPlatform")
    if platform and platform.has_method("get_safe_area_rect"):
        safe = platform.get_safe_area_rect(viewport_size)
    hud.position = safe.position + Vector2(24.0, 14.0)
    sub_hud.position = safe.position + Vector2(24.0, 52.0)
    pause_button.position = Vector2(safe.end.x - 169.0, safe.position.y + 14.0)

func _on_android_back_pressed() -> void:
    if settings_open:
        _close_settings()
        return
    if screen == Screen.PLAYING:
        if get_tree().paused:
            _resume_game()
        else:
            _show_pause()
    elif screen == Screen.RESULTS:
        _reload_to_menu()
    elif exit_dialog:
        exit_dialog.popup_centered()

func _process(delta: float) -> void:
    game_feel.update(delta)
    if screen == Screen.PLAYING:
        if game_feel.hit_stop > 0.0:
            # Heavy impact freeze: hold the simulation, keep the camera alive.
            game_feel.hit_stop = maxf(0.0, game_feel.hit_stop - delta)
            queue_redraw()
            return
        # Clamp the simulation step. A frame spike on a low memory Android device
        # must not teleport players, collapse the whole floor or skip a round.
        var step := minf(delta, MAX_FRAME_STEP)
        elapsed += step
        banner_time = maxf(0.0, banner_time - step)
        match_time -= step
        _update_countdown_feedback()
        _update_players(step)
        _resolve_player_contacts()
        match mode:
            Mode.ROOFTOP:
                _update_rooftop(step)
            Mode.METEOR:
                _update_meteor(step)
            Mode.CROWN:
                _update_crown(step)
            Mode.BUMPER_RING:
                _update_bumper_ring(step)
            Mode.RELAY_CRATE:
                _update_relay_crate(step)
            Mode.RICOCHET_DODGE:
                _update_ricochet_dodge(step)
            Mode.COLOR_PAD_FREEZE:
                _update_color_pad_freeze(step)
            Mode.GHOST_TAG:
                _update_ghost_tag(step)
            Mode.LASER_SWEEPER_HOP:
                _update_laser_sweeper_hop(step)
            Mode.GEM_HOARD:
                _update_gem_hoard(step)
            Mode.GHOST_LANTERN_TAG:
                _update_ghost_lantern_tag(step)
            Mode.WALL_BOUNCE_VOLLEY:
                _update_wall_bounce_volley(step)
            Mode.SHOCKWAVE_STAND_OFF:
                _update_shockwave_stand_off(step)
            Mode.MIRROR_TUG:
                _update_mirror_tug(step)
            Mode.TWIN_SWITCH:
                _update_twin_switch(step)
        _check_match_end()
        _update_hud()
    queue_redraw()

func _input(event: InputEvent) -> void:
    if screen != Screen.PLAYING:
        return
    if event is InputEventScreenTouch or event is InputEventScreenDrag:
        var stick_positions: Array[Vector2] = []
        var ability_positions: Array[Vector2] = []
        for i in range(selected_players):
            stick_positions.append(_touch_stick_position(i))
            ability_positions.append(_touch_ability_position(i))
        var routed_event: InputEvent
        if event is InputEventScreenTouch:
            var touch_event := (event as InputEventScreenTouch).duplicate() as InputEventScreenTouch
            touch_event.position = _screen_to_world(touch_event.position)
            routed_event = touch_event
        else:
            var drag_event := (event as InputEventScreenDrag).duplicate() as InputEventScreenDrag
            drag_event.position = _screen_to_world(drag_event.position)
            routed_event = drag_event
        var ability_player := input_router.handle_touch_event(routed_event, selected_players, stick_positions, ability_positions)
        if ability_player >= 0:
            ability_taps[ability_player] = true

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventJoypadButton and event.pressed and screen == Screen.PLAYING:
        var player_index := _joypad_player_index(event.device)
        if player_index >= 0 and input_router.is_ability_joypad_button(event.button_index):
            ability_taps[player_index] = true
        elif event.button_index == JOY_BUTTON_START:
            _show_pause()
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_F11 and not OS.has_feature("android"):
            var current_mode := DisplayServer.window_get_mode()
            DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
            return
        var ability_player := input_router.ability_player_for_key(event.keycode)
        if ability_player >= 0 and ability_player < selected_players:
            ability_taps[ability_player] = true
        if event.keycode == KEY_ESCAPE and screen == Screen.PLAYING:
            _show_pause()
        elif event.keycode == KEY_ENTER and screen == Screen.RESULTS:
            _reload_to_menu()

func _build_ui() -> void:
    ui_layer = CanvasLayer.new()
    ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(ui_layer)

    menu_panel = PanelContainer.new()
    menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_panel.offset_left = 18.0
    menu_panel.offset_top = 16.0
    menu_panel.offset_right = -18.0
    menu_panel.offset_bottom = -16.0
    var menu_style := StyleBoxFlat.new()
    menu_style.bg_color = Color(0.075, 0.035, 0.18, 0.90)
    menu_style.border_color = Color("#c49aff")
    menu_style.set_border_width_all(2)
    menu_style.set_corner_radius_all(28)
    menu_style.content_margin_left = 24.0
    menu_style.content_margin_right = 24.0
    menu_style.content_margin_top = 18.0
    menu_style.content_margin_bottom = 18.0
    menu_style.shadow_color = Color(0.02, 0.01, 0.08, 0.52)
    menu_style.shadow_size = 22
    menu_panel.add_theme_stylebox_override("panel", menu_style)
    ui_layer.add_child(menu_panel)

    pause_panel = PanelContainer.new()
    pause_panel.anchor_left = 0.5
    pause_panel.anchor_top = 0.5
    pause_panel.anchor_right = 0.5
    pause_panel.anchor_bottom = 0.5
    var pause_width := minf(400.0, maxf(300.0, get_viewport_rect().size.x - 40.0))
    pause_panel.offset_left = -pause_width * 0.5
    pause_panel.offset_top = -130.0
    pause_panel.offset_right = pause_width * 0.5
    pause_panel.offset_bottom = 130.0
    pause_panel.visible = false
    ui_layer.add_child(pause_panel)

    pause_button = Button.new()
    pause_button.text = "Ⅱ  PAUSE"
    pause_button.position = Vector2(1110, 16)
    pause_button.custom_minimum_size = Vector2(145, 44)
    pause_button.visible = false
    pause_button.pressed.connect(_show_pause)
    ui_layer.add_child(pause_button)

    hud = Label.new()
    hud.position = Vector2(24, 14)
    hud.add_theme_font_size_override("font_size", 23)
    hud.add_theme_color_override("font_color", Color.WHITE)
    ui_layer.add_child(hud)

    sub_hud = Label.new()
    sub_hud.position = Vector2(24, 52)
    sub_hud.add_theme_font_size_override("font_size", 16)
    sub_hud.add_theme_color_override("font_color", Color("#dce7f8"))
    ui_layer.add_child(sub_hud)

    creator_splash = ColorRect.new()
    creator_splash.color = Color("#070b20")
    creator_splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    creator_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
    creator_splash.process_mode = Node.PROCESS_MODE_ALWAYS
    ui_layer.add_child(creator_splash)

    splash_box = VBoxContainer.new()
    splash_box.anchor_left = 0.5
    splash_box.anchor_top = 0.5
    splash_box.anchor_right = 0.5
    splash_box.anchor_bottom = 0.5
    splash_box.offset_left = -280.0
    splash_box.offset_top = -190.0
    splash_box.offset_right = 280.0
    splash_box.offset_bottom = 190.0
    splash_box.alignment = BoxContainer.ALIGNMENT_CENTER
    splash_box.add_theme_constant_override("separation", 10)
    creator_splash.add_child(splash_box)

    var splash_logo := TextureRect.new()
    splash_logo.texture = load("res://assets/branding/stickdorm_wordmark.svg")
    splash_logo.custom_minimum_size = Vector2(470.0, 141.0)
    splash_logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
    splash_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    splash_box.add_child(splash_logo)

    var splash_title := Label.new()
    splash_title.text = "LOCAL MULTIPLAYER • 2–4 PLAYERS"
    splash_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    splash_title.add_theme_font_size_override("font_size", 42)
    splash_title.add_theme_color_override("font_color", Color("#9beaff"))
    splash_title.add_theme_constant_override("outline_size", 3)
    splash_title.add_theme_color_override("font_outline_color", Color("#583caa"))
    splash_box.add_child(splash_title)

    var splash_subtitle := Label.new()
    splash_subtitle.text = "QUICK GAMES • PARTY CUP • COLOR CIRCUIT"
    splash_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    splash_subtitle.add_theme_font_size_override("font_size", 17)
    splash_subtitle.add_theme_color_override("font_color", Color("#d9d5ff"))
    splash_box.add_child(splash_subtitle)

    var loading_stickman := _make_stickman_visual("run", Vector2(260.0, 90.0), Color("#5de4ff"))
    splash_box.add_child(loading_stickman)

    splash_progress = ProgressBar.new()
    splash_progress.custom_minimum_size = Vector2(440.0, 18.0)
    splash_progress.show_percentage = false
    splash_progress.max_value = 100.0
    splash_progress.value = 0.0
    splash_box.add_child(splash_progress)

    var splash_credit := _make_creator_credit(20)
    splash_box.add_child(splash_credit)

    exit_dialog = ConfirmationDialog.new()
    exit_dialog.title = "Exit StickDorm Party?"
    exit_dialog.dialog_text = "Return to Android or stay in the game?"
    exit_dialog.ok_button_text = "EXIT"
    exit_dialog.cancel_button_text = "CANCEL"
    exit_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
    exit_dialog.confirmed.connect(func() -> void: get_tree().quit())
    ui_layer.add_child(exit_dialog)

func _make_stickman_visual(style: String, minimum_size: Vector2, tint: Color) -> Control:
    var visual := Control.new()
    visual.set_script(StickmanShowcase)
    visual.set("animation_style", style)
    visual.set("accent_color", tint)
    visual.custom_minimum_size = minimum_size
    visual.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return visual

func _make_creator_credit(font_size: int = 16) -> Label:
    var credit := Label.new()
    credit.text = "✦  MADE BY KING ACE HIMSELF  ✦"
    credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    credit.add_theme_font_size_override("font_size", font_size)
    credit.add_theme_color_override("font_color", Color("#9beaff"))
    credit.add_theme_constant_override("outline_size", 2)
    credit.add_theme_color_override("font_outline_color", Color("#7045c4"))
    credit.add_theme_color_override("font_shadow_color", Color(0.22, 0.12, 0.48, 0.8))
    credit.add_theme_constant_override("shadow_offset_x", 1)
    credit.add_theme_constant_override("shadow_offset_y", 2)
    return credit

func _show_creator_splash() -> void:
    if creator_splash == null or splash_progress == null:
        return
    creator_splash.visible = true
    creator_splash.modulate.a = 1.0
    splash_progress.value = 0.0
    var tween := create_tween()
    tween.tween_property(splash_progress, "value", 100.0, 1.6)
    tween.tween_interval(0.18)
    tween.tween_property(creator_splash, "modulate:a", 0.0, 0.35)
    tween.tween_callback(func() -> void:
        if is_instance_valid(creator_splash):
            creator_splash.visible = false
    )

func _clear_panel() -> VBoxContainer:
    menu_columns = null
    menu_header = null
    for child in menu_panel.get_children():
        child.queue_free()
    var scroll := ScrollContainer.new()
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    menu_panel.add_child(scroll)
    var box := VBoxContainer.new()
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.add_theme_constant_override("separation", 10)
    scroll.add_child(box)
    return box

func _open_color_circuit() -> void:
    var packed := load("res://scenes/color_circuit.tscn") as PackedScene
    if packed == null:
        return
    var game := packed.instantiate()
    game.set("player_count", selected_players)
    var names: Array[String] = []
    var colours: Array[Color] = []
    for i in range(selected_players):
        names.append(str(CharacterData.get_character(selected_character_indices[i]).name))
        colours.append(_player_color(i))
    game.set("player_names", names)
    game.set("player_colors", colours)
    get_tree().root.add_child(game)
    get_tree().current_scene = game
    queue_free()

func _show_menu() -> void:
    screen = Screen.MENU
    if has_node("/root/MusicManager"):
        get_node("/root/MusicManager").play_home_theme()
    menu_panel.visible = true
    menu_button_visibility(false)
    pause_panel.visible = false
    hud.visible = false
    sub_hud.visible = false
    var box := _clear_panel()
    box.add_theme_constant_override("separation", 12)

    menu_header = BoxContainer.new()
    var header := menu_header
    header.alignment = BoxContainer.ALIGNMENT_CENTER
    header.add_theme_constant_override("separation", 14)
    box.add_child(header)
    var logo := TextureRect.new()
    logo.texture = load("res://assets/branding/stickdorm_wordmark.svg")
    logo.custom_minimum_size = Vector2(300.0, 90.0)
    logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
    logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    header.add_child(logo)
    var title := Label.new()
    title.text = "LOCAL PARTY LOBBY"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 38)
    title.add_theme_color_override("font_color", Color("#fff0a8"))
    title.add_theme_constant_override("outline_size", 3)
    title.add_theme_color_override("font_outline_color", Color("#5724a8"))
    header.add_child(title)
    var edition := Label.new()
    edition.text = "LOCAL MULTIPLAYER  •  2–4 PLAYERS"
    edition.add_theme_font_size_override("font_size", 15)
    edition.add_theme_color_override("font_color", Color("#a9f7ff"))
    header.add_child(edition)
    box.add_child(_make_creator_credit(14))

    menu_columns = BoxContainer.new()
    menu_columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    menu_columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
    menu_columns.add_theme_constant_override("separation", 20)
    box.add_child(menu_columns)
    var columns := menu_columns

    var showcase := VBoxContainer.new()
    showcase.custom_minimum_size = Vector2(310, 0)
    showcase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    showcase.size_flags_vertical = Control.SIZE_EXPAND_FILL
    showcase.add_theme_constant_override("separation", 10)
    columns.add_child(showcase)
    var hero_title := Label.new()
    hero_title.text = "PICK YOUR CREW"
    hero_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hero_title.add_theme_font_size_override("font_size", 22)
    hero_title.add_theme_color_override("font_color", Color("#ffcf79"))
    showcase.add_child(hero_title)
    showcase.add_child(_make_stickman_visual("party", Vector2(300.0, 260.0), Color("#70eaff")))

    var player_label := Label.new()
    player_label.text = "HOW MANY PLAYERS?"
    player_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    player_label.add_theme_font_size_override("font_size", 16)
    player_label.add_theme_color_override("font_color", Color("#e6d8ff"))
    showcase.add_child(player_label)
    var player_row := HBoxContainer.new()
    player_row.alignment = BoxContainer.ALIGNMENT_CENTER
    player_row.add_theme_constant_override("separation", 8)
    showcase.add_child(player_row)
    for count in [2, 3, 4]:
        var count_button := Button.new()
        count_button.text = "%dP" % count
        count_button.custom_minimum_size = Vector2(82, 48)
        _style_party_button(count_button, [Color("#ff4f91"), Color("#ff9d42"), Color("#ffd34f")][count - 2])
        count_button.pressed.connect(_select_player_count.bind(count))
        player_row.add_child(count_button)
    var crew_note := Label.new()
    crew_note.text = "Pip  •  Bramble  •  Zuzu  •  Mochi"
    crew_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    crew_note.add_theme_font_size_override("font_size", 13)
    crew_note.add_theme_color_override("font_color", Color("#c6baff"))
    showcase.add_child(crew_note)
    var settings_button := Button.new()
    settings_button.text = "SETTINGS"
    settings_button.custom_minimum_size = Vector2(0, 46)
    _style_party_button(settings_button, Color("#53d8e8"))
    settings_button.pressed.connect(_show_settings.bind(false))
    showcase.add_child(settings_button)

    var right := VBoxContainer.new()
    right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right.size_flags_vertical = Control.SIZE_EXPAND_FILL
    right.add_theme_constant_override("separation", 8)
    columns.add_child(right)
    var character_label := Label.new()
    character_label.text = "BUILD YOUR PARTY  ·  CHARACTER / COLOUR / HEADGEAR"
    character_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    character_label.add_theme_font_size_override("font_size", 17)
    character_label.add_theme_color_override("font_color", Color("#a9f7ff"))
    right.add_child(character_label)

    character_selectors.clear()
    character_previews.clear()
    color_selectors.clear()
    hat_selectors.clear()
    var character_row := HBoxContainer.new()
    character_row.alignment = BoxContainer.ALIGNMENT_CENTER
    character_row.add_theme_constant_override("separation", 8)
    right.add_child(character_row)
    for player_index in range(4):
        var slot_box := VBoxContainer.new()
        slot_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        slot_box.custom_minimum_size = Vector2(118, 0)
        slot_box.add_theme_constant_override("separation", 4)
        character_row.add_child(slot_box)
        var player_tag := Label.new()
        player_tag.text = "PLAYER %d" % (player_index + 1)
        player_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        player_tag.add_theme_font_size_override("font_size", 12)
        player_tag.add_theme_color_override("font_color", PLAYER_COLORS[player_index])
        slot_box.add_child(player_tag)
        var character_preview := _make_stickman_visual("celebrate", Vector2(118.0, 68.0), _player_color(player_index))
        character_preview.set("character_variant", selected_character_indices[player_index])
        character_preview.tooltip_text = "Player %d character preview" % (player_index + 1)
        slot_box.add_child(character_preview)
        character_previews.append(character_preview)
        var selector := OptionButton.new()
        selector.custom_minimum_size = Vector2(118, 34)
        selector.tooltip_text = "Character for Player %d" % (player_index + 1)
        for character_index in range(CharacterData.ROSTER.size()):
            var character: Dictionary = CharacterData.get_character(character_index)
            selector.add_item(str(character.name))
        selector.select(selected_character_indices[player_index])
        selector.visible = player_index < selected_players
        selector.item_selected.connect(_select_character.bind(player_index))
        slot_box.add_child(selector)
        character_selectors.append(selector)
        var color_selector := OptionButton.new()
        color_selector.custom_minimum_size = Vector2(118, 32)
        color_selector.tooltip_text = "Player %d colour" % (player_index + 1)
        for color_name in COLOR_NAMES:
            color_selector.add_item(color_name)
        color_selector.select(player_color_indices[player_index])
        color_selector.visible = player_index < selected_players
        color_selector.item_selected.connect(_select_player_color.bind(player_index))
        slot_box.add_child(color_selector)
        color_selectors.append(color_selector)
        var hat_selector := OptionButton.new()
        hat_selector.custom_minimum_size = Vector2(118, 32)
        hat_selector.tooltip_text = "Player %d headgear" % (player_index + 1)
        for hat_name in HAT_OPTIONS:
            hat_selector.add_item(hat_name)
        hat_selector.select(player_hat_indices[player_index])
        hat_selector.visible = player_index < selected_players
        hat_selector.item_selected.connect(_select_player_hat.bind(player_index))
        slot_box.add_child(hat_selector)
        hat_selectors.append(hat_selector)

    var game_header := HBoxContainer.new()
    game_header.alignment = BoxContainer.ALIGNMENT_CENTER
    game_header.add_theme_constant_override("separation", 12)
    right.add_child(game_header)
    var game_label := Label.new()
    game_label.text = "CHOOSE YOUR CHAOS"
    game_label.add_theme_font_size_override("font_size", 20)
    game_label.add_theme_color_override("font_color", Color("#ffe08a"))
    game_header.add_child(game_label)
    var game_hint := Label.new()
    game_hint.text = "15 ORIGINAL MINI-GAMES"
    game_hint.add_theme_font_size_override("font_size", 12)
    game_hint.add_theme_color_override("font_color", Color("#c7b9ff"))
    game_header.add_child(game_hint)
    var quick_button := Button.new()
    quick_button.text = "QUICK PLAY  ▶"
    quick_button.custom_minimum_size = Vector2(160, 46)
    _style_party_button(quick_button, Color("#77e6a5"))
    quick_button.pressed.connect(_start_quick_game)
    game_header.add_child(quick_button)
    var game_grid := GridContainer.new()
    game_grid.columns = 3
    game_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    game_grid.add_theme_constant_override("h_separation", 9)
    game_grid.add_theme_constant_override("v_separation", 8)
    right.add_child(game_grid)

    _add_game_button(game_grid, "ROOFTOP\nSurvival", Mode.ROOFTOP)
    _add_game_button(game_grid, "METEOR CATCH\nScore attack", Mode.METEOR)
    _add_game_button(game_grid, "HOT POTATO\nCrown chase", Mode.CROWN)
    _add_game_button(game_grid, "BUMPER RING\nKnock-out", Mode.BUMPER_RING)
    _add_game_button(game_grid, "RELAY CRATE\nCollect + deliver", Mode.RELAY_CRATE)
    _add_game_button(game_grid, "RICOCHET\nDodge discs", Mode.RICOCHET_DODGE)
    _add_game_button(game_grid, "COLOUR PAD\nFreeze dash", Mode.COLOR_PAD_FREEZE)
    _add_game_button(game_grid, "GHOST TAG\nChase + escape", Mode.GHOST_TAG)
    _add_game_button(game_grid, "LASER HOP\nTiming test", Mode.LASER_SWEEPER_HOP)
    _add_game_button(game_grid, "GEM HOARD\nTreasure rush", Mode.GEM_HOARD)
    _add_game_button(game_grid, "LANTERN TAG\nHold the light", Mode.GHOST_LANTERN_TAG)
    _add_game_button(game_grid, "WALL VOLLEY\nBounce battle", Mode.WALL_BOUNCE_VOLLEY)
    _add_game_button(game_grid, "SHOCKWAVE\nStand-off", Mode.SHOCKWAVE_STAND_OFF)
    if selected_players == 2:
        _add_game_button(game_grid, "MIRROR TUG\nCore duel", Mode.MIRROR_TUG)
        _add_game_button(game_grid, "TWIN SWITCH\nSprint race", Mode.TWIN_SWITCH)

    var cup_button := Button.new()
    cup_button.text = "PARTY CUP  ·  THREE-ROUND TOURNAMENT"
    cup_button.custom_minimum_size = Vector2(0, 48)
    _style_party_button(cup_button, Color("#ffbd4a"))
    cup_button.pressed.connect(_start_cup)
    right.add_child(cup_button)
    var card_table_button := Button.new()
    card_table_button.text = "COLOR CIRCUIT  ·  LOCAL CARD TABLE"
    card_table_button.custom_minimum_size = Vector2(0, 50)
    _style_party_button(card_table_button, Color("#a98cff"))
    card_table_button.pressed.connect(_open_color_circuit)
    right.add_child(card_table_button)
    var controls := Label.new()
    controls.text = "KEYBOARD  P1 WASD + V   •   P2 ARROWS + CTRL   •   P3 IJKL + U   •   P4 TFGH + R"
    controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    controls.add_theme_font_size_override("font_size", 11)
    controls.add_theme_color_override("font_color", Color("#bcb3df"))
    right.add_child(controls)
    _update_responsive_layout()

func menu_button_visibility(value: bool) -> void:
    pause_button.visible = value

func _style_party_button(button: Button, accent: Color) -> void:
    button.add_theme_font_size_override("font_size", 15)
    button.add_theme_color_override("font_color", Color("#24153f"))
    button.add_theme_color_override("font_hover_color", Color("#160c2d"))
    button.add_theme_color_override("font_pressed_color", Color("#160c2d"))
    var normal := StyleBoxFlat.new()
    normal.bg_color = accent
    normal.border_color = Color("#fff8ed")
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(14)
    normal.content_margin_left = 10.0
    normal.content_margin_right = 10.0
    normal.content_margin_top = 8.0
    normal.content_margin_bottom = 8.0
    normal.shadow_color = Color("#100725", 0.36)
    normal.shadow_size = 4
    normal.shadow_offset = Vector2(0.0, 3.0)
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = accent.lightened(0.16)
    hover.border_color = Color.WHITE
    hover.shadow_color = Color(accent, 0.48)
    hover.shadow_size = 9
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = accent.darkened(0.12)
    pressed.shadow_size = 1
    pressed.shadow_offset = Vector2.ZERO
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("focus", hover)
    if not button.pressed.is_connected(_play_ui_click):
        button.pressed.connect(_play_ui_click)

func _play_ui_click() -> void:
    var audio := get_node_or_null("/root/MusicManager")
    if audio and audio.has_method("play_sfx"):
        audio.play_sfx("ui_click")

func _add_game_button(parent: Control, text_value: String, game_mode: Mode) -> void:
    var button := Button.new()
    var game_number := "%02d" % (int(game_mode) + 1)
    button.text = "%s  |  %s" % [game_number, text_value]
    button.tooltip_text = text_value.replace(String.chr(10), " — ")
    button.custom_minimum_size = Vector2(0, 62)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", 14)
    var accents := [Color("#ff79ad"), Color("#63dfff"), Color("#ffc45e"), Color("#a7ee83"), Color("#b99aff")]
    _style_party_button(button, accents[int(game_mode) % accents.size()])
    button.pressed.connect(_start_game.bind(game_mode))
    parent.add_child(button)

func _start_quick_game() -> void:
    var quick_modes: Array[int] = [Mode.ROOFTOP, Mode.METEOR, Mode.CROWN, Mode.BUMPER_RING, Mode.RELAY_CRATE, Mode.RICOCHET_DODGE, Mode.COLOR_PAD_FREEZE, Mode.GHOST_TAG, Mode.LASER_SWEEPER_HOP, Mode.GEM_HOARD, Mode.GHOST_LANTERN_TAG, Mode.WALL_BOUNCE_VOLLEY, Mode.SHOCKWAVE_STAND_OFF]
    if selected_players == 2:
        quick_modes.append(Mode.MIRROR_TUG)
        quick_modes.append(Mode.TWIN_SWITCH)
    quick_modes.shuffle()
    _start_game(quick_modes[0])

func _select_player_count(count: int) -> void:
    lobby_player_count = clampi(count, 2, 4)
    selected_players = lobby_player_count
    settings_config.set_value("settings", "lobby_player_count", lobby_player_count)
    _save_settings()
    _show_menu()
    sub_hud.text = "%d players selected." % selected_players

func _select_character(character_index: int, player_index: int) -> void:
    selected_character_indices[player_index] = character_index
    if player_index < character_previews.size():
        character_previews[player_index].set("character_variant", character_index)

func _select_player_color(requested_index: int, player_index: int) -> void:
    var candidate := requested_index
    for _attempt in range(COLOR_OPTIONS.size()):
        var taken := false
        for other_index in range(selected_players):
            if other_index != player_index and player_color_indices[other_index] == candidate:
                taken = true
                break
        if not taken:
            break
        candidate = (candidate + 1) % COLOR_OPTIONS.size()
    player_color_indices[player_index] = candidate
    if player_index < color_selectors.size():
        color_selectors[player_index].select(candidate)
    if player_index < character_previews.size():
        character_previews[player_index].set("accent_color", _player_color(player_index))
    _save_cosmetics()

func _select_player_hat(hat_index: int, player_index: int) -> void:
    player_hat_indices[player_index] = hat_index
    _save_cosmetics()

func _player_color(player_index: int) -> Color:
    return COLOR_OPTIONS[player_color_indices[player_index] % COLOR_OPTIONS.size()]

func _load_cosmetics() -> void:
    var config := ConfigFile.new()
    if config.load("user://stickdorm_cosmetics.cfg") != OK:
        return
    for i in range(4):
        player_color_indices[i] = posmod(int(config.get_value("players", "color_%d" % i, player_color_indices[i])), COLOR_OPTIONS.size())
        player_hat_indices[i] = posmod(int(config.get_value("players", "hat_%d" % i, player_hat_indices[i])), HAT_OPTIONS.size())

func _save_cosmetics() -> void:
    var config := ConfigFile.new()
    for i in range(4):
        config.set_value("players", "color_%d" % i, player_color_indices[i])
        config.set_value("players", "hat_%d" % i, player_hat_indices[i])
    config.save("user://stickdorm_cosmetics.cfg")


func _load_settings() -> void:
    settings_config.load(SETTINGS_PATH)
    for key in settings_values.keys():
        settings_values[key] = settings_config.get_value("settings", key, settings_values[key])
    lobby_player_count = clampi(int(settings_config.get_value("settings", "lobby_player_count", 4)), 2, 4)
    selected_players = lobby_player_count

func _save_settings() -> void:
    for key in settings_values.keys():
        settings_config.set_value("settings", key, settings_values[key])
    settings_config.save(SETTINGS_PATH)

func _setup_audio_buses() -> void:
    for bus_name in ["Music", "SFX"]:
        if AudioServer.get_bus_index(bus_name) == -1:
            AudioServer.add_bus()
            var bus_index := AudioServer.bus_count - 1
            AudioServer.set_bus_name(bus_index, bus_name)
            AudioServer.set_bus_send(bus_index, "Master")

func _apply_all_settings() -> void:
    var master_index := AudioServer.get_bus_index("Master")
    var music_index := AudioServer.get_bus_index("Music")
    var sfx_index := AudioServer.get_bus_index("SFX")
    if master_index >= 0:
        AudioServer.set_bus_mute(master_index, bool(settings_values.muted))
        AudioServer.set_bus_volume_db(master_index, linear_to_db(maxf(0.001, float(settings_values.master_volume))))
    if music_index >= 0:
        AudioServer.set_bus_volume_db(music_index, linear_to_db(maxf(0.001, float(settings_values.music_volume))))
    if sfx_index >= 0:
        AudioServer.set_bus_volume_db(sfx_index, linear_to_db(maxf(0.001, float(settings_values.sfx_volume))))
    var fps_choice := int(settings_values.fps_limit)
    Engine.max_fps = fps_choice
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(settings_values.vsync) else DisplayServer.VSYNC_DISABLED)
    graphics_star_count = [12, 28, 48][clampi(int(settings_values.graphics_quality), 0, 2)]
    input_router.touch_sensitivity = clampf(float(settings_values.touch_sensitivity), 0.5, 1.5)
    _save_settings()
    queue_redraw()

func _show_settings(from_pause: bool = false) -> void:
    settings_open = true
    settings_return_to_pause = from_pause
    menu_panel.visible = true
    pause_panel.visible = false
    var box := _clear_panel()
    var title := Label.new()
    title.text = "✦  COSMIC SETTINGS  ✦"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 30)
    title.add_theme_color_override("font_color", Color("#9beaff"))
    title.add_theme_constant_override("outline_size", 2)
    title.add_theme_color_override("font_outline_color", Color("#7045c4"))
    box.add_child(title)
    box.add_child(_make_creator_credit(15))

    _add_settings_slider(box, "MASTER VOLUME", "master_volume", "Overall game volume")
    _add_settings_slider(box, "MUSIC VOLUME", "music_volume", "Background music level")
    _add_settings_slider(box, "SFX VOLUME", "sfx_volume", "Gameplay sound effects level")

    var mute := CheckBox.new()
    mute.text = "MUTE ALL GAME AUDIO"
    mute.button_pressed = bool(settings_values.muted)
    mute.toggled.connect(func(value: bool) -> void:
        settings_values.muted = value
        _apply_all_settings()
    )
    box.add_child(mute)

    _add_settings_option(box, "FRAME RATE LIMIT", ["30 FPS", "60 FPS", "Uncapped"], [30, 60, 0], "fps_limit")
    _add_settings_option(box, "GRAPHICS QUALITY", ["Low", "Standard", "High"], [0, 1, 2], "graphics_quality")

    var vsync := CheckBox.new()
    vsync.text = "VERTICAL SYNC (DESKTOP)"
    vsync.button_pressed = bool(settings_values.vsync)
    vsync.toggled.connect(func(value: bool) -> void:
        settings_values.vsync = value
        _apply_all_settings()
    )
    box.add_child(vsync)

    var haptics := CheckBox.new()
    haptics.text = "VIBRATION FEEDBACK"
    haptics.button_pressed = bool(settings_values.haptics)
    haptics.toggled.connect(func(value: bool) -> void:
        settings_values.haptics = value
        _save_settings()
    )
    box.add_child(haptics)

    _add_settings_slider(box, "TOUCH SENSITIVITY", "touch_sensitivity", "Adjust virtual joystick response", 0.5, 1.5)

    var reset := Button.new()
    reset.text = "RESET TO DEFAULTS"
    reset.custom_minimum_size = Vector2(0, 42)
    reset.pressed.connect(_reset_settings)
    box.add_child(reset)

    var back := Button.new()
    back.text = "BACK"
    back.custom_minimum_size = Vector2(0, 46)
    back.pressed.connect(_close_settings)
    box.add_child(back)

func _add_settings_slider(parent: VBoxContainer, title_text: String, setting_key: String, help_text: String, minimum: float = 0.0, maximum: float = 1.0) -> void:
    var heading := Label.new()
    heading.text = "%s  ·  %d%%" % [title_text, roundi(float(settings_values[setting_key]) * 100.0)]
    heading.add_theme_color_override("font_color", Color("#ffe08a"))
    parent.add_child(heading)
    var slider := HSlider.new()
    slider.min_value = minimum
    slider.max_value = maximum
    slider.step = 0.01
    slider.value = float(settings_values[setting_key])
    slider.custom_minimum_size = Vector2(0, 24)
    slider.value_changed.connect(func(value: float) -> void:
        settings_values[setting_key] = value
        heading.text = "%s  ·  %d%%" % [title_text, roundi(value * 100.0)]
        _apply_all_settings()
    )
    parent.add_child(slider)
    var help := Label.new()
    help.text = help_text
    help.add_theme_font_size_override("font_size", 12)
    help.add_theme_color_override("font_color", Color("#c2cde3"))
    parent.add_child(help)

func _add_settings_option(parent: VBoxContainer, title_text: String, labels: Array, values: Array, setting_key: String) -> void:
    var row := HBoxContainer.new()
    var label := Label.new()
    label.text = title_text
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(label)
    var selector := OptionButton.new()
    for item in labels:
        selector.add_item(str(item))
    var selected_index := values.find(settings_values[setting_key])
    selector.select(maxi(0, selected_index))
    selector.item_selected.connect(func(index: int) -> void:
        settings_values[setting_key] = values[index]
        _apply_all_settings()
    )
    row.add_child(selector)
    parent.add_child(row)

func _reset_settings() -> void:
    settings_values = {
        "master_volume": 1.0,
        "music_volume": 0.8,
        "sfx_volume": 1.0,
        "muted": false,
        "fps_limit": 60,
        "graphics_quality": 1,
        "vsync": false,
        "haptics": true,
        "touch_sensitivity": 1.0
    }
    _apply_all_settings()
    _show_settings(settings_return_to_pause)

func _close_settings() -> void:
    settings_open = false
    if settings_return_to_pause:
        menu_panel.visible = false
        pause_panel.visible = true
        _populate_pause_panel()
    else:
        _show_menu()

func _reload_to_menu() -> void:
    var platform := get_node_or_null("/root/AndroidPlatform")
    if platform and platform.has_method("set_keep_screen_on"):
        platform.set_keep_screen_on(false)
    get_tree().paused = false
    cup_active = false
    get_tree().reload_current_scene()

func _start_cup() -> void:
    cup_active = true
    cup_round_index = 0
    cup_points = [0, 0, 0, 0]
    _start_game(cup_modes[cup_round_index])

func _show_pause() -> void:
    if screen != Screen.PLAYING or get_tree().paused:
        return
    input_router.reset_touch()
    ability_taps = [false, false, false, false]
    var platform := get_node_or_null("/root/AndroidPlatform")
    if platform and platform.has_method("set_keep_screen_on"):
        platform.set_keep_screen_on(false)
    get_tree().paused = true
    pause_panel.visible = true
    _populate_pause_panel()

func _populate_pause_panel() -> void:
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 14)
    for child in pause_panel.get_children():
        child.queue_free()
    pause_panel.add_child(box)
    box.add_child(_make_creator_credit(14))
    var title := Label.new()
    title.text = "PAUSED"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 28)
    box.add_child(title)
    var resume := Button.new()
    resume.text = "RESUME"
    resume.custom_minimum_size = Vector2(0, 44)
    resume.pressed.connect(_resume_game)
    box.add_child(resume)
    var settings := Button.new()
    settings.text = "⚙  SETTINGS"
    settings.custom_minimum_size = Vector2(0, 44)
    settings.pressed.connect(_show_settings.bind(true))
    box.add_child(settings)
    var restart := Button.new()
    restart.text = "RESTART ROUND"
    restart.custom_minimum_size = Vector2(0, 44)
    restart.pressed.connect(_restart_game)
    box.add_child(restart)
    var back := Button.new()
    back.text = "BACK TO MENU"
    back.custom_minimum_size = Vector2(0, 44)
    back.pressed.connect(_reload_to_menu)
    box.add_child(back)

func _resume_game() -> void:
    input_router.reset_touch()
    ability_taps = [false, false, false, false]
    pause_panel.visible = false
    get_tree().paused = false
    var platform := get_node_or_null("/root/AndroidPlatform")
    if platform and platform.has_method("set_keep_screen_on"):
        platform.set_keep_screen_on(true)

func _restart_game() -> void:
    get_tree().paused = false
    pause_panel.visible = false
    if cup_active and screen == Screen.RESULTS:
        for i in range(selected_players):
            cup_points[i] -= cup_round_awards[i]
        cup_round_awards = [0, 0, 0, 0]
    _start_game(mode)

func _start_game(game_mode: Mode) -> void:
    var platform := get_node_or_null("/root/AndroidPlatform")
    if platform and platform.has_method("set_keep_screen_on"):
        platform.set_keep_screen_on(true)
    get_tree().paused = false
    pause_panel.visible = false
    if game_mode == Mode.WALL_BOUNCE_VOLLEY or game_mode == Mode.SHOCKWAVE_STAND_OFF or game_mode == Mode.MIRROR_TUG or game_mode == Mode.TWIN_SWITCH:
        selected_players = 2
    mode = game_mode
    screen = Screen.PLAYING
    if has_node("/root/MusicManager"):
        get_node("/root/MusicManager").play_next_minigame_track()
    menu_panel.visible = false
    pause_button.visible = true
    hud.visible = true
    sub_hud.visible = true
    hud.add_theme_color_override("font_color", ModeProfiles.accent(int(mode)))
    elapsed = 0.0
    match_time = ModeProfiles.duration(int(mode))
    last_countdown_tick = -1
    game_feel.reset()
    rooftop_collapse_clock = 6.0
    spawn_clock = 0.4
    crown_fuse = 15.0
    bumper_ring_radius = 245.0
    relay_spawn_clock = 0.8
    ricochet_spawn_clock = 0.8
    color_pad_timer = 4.0
    color_pad_target = 0
    color_pad_round = 0
    ghost_attack_lock = 0.0
    ghost_order.clear()
    ghost_escape_time = 65.0
    laser_angle = rng.randf_range(0.0, TAU)
    gem_spawn_clock = 0.35
    lantern_holder = 0
    lantern_score_clock = 1.0
    lantern_transfer_lock = 0.0
    duel_volley_points = [0, 0]
    duel_volley_guard = [0.0, 0.0]
    shockwave_points = [0, 0]
    shockwave_radius = [0.0, 0.0]
    shockwave_origin = [Vector2(430.0, 360.0), Vector2(850.0, 360.0)]
    shockwave_time = [0.0, 0.0]
    shockwave_hit = [false, false]
    match_points = [0, 0, 0, 0]
    tag_lock = 0.0
    crown_pending = false
    elimination_order.clear()
    cup_round_awards = [0, 0, 0, 0]
    ability_taps = [false, false, false, false]
    input_router.reset_touch()
    banner = "GET READY!"
    banner_time = 1.2
    result_text = ""
    objects.clear()
    tiles.clear()
    _create_players()
    if mode == Mode.ROOFTOP:
        _create_rooftop()
    elif mode == Mode.CROWN:
        crown_holder = rng.randi_range(0, players.size() - 1)
    elif mode == Mode.BUMPER_RING:
        for i in range(players.size()):
            var angle := -PI * 0.5 + TAU * float(i) / float(players.size())
            players[i].pos = Vector2(640.0, 360.0) + Vector2(cos(angle), sin(angle)) * 145.0
    elif mode == Mode.RELAY_CRATE:
        for i in range(players.size()):
            players[i].pos = relay_goal_positions[i] + Vector2(0.0, 78.0 if i < 2 else -78.0)
        _spawn_relay_crate()
        _spawn_relay_crate()
    elif mode == Mode.RICOCHET_DODGE:
        for i in range(players.size()):
            players[i].pos = SPAWNS[i]
    elif mode == Mode.COLOR_PAD_FREEZE:
        color_pad_timer = 4.0
        color_pad_round = 1
        color_pad_target = rng.randi_range(0, COLOR_PAD_POSITIONS.size() - 1)
    elif mode == Mode.GHOST_TAG:
        var first_ghost := rng.randi_range(0, players.size() - 1)
        players[first_ghost].is_ghost = true
        players[first_ghost].ghosted_at = 0.0
        ghost_order.append(first_ghost)
        banner = "%s IS THE FIRST GHOST!" % players[first_ghost].name.to_upper()
        banner_time = 1.8
    elif mode == Mode.LASER_SWEEPER_HOP:
        laser_angle = rng.randf_range(0.0, TAU)
        for i in range(players.size()):
            players[i].pos = SPAWNS[i]
    elif mode == Mode.GEM_HOARD:
        for i in range(players.size()):
            players[i].pos = SPAWNS[i]
    elif mode == Mode.GHOST_LANTERN_TAG:
        lantern_holder = rng.randi_range(0, players.size() - 1)
        lantern_score_clock = 1.0
        for i in range(players.size()):
            players[i].pos = SPAWNS[i]
        banner = "%s STARTS WITH THE LANTERN!" % players[lantern_holder].name.to_upper()
        banner_time = 1.5
    elif mode == Mode.WALL_BOUNCE_VOLLEY:
        players[0].pos = Vector2(ARENA.position.x + 54.0, 360.0)
        players[1].pos = Vector2(ARENA.end.x - 54.0, 360.0)
        duel_volley_points = [0, 0]
        duel_volley_guard = [0.0, 0.0]
        duel_orb_pos = Vector2(640.0, 360.0)
        duel_orb_vel = Vector2(370.0 * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(-170.0, 170.0))
    elif mode == Mode.SHOCKWAVE_STAND_OFF:
        players[0].pos = Vector2(430.0, 360.0)
        players[1].pos = Vector2(850.0, 360.0)
        shockwave_points = [0, 0]
        shockwave_radius = [0.0, 0.0]
        shockwave_origin = [Vector2(430.0, 360.0), Vector2(850.0, 360.0)]
        shockwave_time = [0.0, 0.0]
        shockwave_hit = [false, false]
    elif mode == Mode.MIRROR_TUG:
        duel_orb_pos = Vector2(640, 360)
        duel_orb_vel = Vector2.ZERO
    elif mode == Mode.TWIN_SWITCH:
        duel_switch_progress = [0, 0]
        duel_switch_points = [0, 0]
    _update_hud()

func _create_players() -> void:
    players.clear()
    for i in range(selected_players):
        var character: Dictionary = CharacterData.get_character(selected_character_indices[i])
        players.append({
            "id": i,
            "name": character.name,
            "character": character,
            "color": _player_color(i),
            "hat": HAT_OPTIONS[player_hat_indices[i] % HAT_OPTIONS.size()],
            "pos": SPAWNS[i],
            "vel": Vector2.ZERO,
            "alive": true,
            "score": 0,
            "stun": 0.0,
            "ability_cd": 0.0,
            "dash": 0.0,
            "last_tile": -1,
            "carrying": false,
            "hits": 0,
            "hit_lock": 0.0,
            "pad_misses": 0,
            "is_ghost": false,
            "ghosted_at": -1.0,
            "hop_time": 0.0,
            "hop_span": 0.0,
            "hop_guard": 0.0,
            "bump_lock": 0.0,
            "laser_lock": 0.0,
            "laser_hits": 0
        })

func _create_rooftop() -> void:
    var origin := Vector2(365, 155)
    for y in range(6):
        for x in range(6):
            tiles.append({
                "rect": Rect2(origin + Vector2(x * 94, y * 74), Vector2(92, 72)),
                "timer": 0.0,
                "cracked": false,
                "gone": false
            })
    for i in range(players.size()):
        var cell := Vector2i(1 + (i % 2) * 3, 1 + int(i / 2) * 2)
        players[i].pos = origin + Vector2(cell.x * 94 + 46, cell.y * 74 + 36)

func _touch_slot(player_index: int) -> int:
    # In a two-player match, place P2 diagonally opposite P1 for better reach.
    return 3 if selected_players == 2 and player_index == 1 else player_index

func _get_touch_safe_rect() -> Rect2:
    var viewport_size := get_viewport_rect().size
    var screen_safe := Rect2(Vector2.ZERO, viewport_size)
    var platform := get_node_or_null("/root/AndroidPlatform")
    if platform and platform.has_method("get_safe_area_rect"):
        screen_safe = platform.get_safe_area_rect(viewport_size, 22.0)
    var world_start := _screen_to_world(screen_safe.position)
    var world_end := _screen_to_world(screen_safe.end)
    return Rect2(world_start, world_end - world_start)

func _touch_stick_position(player_index: int) -> Vector2:
    var safe := _get_touch_safe_rect()
    var slot := _touch_slot(player_index)
    var inset := Vector2(105.0, 112.0)
    match slot:
        0:
            return safe.position + Vector2(inset.x, safe.size.y - inset.y)
        1:
            return safe.end - inset
        2:
            return safe.position + inset
        _:
            return safe.end - Vector2(inset.x, safe.size.y - inset.y)

func _touch_ability_position(player_index: int) -> Vector2:
    var safe := _get_touch_safe_rect()
    var slot := _touch_slot(player_index)
    var inset := Vector2(265.0, 112.0)
    match slot:
        0:
            return safe.position + Vector2(inset.x, safe.size.y - inset.y)
        1:
            return safe.end - inset
        2:
            return safe.position + inset
        _:
            return safe.end - Vector2(inset.x, safe.size.y - inset.y)

func _joypad_player_index(device_id: int) -> int:
    return input_router.joypad_player_index(device_id, selected_players)

func _player_direction(player_index: int) -> Vector2:
    return input_router.player_direction(player_index)

func _ability_just_pressed(player_index: int) -> bool:
    var pressed: bool = bool(ability_taps[player_index])
    ability_taps[player_index] = false
    return pressed

func _update_players(delta: float) -> void:
    for i in range(players.size()):
        var p: Dictionary = players[i]
        if not p.alive:
            continue
        p = player_controller.tick_timers(p, delta)

        var ability_pressed := _ability_just_pressed(i)
        if p.stun > 0.0:
            p = player_controller.apply_stun_braking(p, delta)
        else:
            var direction := _player_direction(i)
            var stats: Dictionary = p.character
            var speed := 220.0 * float(stats.speed)
            if mode == Mode.GHOST_TAG:
                speed *= 0.90 if bool(p.is_ghost) else 1.08
            if mode == Mode.CROWN and i == crown_holder:
                speed *= 1.10
            if p.dash > 0.0:
                speed = 420.0
            p = player_controller.apply_movement(p, direction, speed, delta)
            if ability_pressed and p.ability_cd <= 0.0:
                players[i] = p
                _use_ability(i)
                p = players[i]

        p.pos += p.vel * delta
        if mode == Mode.ROOFTOP:
            p.pos.x = clampf(p.pos.x, 340.0, 960.0)
            p.pos.y = clampf(p.pos.y, 135.0, 625.0)
        elif mode == Mode.WALL_BOUNCE_VOLLEY:
            p.pos.x = ARENA.position.x + 54.0 if i == 0 else ARENA.end.x - 54.0
            p.pos.y = clampf(p.pos.y, ARENA.position.y + 55.0, ARENA.end.y - 55.0)
        elif mode == Mode.SHOCKWAVE_STAND_OFF:
            p.pos.x = clampf(p.pos.x, ARENA.position.x - 90.0, ARENA.end.x + 90.0)
            p.pos.y = clampf(p.pos.y, ARENA.position.y - 90.0, ARENA.end.y + 90.0)
        elif mode == Mode.BUMPER_RING:
            p.pos.x = clampf(p.pos.x, 28.0, 1252.0)
            p.pos.y = clampf(p.pos.y, 28.0, 692.0)
        elif mode == Mode.RELAY_CRATE:
            p.pos.x = clampf(p.pos.x, ARENA.position.x + 24.0, ARENA.end.x - 24.0)
            p.pos.y = clampf(p.pos.y, ARENA.position.y + 24.0, ARENA.end.y - 24.0)
        else:
            p.pos.x = clampf(p.pos.x, ARENA.position.x + 26.0, ARENA.end.x - 26.0)
            p.pos.y = clampf(p.pos.y, ARENA.position.y + 26.0, ARENA.end.y - 26.0)
        players[i] = p

func _use_ability(player_index: int) -> void:
    var p: Dictionary = players[player_index]
    # Leap Guard: every ability becomes a short airborne leap that cannot be hit.
    p.hop_guard = PlayerController.HOP_TIME
    p.hop_time = PlayerController.HOP_TIME
    p.hop_span = PlayerController.HOP_TIME
    game_feel.ring(p.pos, Color("#9beaff"), 40.0, 0.34)
    game_feel.shake(0.10)
    if has_node("/root/MusicManager"):
        get_node("/root/MusicManager").play_sfx("jump")
    if mode == Mode.SHOCKWAVE_STAND_OFF:
        p.ability_cd = 2.2
        shockwave_radius[player_index] = 0.0
        shockwave_origin[player_index] = p.pos
        shockwave_time[player_index] = 0.58
        shockwave_hit[player_index] = false
        players[player_index] = p
        return
    if mode == Mode.WALL_BOUNCE_VOLLEY:
        p.ability_cd = 3.5
        duel_volley_guard[player_index] = 0.7
        players[player_index] = p
        return
    if mode == Mode.GHOST_LANTERN_TAG:
        if player_index == lantern_holder:
            p.ability_cd = 4.0
            p.dash = 0.28
            var burst_direction := _player_direction(player_index)
            if burst_direction != Vector2.ZERO:
                p.vel = burst_direction * 460.0
        else:
            p.ability_cd = 2.0
            var chase_direction: Vector2 = (players[lantern_holder].pos - p.pos).normalized() if lantern_holder >= 0 and lantern_holder < players.size() else Vector2.ZERO
            if chase_direction != Vector2.ZERO:
                p.vel = chase_direction * 400.0
                p.dash = 0.18
        players[player_index] = p
        return
    if mode == Mode.LASER_SWEEPER_HOP:
        p.ability_cd = 1.65
        p.hop_time = 0.58
        p.hop_span = 0.58
        p.vel += Vector2(0.0, -35.0)
        players[player_index] = p
        return
    if mode == Mode.GHOST_TAG:
        if not bool(p.is_ghost):
            p.ability_cd = 1.2
            p.dash = 0.20
            var escape_direction := _player_direction(player_index)
            if escape_direction != Vector2.ZERO:
                p.vel = escape_direction * 440.0
            players[player_index] = p
            return
        p.ability_cd = 1.45
        var target_index := -1
        var nearest := 142.0
        var facing := _player_direction(player_index)
        for j in range(players.size()):
            if j == player_index or not players[j].alive or bool(players[j].is_ghost):
                continue
            var offset: Vector2 = players[j].pos - p.pos
            var distance: float = offset.length()
            if distance < nearest and (facing == Vector2.ZERO or offset.normalized().dot(facing) > 0.15):
                nearest = distance
                target_index = j
        if target_index >= 0:
            _convert_to_ghost(target_index, player_index)
        else:
            banner = "GHOST PULSE MISSED!"
            banner_time = 0.45
        players[player_index] = p
        return
    var character_id: String = p.character.id
    match character_id:
        "pip":
            p.dash = 0.18
            p.ability_cd = 1.8
            var direction := _player_direction(player_index)
            if direction != Vector2.ZERO:
                p.vel = direction * 420.0
        "bramble":
            p.ability_cd = 2.5
            p.vel.y -= 240.0
            _radial_push(player_index, 115.0, 260.0)
        "zuzu":
            p.ability_cd = 2.2
            _radial_push(player_index, 140.0, 300.0)
        "mochi":
            p.ability_cd = 2.0
            _radial_push(player_index, 100.0, 235.0)
            for j in range(objects.size()):
                var obj: Dictionary = objects[j]
                if obj.type == "rock" and obj.pos.distance_to(p.pos) < 120.0:
                    obj.vel = (obj.pos - p.pos).normalized() * 350.0
                    objects[j] = obj
    players[player_index] = p

func _radial_push(source_index: int, radius: float, force: float) -> void:
    var source: Vector2 = players[source_index].pos
    for j in range(players.size()):
        if j == source_index or not players[j].alive:
            continue
        var target: Dictionary = players[j]
        var offset: Vector2 = target.pos - source
        if offset.length() < radius:
            var resistance := float(target.character.weight)
            target.vel += offset.normalized() * force / resistance
            target.stun = maxf(target.stun, 0.12)
            players[j] = target

func _resolve_player_contacts() -> void:
    for i in range(players.size()):
        if not players[i].alive:
            continue
        for j in range(i + 1, players.size()):
            if not players[j].alive:
                continue
            var a: Dictionary = players[i]
            var b: Dictionary = players[j]
            var offset: Vector2 = b.pos - a.pos
            var distance := offset.length()
            if distance < PLAYER_RADIUS * 2.0:
                if mode == Mode.GHOST_TAG and bool(a.is_ghost) != bool(b.is_ghost):
                    if bool(a.is_ghost):
                        _convert_to_ghost(j, i)
                    else:
                        _convert_to_ghost(i, j)
                    continue
                # Resolve exact overlap deterministically instead of leaving players stacked.
                var normal := offset / distance if distance > 0.01 else Vector2.RIGHT.rotated(float(i + j) * PI * 0.5)
                var overlap := PLAYER_RADIUS * 2.0 - distance
                a.pos -= normal * overlap * 0.5
                b.pos += normal * overlap * 0.5
                if mode == Mode.BUMPER_RING:
                    var impact := maxf(150.0, (a.vel - b.vel).length() * 0.7)
                    a.vel -= normal * impact / float(a.character.weight)
                    b.vel += normal * impact / float(b.character.weight)
                elif mode == Mode.CROWN and tag_lock <= 0.0:
                    if crown_holder == i:
                        crown_holder = j
                        tag_lock = 0.5
                        banner = "CROWN PASSED!"
                        banner_time = 0.55
                    elif crown_holder == j:
                        crown_holder = i
                        tag_lock = 0.5
                        banner = "CROWN PASSED!"
                        banner_time = 0.55
                else:
                    var relative_speed: float = (a.vel - b.vel).length()
                    var push: float = 65.0 + relative_speed * 0.32
                    a.vel -= normal * push / float(a.character.weight)
                    b.vel += normal * push / float(b.character.weight)
                    if relative_speed > 130.0 and a.bump_lock <= 0.0 and b.bump_lock <= 0.0:
                        a.bump_lock = 0.35
                        b.bump_lock = 0.35
                        game_feel.shake(minf(0.20, relative_speed / 1500.0))
                        game_feel.burst((a.pos + b.pos) * 0.5, Color("#dbe7ff"), 4, 140.0)
                        if has_node("/root/MusicManager"):
                            get_node("/root/MusicManager").play_sfx("bump")
                players[i] = a
                players[j] = b

func _update_rooftop(delta: float) -> void:
    if elapsed > rooftop_grace_period:
        rooftop_collapse_clock -= delta
        if rooftop_collapse_clock <= 0.0:
            rooftop_collapse_clock = maxf(0.55, 2.3 - elapsed * 0.018)
            _collapse_random_tile()
    for i in range(tiles.size()):
        var tile: Dictionary = tiles[i]
        if tile.gone:
            continue
        if tile.cracked:
            tile.timer -= delta
            if tile.timer <= 0.0:
                tile.gone = true
        tiles[i] = tile

    for i in range(players.size()):
        var p: Dictionary = players[i]
        if not p.alive:
            continue
        var occupied := -1
        for t in range(tiles.size()):
            if not tiles[t].gone and tiles[t].rect.has_point(p.pos):
                occupied = t
                break
        if occupied == -1:
            p.alive = false
            game_feel.shake(0.22)
            game_feel.burst(p.pos, Color("#ff9fb4"), 10, 210.0)
            game_feel.popup(p.pos, "OUT!", Color("#ff9fb4"))
            _trigger_haptic(35)
            if not elimination_order.has(i):
                elimination_order.append(i)
        elif p.last_tile != occupied:
            var tile: Dictionary = tiles[occupied]
            tile.cracked = true
            tile.timer = clampf(1.5 * (match_time / maxf(1.0, ModeProfiles.duration(int(mode)))), 0.45, 1.5)
            tiles[occupied] = tile
            p.last_tile = occupied
        players[i] = p

func _update_meteor(delta: float) -> void:
    spawn_clock -= delta
    if spawn_clock <= 0.0:
        spawn_clock = 0.48
        var is_star := rng.randf() < 0.68
        objects.append({
            "type": "star" if is_star else "rock",
            "pos": Vector2(rng.randf_range(ARENA.position.x + 30, ARENA.end.x - 30), ARENA.position.y - 20),
            "vel": Vector2(rng.randf_range(-35.0, 35.0), rng.randf_range(180.0, 290.0)),
            "radius": 13.0 if is_star else 21.0
        })

    for index in range(objects.size() - 1, -1, -1):
        var obj: Dictionary = objects[index]
        obj.pos += obj.vel * delta
        var consumed := false
        for player_index in range(players.size()):
            var p: Dictionary = players[player_index]
            if not p.alive:
                continue
            if p.pos.distance_to(obj.pos) < PLAYER_RADIUS + float(obj.radius) and not player_controller.is_guarded(p):
                if obj.type == "star":
                    p.score += 1
                    banner = "+1 STAR!"
                else:
                    p.score -= 1
                    p.stun = 0.65
                    p.vel += Vector2(0, 110)
                    banner = "MAGMA HIT!"
                banner_time = 0.35
                players[player_index] = p
                consumed = true
                break
        if consumed or obj.pos.y > ARENA.end.y + 30.0:
            objects.remove_at(index)
        else:
            objects[index] = obj

func _update_crown(delta: float) -> void:
    tag_lock = maxf(0.0, tag_lock - delta)
    if crown_pending:
        return
    crown_fuse -= delta
    if crown_fuse <= 0.0 and crown_holder < players.size():
        crown_pending = true
        var eliminated: Dictionary = players[crown_holder]
        eliminated.alive = false
        _trigger_haptic(40)
        players[crown_holder] = eliminated
        if not elimination_order.has(crown_holder):
            elimination_order.append(crown_holder)
        banner = "%s is out!" % eliminated.name
        banner_time = 1.1
        var survivors := _alive_indices()
        if survivors.size() > 1:
            await get_tree().create_timer(1.0).timeout
            if screen != Screen.PLAYING:
                return
            survivors = _alive_indices()
            if survivors.size() > 1:
                crown_holder = survivors[rng.randi_range(0, survivors.size() - 1)]
                crown_fuse = 12.0 if survivors.size() == 3 else 10.0 if survivors.size() == 2 else 15.0
            crown_pending = false
        else:
            _check_match_end()

func _update_bumper_ring(delta: float) -> void:
    bumper_ring_radius = maxf(168.0, 245.0 - elapsed * 1.65)
    for i in range(players.size()):
        var p: Dictionary = players[i]
        if not p.alive:
            continue
        if p.pos.distance_to(Vector2(640.0, 360.0)) > bumper_ring_radius + PLAYER_RADIUS * 0.35:
            p.alive = false
            players[i] = p
            if not elimination_order.has(i):
                elimination_order.append(i)
            _trigger_haptic(40)
            banner = "%s knocked out!" % p.name
            banner_time = 0.65

func _spawn_relay_crate() -> void:
    objects.append({
        "type": "crate",
        "pos": Vector2(rng.randf_range(ARENA.position.x + 90.0, ARENA.end.x - 90.0), rng.randf_range(ARENA.position.y + 70.0, ARENA.end.y - 70.0)),
        "vel": Vector2.ZERO,
        "carried_by": -1
    })

func _update_relay_crate(delta: float) -> void:
    relay_spawn_clock -= delta
    if relay_spawn_clock <= 0.0 and objects.size() < 8:
        relay_spawn_clock = 2.1
        _spawn_relay_crate()
    for crate_index in range(objects.size() - 1, -1, -1):
        var crate: Dictionary = objects[crate_index]
        var carrier: int = int(crate.carried_by)
        if carrier >= 0:
            if carrier < players.size() and players[carrier].alive:
                crate.pos = players[carrier].pos + Vector2(0.0, -34.0)
                if crate.pos.distance_to(relay_goal_positions[carrier]) <= 54.0:
                    players[carrier].score += 1
                    players[carrier].carrying = false
                    banner = "P%d DELIVERED A CRATE!" % (carrier + 1)
                    banner_time = 0.8
                    objects.remove_at(crate_index)
                    _trigger_haptic(30)
                    continue
            else:
                crate.carried_by = -1
        else:
            crate.pos += crate.vel * delta
            crate.vel = crate.vel.move_toward(Vector2.ZERO, 520.0 * delta)
            crate.pos.x = clampf(crate.pos.x, ARENA.position.x + 18.0, ARENA.end.x - 18.0)
            crate.pos.y = clampf(crate.pos.y, ARENA.position.y + 18.0, ARENA.end.y - 18.0)
            for player_index in range(players.size()):
                if players[player_index].alive and not players[player_index].carrying and players[player_index].pos.distance_to(crate.pos) < 42.0:
                    crate.carried_by = player_index
                    players[player_index].carrying = true
                    banner = "P%d HAS THE CRATE — DELIVER IT!" % (player_index + 1)
                    banner_time = 0.75
                    break
        objects[crate_index] = crate

func _update_ricochet_dodge(delta: float) -> void:
    ricochet_spawn_clock -= delta
    if ricochet_spawn_clock <= 0.0 and objects.size() < 14:
        ricochet_spawn_clock = rng.randf_range(0.72, 1.05)
        var angle := rng.randf_range(0.0, TAU)
        var speed := rng.randf_range(235.0, 335.0)
        var edge := rng.randi_range(0, 3)
        var spawn_pos := Vector2.ZERO
        match edge:
            0:
                spawn_pos = Vector2(ARENA.position.x + 24.0, rng.randf_range(ARENA.position.y + 30.0, ARENA.end.y - 30.0))
                angle = rng.randf_range(-0.95, 0.95)
            1:
                spawn_pos = Vector2(ARENA.end.x - 24.0, rng.randf_range(ARENA.position.y + 30.0, ARENA.end.y - 30.0))
                angle = PI + rng.randf_range(-0.95, 0.95)
            2:
                spawn_pos = Vector2(rng.randf_range(ARENA.position.x + 30.0, ARENA.end.x - 30.0), ARENA.position.y + 24.0)
                angle = PI * 0.5 + rng.randf_range(-0.95, 0.95)
            _:
                spawn_pos = Vector2(rng.randf_range(ARENA.position.x + 30.0, ARENA.end.x - 30.0), ARENA.end.y - 24.0)
                angle = -PI * 0.5 + rng.randf_range(-0.95, 0.95)
        objects.append({
            "type": "ricochet_disc",
            "pos": spawn_pos,
            "vel": Vector2(cos(angle), sin(angle)) * speed,
            "radius": 14.0,
            "life": 9.0
        })

    for disc_index in range(objects.size() - 1, -1, -1):
        var disc: Dictionary = objects[disc_index]
        disc.pos += disc.vel * delta
        disc.life = float(disc.life) - delta
        if disc.pos.x <= ARENA.position.x + 15.0 or disc.pos.x >= ARENA.end.x - 15.0:
            disc.vel.x = -disc.vel.x
            disc.pos.x = clampf(disc.pos.x, ARENA.position.x + 15.0, ARENA.end.x - 15.0)
        if disc.pos.y <= ARENA.position.y + 15.0 or disc.pos.y >= ARENA.end.y - 15.0:
            disc.vel.y = -disc.vel.y
            disc.pos.y = clampf(disc.pos.y, ARENA.position.y + 15.0, ARENA.end.y - 15.0)

        var consumed := false
        for player_index in range(players.size()):
            var p: Dictionary = players[player_index]
            if not p.alive or float(p.hit_lock) > 0.0:
                continue
            if p.pos.distance_to(disc.pos) <= PLAYER_RADIUS + float(disc.radius) and not player_controller.is_guarded(p):
                p.hits = int(p.hits) + 1
                p.hit_lock = 0.85
                p.stun = 0.42
                p.vel += (p.pos - disc.pos).normalized() * 125.0
                if int(p.hits) >= 3:
                    p.alive = false
                    if not elimination_order.has(player_index):
                        elimination_order.append(player_index)
                    banner = "P%d OUT — THREE HITS!" % (player_index + 1)
                else:
                    banner = "P%d HIT — %d/3" % [player_index + 1, p.hits]
                banner_time = 0.8
                players[player_index] = p
                _trigger_haptic(28)
                consumed = true
                break
        if consumed or float(disc.life) <= 0.0:
            objects.remove_at(disc_index)
        else:
            objects[disc_index] = disc

    for i in range(players.size()):
        var p: Dictionary = players[i]
        p.hit_lock = maxf(0.0, float(p.hit_lock) - delta)
        players[i] = p

func _update_color_pad_freeze(delta: float) -> void:
    color_pad_timer -= delta
    if color_pad_timer > 0.0:
        return

    var safe_count := 0
    var target_position: Vector2 = COLOR_PAD_POSITIONS[color_pad_target]
    for player_index in range(players.size()):
        var p: Dictionary = players[player_index]
        if not p.alive:
            continue
        if p.pos.distance_to(target_position) <= 78.0:
            p.score = int(p.score) + 1
            safe_count += 1
        else:
            p.pad_misses = int(p.pad_misses) + 1
            p.stun = 0.45
            if int(p.pad_misses) >= 3:
                p.alive = false
                if not elimination_order.has(player_index):
                    elimination_order.append(player_index)
        players[player_index] = p

    banner = "%s PAD — %d PLAYERS SAFE" % [COLOR_PAD_NAMES[color_pad_target], safe_count]
    banner_time = 0.9
    _trigger_haptic(25)
    color_pad_round += 1
    var previous_target := color_pad_target
    while color_pad_target == previous_target:
        color_pad_target = rng.randi_range(0, COLOR_PAD_POSITIONS.size() - 1)
    color_pad_timer = 4.0

func _convert_to_ghost(target_index: int, source_index: int) -> void:
    if target_index < 0 or target_index >= players.size() or bool(players[target_index].is_ghost):
        return
    var target: Dictionary = players[target_index]
    target.is_ghost = true
    target.ghosted_at = elapsed
    target.stun = 0.55
    target.vel = Vector2.ZERO
    players[target_index] = target
    if not ghost_order.has(target_index):
        ghost_order.append(target_index)
    banner = "%s JOINED THE GHOSTS!" % target.name.to_upper()
    banner_time = 1.0
    _trigger_haptic(45)

func _update_ghost_tag(delta: float) -> void:
    ghost_attack_lock = maxf(0.0, ghost_attack_lock - delta)
    # Touching a runner converts them; the ghost's pulse ability gives it a short-range tag.
    for i in range(players.size()):
        if not players[i].alive or not bool(players[i].is_ghost):
            continue
        for j in range(players.size()):
            if i == j or not players[j].alive or bool(players[j].is_ghost):
                continue
            if players[i].pos.distance_to(players[j].pos) <= PLAYER_RADIUS * 1.55:
                _convert_to_ghost(j, i)
                break
    var runners := 0
    for p in players:
        if p.alive and not bool(p.is_ghost):
            runners += 1
    if runners == 0:
        _finish_match("The ghosts caught everyone!")
    elif match_time <= 0.0:
        _finish_match("The runners escaped the ghost outbreak!")

func _update_ghost_lantern_tag(delta: float) -> void:
    var active_round_delta := minf(delta, maxf(0.0, match_time))
    lantern_transfer_lock = maxf(0.0, lantern_transfer_lock - delta)
    lantern_score_clock -= active_round_delta
    while lantern_score_clock <= 0.0:
        if lantern_holder >= 0 and lantern_holder < players.size() and players[lantern_holder].alive:
            players[lantern_holder].score = int(players[lantern_holder].score) + 1
        lantern_score_clock += 1.0
    if lantern_transfer_lock <= 0.0 and lantern_holder >= 0 and lantern_holder < players.size():
        var holder: Dictionary = players[lantern_holder]
        if not holder.alive:
            var next_holder := -1
            var nearest_distance := INF
            for i in range(players.size()):
                if i == lantern_holder or not players[i].alive:
                    continue
                var distance: float = players[i].pos.distance_to(holder.pos)
                if distance < nearest_distance:
                    nearest_distance = distance
                    next_holder = i
            if next_holder >= 0:
                _transfer_lantern(next_holder)
        else:
            for i in range(players.size()):
                if i == lantern_holder or not players[i].alive:
                    continue
                if players[i].pos.distance_to(holder.pos) <= PLAYER_RADIUS * 1.65:
                    _transfer_lantern(i)
                    break
    if match_time <= 0.0:
        var winner := 0
        for i in range(1, players.size()):
            if int(players[i].score) > int(players[winner].score):
                winner = i
        _finish_match("%s wins Ghost Lantern Tag with %d seconds held!" % [players[winner].name, players[winner].score])

func _transfer_lantern(new_holder: int) -> void:
    if new_holder < 0 or new_holder >= players.size() or new_holder == lantern_holder:
        return
    lantern_holder = new_holder
    lantern_transfer_lock = 0.8
    lantern_score_clock = 1.0
    banner = "%s HAS THE LANTERN!" % players[new_holder].name.to_upper()
    banner_time = 0.8
    _trigger_haptic(28)

func _update_gem_hoard(delta: float) -> void:
    gem_spawn_clock -= delta
    if gem_spawn_clock <= 0.0 and objects.size() < 14:
        gem_spawn_clock = rng.randf_range(0.55, 0.9)
        var golden := rng.randf() < 0.18
        objects.append({
            "type": "gold_gem" if golden else "gem",
            "pos": Vector2(
                rng.randf_range(ARENA.position.x + 34.0, ARENA.end.x - 34.0),
                rng.randf_range(ARENA.position.y + 34.0, ARENA.end.y - 34.0)
            ),
            "phase": rng.randf_range(0.0, TAU)
        })
    for gem_index in range(objects.size() - 1, -1, -1):
        var gem: Dictionary = objects[gem_index]
        gem.phase = float(gem.phase) + delta * 3.0
        var collected := false
        for player_index in range(players.size()):
            if not players[player_index].alive:
                continue
            if players[player_index].pos.distance_to(gem.pos) <= 38.0:
                var value := 3 if gem.type == "gold_gem" else 1
                players[player_index].score = int(players[player_index].score) + value
                banner = "P%d FOUND %s GEM! +%d" % [player_index + 1, "GOLDEN" if value == 3 else "A", value]
                banner_time = 0.65
                _trigger_haptic(18 if value == 1 else 32)
                collected = true
                break
        if collected:
            objects.remove_at(gem_index)
        else:
            objects[gem_index] = gem

func _update_laser_sweeper_hop(delta: float) -> void:
    laser_angle = fposmod(laser_angle + laser_speed * delta, TAU)
    var centre := Vector2(640.0, 360.0)
    var direction := Vector2(cos(laser_angle), sin(laser_angle))
    var beam_start := centre - direction * 900.0
    var beam_end := centre + direction * 900.0
    for i in range(players.size()):
        var p: Dictionary = players[i]
        if not p.alive:
            continue
        if p.hop_guard <= 0.0 and p.hop_time <= 0.0 and p.laser_lock <= 0.0:
            var closest := Geometry2D.get_closest_point_to_segment(p.pos, beam_start, beam_end)
            if p.pos.distance_to(closest) <= 25.0:
                p.laser_hits = int(p.laser_hits) + 1
                p.laser_lock = 0.9
                p.stun = maxf(float(p.stun), 0.22)
                banner = "P%d HIT! %d/%d" % [i + 1, p.laser_hits, laser_hits_to_eliminate]
                banner_time = 0.65
                _trigger_haptic(35)
                if int(p.laser_hits) >= laser_hits_to_eliminate:
                    p.alive = false
                    if not elimination_order.has(i):
                        elimination_order.append(i)
                    banner = "P%d SWEPT OUT!" % (i + 1)
                    banner_time = 1.0
        players[i] = p

func _update_shockwave_stand_off(delta: float) -> void:
    for attacker in range(2):
        if shockwave_time[attacker] <= 0.0:
            continue
        shockwave_time[attacker] = maxf(0.0, float(shockwave_time[attacker]) - delta)
        shockwave_radius[attacker] += 900.0 * delta
        var target := 1 - attacker
        if not shockwave_hit[attacker]:
            var distance: float = shockwave_origin[attacker].distance_to(players[target].pos)
            if absf(distance - shockwave_radius[attacker]) <= 34.0:
                var push_direction: Vector2 = (players[target].pos - shockwave_origin[attacker]).normalized()
                if push_direction == Vector2.ZERO:
                    push_direction = Vector2.RIGHT if attacker == 0 else Vector2.LEFT
                players[target].vel += push_direction * 760.0
                players[target].stun = maxf(float(players[target].stun), 0.32)
                shockwave_hit[attacker] = true
                banner = "P%d SHOCKWAVE CONNECTED!" % (attacker + 1)
                banner_time = 0.65
                _trigger_haptic(26)
        if shockwave_time[attacker] <= 0.0:
            shockwave_radius[attacker] = 0.0
            shockwave_hit[attacker] = false

    var ringouts := [false, false]
    for player_index in range(2):
        var pos: Vector2 = players[player_index].pos
        ringouts[player_index] = pos.x < ARENA.position.x - 48.0 or pos.x > ARENA.end.x + 48.0 or pos.y < ARENA.position.y - 48.0 or pos.y > ARENA.end.y + 48.0
    if ringouts[0] or ringouts[1]:
        if ringouts[0] and ringouts[1]:
            shockwave_points[0] += 1
            shockwave_points[1] += 1
            banner = "DOUBLE RING-OUT! BOTH PLAYERS SCORE"
        else:
            var out_player := 0 if ringouts[0] else 1
            var scorer := 1 - out_player
            shockwave_points[scorer] += 1
            banner = "P%d RING-OUT!  P%d SCORES" % [out_player + 1, scorer + 1]
        banner_time = 0.9
        _trigger_haptic(38)
        for i in range(2):
            players[i].pos = Vector2(430.0, 360.0) if i == 0 else Vector2(850.0, 360.0)
            players[i].vel = Vector2.ZERO
            players[i].stun = 0.0
            shockwave_radius[i] = 0.0
            shockwave_origin[i] = players[i].pos
            shockwave_time[i] = 0.0
            shockwave_hit[i] = false

    if shockwave_points[0] >= 3 or shockwave_points[1] >= 3:
        if shockwave_points[0] == shockwave_points[1]:
            _finish_match("Shockwave Stand-Off ends in a draw!")
        else:
            var winner := 0 if shockwave_points[0] > shockwave_points[1] else 1
            _finish_match("%s wins Shockwave Stand-Off %d–%d!" % [players[winner].name, shockwave_points[winner], shockwave_points[1 - winner]])
    elif match_time <= 0.0:
        if shockwave_points[0] == shockwave_points[1]:
            _finish_match("Shockwave Stand-Off ends in a draw!")
        else:
            var winner := 0 if shockwave_points[0] > shockwave_points[1] else 1
            _finish_match("%s wins Shockwave Stand-Off %d–%d!" % [players[winner].name, shockwave_points[winner], shockwave_points[1 - winner]])

func _update_wall_bounce_volley(delta: float) -> void:
    for i in range(2):
        duel_volley_guard[i] = maxf(0.0, float(duel_volley_guard[i]) - delta)
    duel_orb_pos += duel_orb_vel * delta
    if duel_orb_pos.y <= ARENA.position.y + 18.0:
        duel_orb_pos.y = ARENA.position.y + 18.0
        duel_orb_vel.y = absf(duel_orb_vel.y)
    elif duel_orb_pos.y >= ARENA.end.y - 18.0:
        duel_orb_pos.y = ARENA.end.y - 18.0
        duel_orb_vel.y = -absf(duel_orb_vel.y)
    if duel_orb_vel.x < 0.0 and duel_orb_pos.x <= players[0].pos.x + 25.0:
        var offset_left: float = (duel_orb_pos.y - players[0].pos.y) / 90.0
        if absf(duel_orb_pos.y - players[0].pos.y) <= 74.0 + (42.0 if duel_volley_guard[0] > 0.0 else 0.0):
            duel_orb_pos.x = players[0].pos.x + 25.0
            duel_orb_vel.x = minf(absf(duel_orb_vel.x) * 1.035, 600.0)
            duel_orb_vel.y = clampf(duel_orb_vel.y + offset_left * 210.0 + players[0].vel.y * 0.18, -390.0, 390.0)
            _trigger_haptic(12)
        else:
            _score_volley_point(1)
    elif duel_orb_vel.x > 0.0 and duel_orb_pos.x >= players[1].pos.x - 25.0:
        var offset_right: float = (duel_orb_pos.y - players[1].pos.y) / 90.0
        if absf(duel_orb_pos.y - players[1].pos.y) <= 74.0 + (42.0 if duel_volley_guard[1] > 0.0 else 0.0):
            duel_orb_pos.x = players[1].pos.x - 25.0
            duel_orb_vel.x = -minf(absf(duel_orb_vel.x) * 1.035, 600.0)
            duel_orb_vel.y = clampf(duel_orb_vel.y + offset_right * 210.0 + players[1].vel.y * 0.18, -390.0, 390.0)
            _trigger_haptic(12)
        else:
            _score_volley_point(0)
    if duel_volley_points[0] >= 5 or duel_volley_points[1] >= 5:
        var winner := 0 if duel_volley_points[0] > duel_volley_points[1] else 1
        _finish_match("%s wins Wall Bounce Volley %d–%d!" % [players[winner].name, duel_volley_points[winner], duel_volley_points[1 - winner]])
    elif match_time <= 0.0:
        if duel_volley_points[0] == duel_volley_points[1]:
            _finish_match("Wall Bounce Volley ends in a draw!")
        else:
            var winner := 0 if duel_volley_points[0] > duel_volley_points[1] else 1
            _finish_match("%s wins Wall Bounce Volley %d–%d!" % [players[winner].name, duel_volley_points[winner], duel_volley_points[1 - winner]])

func _score_volley_point(player_index: int) -> void:
    duel_volley_points[player_index] += 1
    banner = "P%d SCORES!  %d–%d" % [player_index + 1, duel_volley_points[0], duel_volley_points[1]]
    banner_time = 0.9
    _trigger_haptic(30)
    duel_orb_pos = Vector2(640.0, 360.0)
    var serve_direction := 1.0 if player_index == 0 else -1.0
    duel_orb_vel = Vector2(serve_direction * 370.0, rng.randf_range(-150.0, 150.0))
    for i in range(2):
        players[i].pos.y = 360.0
        players[i].vel = Vector2.ZERO

func _mirror_tug_timeout_winner() -> int:
    var offset := duel_orb_pos.x - 640.0
    if absf(offset) <= 10.0:
        return -1
    return 1 if offset < 0.0 else 0

func _twin_switch_timeout_winner() -> int:
    if duel_switch_points[0] > duel_switch_points[1]:
        return 0
    if duel_switch_points[1] > duel_switch_points[0]:
        return 1
    var distances: Array[float] = []
    for i in range(2):
        var target_index: int = duel_switch_progress[i] % DUEL_SWITCH_ROUTES[i].size()
        distances.append(players[i].pos.distance_to(DUEL_SWITCH_ROUTES[i][target_index]))
    if is_equal_approx(distances[0], distances[1]):
        return -1
    return 0 if distances[0] < distances[1] else 1

func _update_mirror_tug(delta: float) -> void:
    # Players push the shared core by running into it; damping keeps the contest readable.
    for i in range(players.size()):
        var p: Dictionary = players[i]
        if not p.alive:
            continue
        var offset: Vector2 = duel_orb_pos - p.pos
        if offset.length() < 48.0 and offset.length() > 0.01:
            var push_strength: float = 520.0 + p.vel.length() * 0.35
            duel_orb_vel += offset.normalized() * push_strength * delta
    duel_orb_pos += duel_orb_vel * delta
    duel_orb_vel = duel_orb_vel.move_toward(Vector2.ZERO, 300.0 * delta)
    duel_orb_pos.y = clampf(duel_orb_pos.y, ARENA.position.y + 28.0, ARENA.end.y - 28.0)
    if duel_orb_pos.x <= ARENA.position.x + 18.0:
        _finish_match("%s scores! P2 wins Mirror Tug." % players[1].name)
    elif duel_orb_pos.x >= ARENA.end.x - 18.0:
        _finish_match("%s scores! P1 wins Mirror Tug." % players[0].name)
    elif match_time <= 0.0:
        var timeout_winner := _mirror_tug_timeout_winner()
        _finish_match("Mirror Tug ends in a draw!" if timeout_winner < 0 else "%s wins Mirror Tug on centre control!" % players[timeout_winner].name)

func _update_twin_switch(delta: float) -> void:
    for i in range(2):
        var p: Dictionary = players[i]
        if not p.alive:
            continue
        var target_index: int = duel_switch_progress[i] % DUEL_SWITCH_ROUTES[i].size()
        if p.pos.distance_to(DUEL_SWITCH_ROUTES[i][target_index]) <= 38.0:
            duel_switch_progress[i] += 1
            duel_switch_points[i] += 1
            banner = "P%d SWITCH %d/5" % [i + 1, duel_switch_points[i]]
            banner_time = 0.55
            if duel_switch_points[i] >= 5:
                _finish_match("%s wins Twin Switch Sprint!" % p.name)
                return
    if match_time <= 0.0:
        var timeout_winner := _twin_switch_timeout_winner()
        _finish_match("Twin Switch Sprint ends in a draw!" if timeout_winner < 0 else "%s wins Twin Switch Sprint on checkpoints!" % players[timeout_winner].name)

func _alive_indices() -> Array[int]:
    var alive: Array[int] = []
    for i in range(players.size()):
        if players[i].alive:
            alive.append(i)
    return alive

func _check_match_end() -> void:
    if screen != Screen.PLAYING:
        return
    if mode == Mode.MIRROR_TUG or mode == Mode.TWIN_SWITCH or mode == Mode.WALL_BOUNCE_VOLLEY or mode == Mode.SHOCKWAVE_STAND_OFF:
        return
    if mode == Mode.GHOST_TAG:
        return
    if mode == Mode.GHOST_LANTERN_TAG:
        return
    if mode == Mode.GEM_HOARD:
        if match_time <= 0.0:
            var gem_winner := 0
            for i in range(1, players.size()):
                if int(players[i].score) > int(players[gem_winner].score):
                    gem_winner = i
            _finish_match("%s wins Gem Hoard Scramble with %d gems points!" % [players[gem_winner].name, players[gem_winner].score])
        return
    if mode == Mode.LASER_SWEEPER_HOP:
        var laser_survivors := _alive_indices()
        if laser_survivors.size() <= 1:
            _finish_match("%s wins Laser Sweeper Hop!" % players[laser_survivors[0]].name if laser_survivors.size() == 1 else "The laser swept everyone out!")
        elif match_time <= 0.0:
            var laser_winner: int = laser_survivors[0]
            for player_index in laser_survivors:
                if int(players[player_index].laser_hits) < int(players[laser_winner].laser_hits):
                    laser_winner = player_index
            _finish_match("%s survives with %d hits!" % [players[laser_winner].name, players[laser_winner].laser_hits])
        return
    if mode == Mode.COLOR_PAD_FREEZE:
        var pad_survivors := _alive_indices()
        if pad_survivors.size() <= 1:
            _finish_match("%s wins Color Pad Freeze!" % players[pad_survivors[0]].name if pad_survivors.size() == 1 else "Everyone missed the pads — draw!")
        elif match_time <= 0.0:
            var pad_winner: int = pad_survivors[0]
            for player_index in pad_survivors:
                if int(players[player_index].score) > int(players[pad_winner].score):
                    pad_winner = player_index
            _finish_match("%s wins with %d safe rounds!" % [players[pad_winner].name, players[pad_winner].score])
        return
    if mode == Mode.RICOCHET_DODGE:
        var survivors := _alive_indices()
        if survivors.size() <= 1:
            _finish_match("%s wins Ricochet Dodge!" % players[survivors[0]].name if survivors.size() == 1 else "Everyone was hit — draw!")
        elif match_time <= 0.0:
            var winner: int = survivors[0]
            for player_index in survivors:
                if int(players[player_index].hits) < int(players[winner].hits):
                    winner = player_index
            _finish_match("%s wins with %d hits survived!" % [players[winner].name, 3 - int(players[winner].hits)])
        return
    if mode == Mode.RELAY_CRATE:
        if match_time <= 0.0:
            var leader := 0
            for i in range(1, players.size()):
                if int(players[i].score) > int(players[leader].score):
                    leader = i
            _finish_match("%s wins Relay Crate Rush with %d deliveries!" % [players[leader].name, players[leader].score])
        return
    if mode == Mode.BUMPER_RING:
        var survivors := _alive_indices()
        if survivors.size() <= 1:
            if survivors.is_empty():
                _finish_match("The ring is empty — draw!")
            else:
                _finish_match("%s wins the ring!" % players[survivors[0]].name)
            return
        if match_time <= 0.0:
            var winner := survivors[0]
            for player_index in survivors:
                if players[player_index].pos.distance_to(Vector2(640.0, 360.0)) < players[winner].pos.distance_to(Vector2(640.0, 360.0)):
                    winner = player_index
            _finish_match("%s holds the centre and wins!" % players[winner].name)
        return
    if mode == Mode.METEOR:
        if match_time <= 0.0:
            var best_index := 0
            for i in range(1, players.size()):
                if players[i].score > players[best_index].score:
                    best_index = i
            _finish_match("%s wins with %d points!" % [players[best_index].name, players[best_index].score])
    else:
        var alive := _alive_indices()
        if alive.size() == 1:
            _finish_match("%s wins!" % players[alive[0]].name)
        elif alive.is_empty():
            _finish_match("It's a draw!")

func _finish_match(message: String) -> void:
    if screen != Screen.PLAYING:
        return
    screen = Screen.RESULTS
    result_text = message
    if has_node("/root/MusicManager"):
        get_node("/root/MusicManager").play_home_theme(0.8)
        get_node("/root/MusicManager").play_sfx("draw" if message.to_lower().contains("draw") else "win")
    _award_match_points()
    var platform := get_node_or_null("/root/AndroidPlatform")
    if platform and platform.has_method("set_keep_screen_on"):
        platform.set_keep_screen_on(false)
    _trigger_haptic(45)
    menu_panel.visible = true
    pause_button.visible = false
    hud.visible = false
    sub_hud.visible = false
    var box := _clear_panel()
    box.add_child(_make_creator_credit(15))
    var title := Label.new()
    title.text = "ROUND RESULTS" if cup_active else "MATCH RESULTS"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 32)
    title.add_theme_color_override("font_color", Color("#ffe08a"))
    box.add_child(title)

    var result := Label.new()
    result.text = result_text
    result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result.add_theme_font_size_override("font_size", 20)
    box.add_child(result)

    var ranking := _get_results_ranking()
    var highest := -999999
    if cup_active:
        for player_index in ranking:
            highest = maxi(highest, int(cup_points[player_index]))
    for place in range(ranking.size()):
        var player_index: int = ranking[place]
        var p: Dictionary = players[player_index]
        var row := HBoxContainer.new()
        row.alignment = BoxContainer.ALIGNMENT_CENTER
        row.add_theme_constant_override("separation", 12)
        var rank_label := Label.new()
        var has_crown := cup_active and int(cup_points[player_index]) == highest and highest > 0
        rank_label.text = ("👑 " if has_crown else "") + "#" + str(place + 1)
        rank_label.custom_minimum_size = Vector2(76, 36)
        rank_label.add_theme_color_override("font_color", Color("#ffd24d") if has_crown or place == 0 else Color.WHITE)
        row.add_child(rank_label)
        var name_label := Label.new()
        name_label.text = "P%d  %s" % [player_index + 1, p.name]
        name_label.custom_minimum_size = Vector2(190, 36)
        row.add_child(name_label)
        var points_label := Label.new()
        var detail := ""
        if mode == Mode.METEOR:
            detail = "%d stars" % int(p.score)
        elif mode == Mode.RELAY_CRATE:
            detail = "%d deliveries" % int(p.score)
        elif mode == Mode.GEM_HOARD:
            detail = "%d gem points" % int(p.score)
        elif mode == Mode.GHOST_LANTERN_TAG:
            detail = "%d seconds held" % int(p.score)
        elif mode == Mode.WALL_BOUNCE_VOLLEY:
            detail = "%d points" % duel_volley_points[player_index]
        elif mode == Mode.SHOCKWAVE_STAND_OFF:
            detail = "%d ring-outs" % shockwave_points[player_index]
        elif mode == Mode.RICOCHET_DODGE:
            detail = "%d/3 hits" % int(p.hits)
        elif mode == Mode.COLOR_PAD_FREEZE:
            detail = "%d safe · %d misses" % [int(p.score), int(p.pad_misses)]
        elif mode == Mode.GHOST_TAG:
            detail = "Ghost" if bool(p.is_ghost) else "Escaped"
        elif mode == Mode.LASER_SWEEPER_HOP:
            detail = "%d/%d hits" % [int(p.laser_hits), laser_hits_to_eliminate]
        elif mode == Mode.GEM_HOARD:
            detail = "%d gem points" % int(p.score)
        else:
            detail = "Survived" if p.alive else "Eliminated"
        points_label.text = ("%d CUP PTS (+%d)" % [int(cup_points[player_index]), int(match_points[player_index])]) if cup_active else ("%d MATCH PTS" % int(match_points[player_index]))
        points_label.text += "  ·  " + detail
        points_label.custom_minimum_size = Vector2(150, 36)
        points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        row.add_child(points_label)
        box.add_child(row)

    if cup_active:
        var cup_header := Label.new()
        cup_header.text = "PARTY CUP  ·  ROUND %d/3" % (cup_round_index + 1)
        cup_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        cup_header.add_theme_color_override("font_color", Color("#ffe08a"))
        box.add_child(cup_header)

    var restart := Button.new()
    restart.text = "RESTART ROUND"
    restart.custom_minimum_size = Vector2(0, 48)
    restart.pressed.connect(_restart_game)
    box.add_child(restart)

    if cup_active:
        var advance := Button.new()
        advance.text = "NEXT ROUND" if cup_round_index < cup_modes.size() - 1 else "FINISH MATCH"
        advance.custom_minimum_size = Vector2(0, 52)
        advance.pressed.connect(_advance_cup)
        box.add_child(advance)

    var back := Button.new()
    back.text = "BACK TO LOBBY"
    back.custom_minimum_size = Vector2(0, 48)
    back.pressed.connect(_reload_to_menu)
    box.add_child(back)

func _get_results_ranking() -> Array[int]:
    var ranking: Array[int] = []
    for i in range(players.size()):
        ranking.append(i)
    if mode == Mode.BUMPER_RING:
        ranking.clear()
        var ring_survivors := _alive_indices()
        if match_time <= 0.0:
            ring_survivors.sort_custom(func(a: int, b: int) -> bool:
                return players[a].pos.distance_squared_to(Vector2(640.0, 360.0)) < players[b].pos.distance_squared_to(Vector2(640.0, 360.0))
            )
        ranking.append_array(ring_survivors)
        for i in range(elimination_order.size() - 1, -1, -1):
            var eliminated_index: int = elimination_order[i]
            if not ranking.has(eliminated_index):
                ranking.append(eliminated_index)
    elif mode == Mode.LASER_SWEEPER_HOP:
        ranking.clear()
        var laser_survivors := _alive_indices()
        laser_survivors.sort_custom(func(a: int, b: int) -> bool:
            if int(players[a].laser_hits) == int(players[b].laser_hits):
                return a < b
            return int(players[a].laser_hits) < int(players[b].laser_hits)
        )
        ranking.append_array(laser_survivors)
        for i in range(elimination_order.size() - 1, -1, -1):
            var eliminated_index: int = elimination_order[i]
            if not ranking.has(eliminated_index):
                ranking.append(eliminated_index)
    elif mode == Mode.SHOCKWAVE_STAND_OFF:
        ranking = [0, 1] if shockwave_points[0] >= shockwave_points[1] else [1, 0]
    elif mode == Mode.WALL_BOUNCE_VOLLEY:
        ranking = [0, 1] if duel_volley_points[0] >= duel_volley_points[1] else [1, 0]
    elif mode == Mode.GHOST_TAG:
        var runners: Array[int] = []
        for i in range(players.size()):
            if not bool(players[i].is_ghost):
                runners.append(i)
        if match_time <= 0.0:
            # All runners who survive the timer share first place; earlier ghosts
            # rank ahead of players they successfully converted.
            ranking = runners
            for player_index in ghost_order:
                if not ranking.has(player_index):
                    ranking.append(player_index)
        else:
            # If every runner is converted, the first ghost wins the outbreak.
            for player_index in ghost_order:
                if not ranking.has(player_index):
                    ranking.append(player_index)
            for i in range(players.size()):
                if not ranking.has(i):
                    ranking.append(i)
    elif mode == Mode.COLOR_PAD_FREEZE:
        ranking.sort_custom(func(a: int, b: int) -> bool:
            if players[a].alive != players[b].alive:
                return players[a].alive
            if int(players[a].score) == int(players[b].score):
                return int(players[a].pad_misses) < int(players[b].pad_misses)
            return int(players[a].score) > int(players[b].score)
        )
    elif mode == Mode.RICOCHET_DODGE:
        ranking.sort_custom(func(a: int, b: int) -> bool:
            if players[a].alive != players[b].alive:
                return players[a].alive
            if int(players[a].hits) == int(players[b].hits):
                return a < b
            return int(players[a].hits) < int(players[b].hits)
        )
    elif mode == Mode.METEOR or mode == Mode.RELAY_CRATE or mode == Mode.GEM_HOARD or mode == Mode.GHOST_LANTERN_TAG:
        ranking.sort_custom(func(a: int, b: int) -> bool:
            if int(players[a].score) == int(players[b].score):
                return a < b
            return int(players[a].score) > int(players[b].score)
        )
    elif mode == Mode.MIRROR_TUG:
        if result_text.contains("draw"):
            return ranking
        var winner_index := _mirror_tug_timeout_winner()
        if winner_index >= 0:
            ranking.erase(winner_index)
            ranking.push_front(winner_index)
    elif mode == Mode.TWIN_SWITCH:
        if match_time <= 0.0:
            var timeout_winner := _twin_switch_timeout_winner()
            if timeout_winner >= 0:
                ranking = [timeout_winner, 1 - timeout_winner]
        else:
            ranking.sort_custom(func(a: int, b: int) -> bool:
                if int(duel_switch_points[a]) == int(duel_switch_points[b]):
                    return a < b
                return int(duel_switch_points[a]) > int(duel_switch_points[b])
            )
    else:
        ranking.clear()
        var survivors := _alive_indices()
        ranking.append_array(survivors)
        for i in range(elimination_order.size() - 1, -1, -1):
            var eliminated_index: int = elimination_order[i]
            if not ranking.has(eliminated_index):
                ranking.append(eliminated_index)
        for i in range(players.size()):
            if not ranking.has(i):
                ranking.append(i)
    return ranking

func _players_tied(a: int, b: int) -> bool:
    if a == b:
        return true
    match mode:
        Mode.BUMPER_RING:
            if _alive_indices().is_empty():
                return true
            return players[a].alive and players[b].alive and (match_time > 0.0 or is_equal_approx(players[a].pos.distance_squared_to(Vector2(640.0, 360.0)), players[b].pos.distance_squared_to(Vector2(640.0, 360.0))))
        Mode.LASER_SWEEPER_HOP:
            if _alive_indices().is_empty():
                return true
            return players[a].alive and players[b].alive and int(players[a].laser_hits) == int(players[b].laser_hits)
        Mode.GHOST_TAG:
            if match_time <= 0.0:
                return not bool(players[a].is_ghost) and not bool(players[b].is_ghost)
            return false
        Mode.METEOR, Mode.RELAY_CRATE, Mode.GEM_HOARD, Mode.GHOST_LANTERN_TAG:
            return int(players[a].score) == int(players[b].score)
        Mode.COLOR_PAD_FREEZE:
            return players[a].alive == players[b].alive and int(players[a].score) == int(players[b].score) and int(players[a].pad_misses) == int(players[b].pad_misses)
        Mode.RICOCHET_DODGE:
            return players[a].alive == players[b].alive and int(players[a].hits) == int(players[b].hits)
        Mode.TWIN_SWITCH:
            if int(duel_switch_points[a]) != int(duel_switch_points[b]):
                return false
            if match_time <= 0.0:
                return _twin_switch_timeout_winner() < 0
            return true
        Mode.WALL_BOUNCE_VOLLEY:
            return duel_volley_points[a] == duel_volley_points[b]
        Mode.SHOCKWAVE_STAND_OFF:
            return shockwave_points[a] == shockwave_points[b]
        Mode.MIRROR_TUG:
            return result_text.contains("draw")
        _:
            if _alive_indices().is_empty():
                return true
            return players[a].alive and players[b].alive

func _award_match_points() -> void:
    match_points = [0, 0, 0, 0]
    cup_round_awards = [0, 0, 0, 0]
    var ranking := _get_results_ranking()
    var place := 0
    while place < ranking.size():
        var end_place := place + 1
        while end_place < ranking.size() and _players_tied(ranking[place], ranking[end_place]):
            end_place += 1
        var award: int = [3, 2, 1, 0][mini(place, 3)]
        for index in range(place, end_place):
            var player_index: int = ranking[index]
            match_points[player_index] = award
            cup_round_awards[player_index] = award
            if cup_active:
                cup_points[player_index] += award
        place = end_place

func _trigger_haptic(duration_ms: int = 35) -> void:
    if screen == Screen.PLAYING:
        var audio := get_node_or_null("/root/MusicManager")
        if audio and audio.has_method("play_sfx"):
            audio.play_sfx("impact")
    if not bool(settings_values.get("haptics", true)):
        return
    var platform := get_node_or_null("/root/AndroidPlatform")
    if platform and platform.has_method("vibrate_impact"):
        platform.vibrate_impact(duration_ms)

func _advance_cup() -> void:
    if not cup_active:
        return
    cup_round_index += 1
    if cup_round_index < cup_modes.size():
        _start_game(cup_modes[cup_round_index])
        return
    var highest_points := 0
    for i in range(selected_players):
        highest_points = maxi(highest_points, int(cup_points[i]))
    var champions: Array[String] = []
    for i in range(selected_players):
        if int(cup_points[i]) == highest_points:
            champions.append(str(players[i].name))
    cup_active = false
    screen = Screen.RESULTS
    menu_panel.visible = true
    pause_button.visible = false
    hud.visible = false
    sub_hud.visible = false
    var box := _clear_panel()
    box.add_child(_make_creator_credit(15))
    var title := Label.new()
    title.text = "PARTY CUP CHAMPION"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 32)
    title.add_theme_color_override("font_color", Color("#ffe08a"))
    box.add_child(title)
    var winner := Label.new()
    winner.text = "%s %s the cup!" % [", ".join(champions), "win" if champions.size() > 1 else "wins"]
    winner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    winner.add_theme_font_size_override("font_size", 24)
    box.add_child(winner)
    for i in range(selected_players):
        var line := Label.new()
        line.text = "%s  ·  %d CUP POINTS" % [players[i].name, cup_points[i]]
        line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        box.add_child(line)
    var back := Button.new()
    back.text = "BACK TO MENU"
    back.custom_minimum_size = Vector2(0, 48)
    back.pressed.connect(_reload_to_menu)
    box.add_child(back)

func _update_countdown_feedback() -> void:
    if match_time <= 0.0 or match_time > 5.0:
        return
    var tick := ceili(maxf(0.0, match_time))
    if tick == last_countdown_tick:
        return
    last_countdown_tick = tick
    game_feel.shake(0.05 + 0.01 * float(5 - tick))
    if has_node("/root/MusicManager"):
        get_node("/root/MusicManager").play_sfx("countdown")

func _collapse_random_tile() -> void:
    var candidates: Array[int] = []
    for i in range(tiles.size()):
        var tile: Dictionary = tiles[i]
        if not tile.gone and not tile.cracked:
            candidates.append(i)
    if candidates.is_empty():
        return
    var index: int = candidates[rng.randi_range(0, candidates.size() - 1)]
    var tile: Dictionary = tiles[index]
    tile.cracked = true
    tile.timer = 1.0
    tiles[index] = tile
    game_feel.burst(tile.rect.get_center(), Color("#93a7c4"), 5, 130.0)
    game_feel.shake(0.06)

func _update_hud() -> void:
    hud.text = ModeProfiles.display_name(int(mode))
    var player_lines: Array[String] = []
    for i in range(players.size()):
        var p: Dictionary = players[i]
        player_lines.append("P%d %s: %d%s" % [i + 1, p.name, p.score, "" if p.alive else " OUT"])
    if mode == Mode.METEOR:
        sub_hud.text = "Time %02d  |  %s" % [ceili(maxf(0.0, match_time)), "     ".join(player_lines)]
    elif mode == Mode.CROWN:
        sub_hud.text = "Fuse %.1fs  |  Crown P%d  |  Time %02d  |  %s" % [maxf(0.0, crown_fuse), crown_holder + 1, ceili(maxf(0.0, match_time)), "     ".join(player_lines)]
    elif mode == Mode.BUMPER_RING:
        sub_hud.text = "Ring radius %d  |  Time %02d  |  Stay inside!" % [roundi(bumper_ring_radius), ceili(maxf(0.0, match_time))]
    elif mode == Mode.RELAY_CRATE:
        sub_hud.text = "Deliveries: " + "  |  ".join(player_lines) + "  |  Time %02d" % ceili(maxf(0.0, match_time))
    elif mode == Mode.GEM_HOARD:
        sub_hud.text = "COLLECT GEMS  ·  GOLD = 3 POINTS  ·  %02d s  ·  " % ceili(maxf(0.0, match_time)) + "   ".join(player_lines)
    elif mode == Mode.GHOST_LANTERN_TAG:
        sub_hud.text = "HOLD THE LANTERN TO SCORE  ·  P%d CARRIES IT  ·  %02d s  ·  " % [lantern_holder + 1, ceili(maxf(0.0, match_time))] + "   ".join(player_lines)
    elif mode == Mode.WALL_BOUNCE_VOLLEY:
        sub_hud.text = "FIRST TO 5  ·  P1 %d — %d P2  ·  %02d s  ·  ABILITY = WIDER PADDLE" % [duel_volley_points[0], duel_volley_points[1], ceili(maxf(0.0, match_time))]
    elif mode == Mode.SHOCKWAVE_STAND_OFF:
        sub_hud.text = "FIRST TO 3 RING-OUTS  ·  P1 %d — %d P2  ·  %02d s  ·  ABILITY = SHOCKWAVE" % [shockwave_points[0], shockwave_points[1], ceili(maxf(0.0, match_time))]
    elif mode == Mode.LASER_SWEEPER_HOP:
        var laser_lines: Array[String] = []
        for i in range(players.size()):
            laser_lines.append("P%d %d/%d hits%s" % [i + 1, players[i].laser_hits, laser_hits_to_eliminate, " OUT" if not players[i].alive else ""])
        sub_hud.text = "HOP OVER THE SWEEPING BEAM  |  %02d s  |  %s" % [ceili(maxf(0.0, match_time)), "   ".join(laser_lines)]
    elif mode == Mode.GHOST_TAG:
        var ghost_lines: Array[String] = []
        for i in range(players.size()):
            ghost_lines.append("P%d %s" % [i + 1, "GHOST" if players[i].is_ghost else "RUNNER"])
        sub_hud.text = "ESCAPE THE GHOSTS  |  %02d s  |  %s" % [ceili(maxf(0.0, match_time)), "   ".join(ghost_lines)]
    elif mode == Mode.COLOR_PAD_FREEZE:
        var pad_lines: Array[String] = []
        for i in range(players.size()):
            pad_lines.append("P%d %d pts · %d misses" % [i + 1, players[i].score, players[i].pad_misses])
        sub_hud.text = "GET TO %s  |  %.1fs  |  %s" % [COLOR_PAD_NAMES[color_pad_target], maxf(0.0, color_pad_timer), "   ".join(pad_lines)]
    elif mode == Mode.RICOCHET_DODGE:
        var hit_lines: Array[String] = []
        for i in range(players.size()):
            hit_lines.append("P%d %d/3 hits" % [i + 1, players[i].hits])
        sub_hud.text = "Dodge the bouncing discs  |  " + "   ".join(hit_lines) + "  |  %02d s" % ceili(maxf(0.0, match_time))
    elif mode == Mode.MIRROR_TUG:
        sub_hud.text = "PUSH THE CORE TO YOUR GOAL  ·  %02d s REMAINING" % ceili(maxf(0.0, match_time))
    elif mode == Mode.TWIN_SWITCH:
        sub_hud.text = "P1: %d/5 switches  |  P2: %d/5 switches  ·  %02d s" % [duel_switch_points[0], duel_switch_points[1], ceili(maxf(0.0, match_time))]
    else:
        sub_hud.text = "Time %02d  |  %s" % [ceili(maxf(0.0, match_time)), "     ".join(player_lines)]
    sub_hud.text = "OBJECTIVE: %s  |  %s" % [ModeProfiles.objective(int(mode)), sub_hud.text]

func _draw_menu_backdrop() -> void:
    # Original arcade-party stage: vivid violet depth with warm floor lights.
    draw_rect(Rect2(0, 0, 1280, 720), Color("#170d3e"), true)
    for band in range(36):
        var y := float(band) * 20.0
        var t := float(band) / 35.0
        var colour := Color("#28105e").lerp(Color("#7020a8"), t)
        draw_rect(Rect2(0, y, 1280, 21), colour, true)
    draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(390, 0), Vector2(0, 720)]), Color("#4523a0", 0.34))
    draw_colored_polygon(PackedVector2Array([Vector2(1280, 0), Vector2(1280, 720), Vector2(900, 720)]), Color("#d52d91", 0.18))
    # Soft spotlight cones and a layered stage floor.
    draw_colored_polygon(PackedVector2Array([Vector2(180, 0), Vector2(480, 0), Vector2(760, 720), Vector2(470, 720)]), Color("#a67bff", 0.055))
    draw_colored_polygon(PackedVector2Array([Vector2(850, 0), Vector2(1060, 0), Vector2(790, 720), Vector2(610, 720)]), Color("#56eaff", 0.045))
    draw_rect(Rect2(0, 636, 1280, 84), Color("#160b36", 0.52), true)
    draw_line(Vector2(0, 636), Vector2(1280, 636), Color("#e4a4ff", 0.24), 3.0, true)
    for i in range(9):
        var x := 48.0 + float(i) * 148.0
        draw_arc(Vector2(x, 642), 34.0, PI, TAU, 28, Color("#ffca70", 0.16), 3.0, true)
    # Decorative floating rings and confetti; deterministic for low-end devices.
    for i in range(7):
        var x := float((i * 191 + 92) % 1280)
        var y := float((i * 107 + 55) % 580)
        var radius := 24.0 + float(i % 3) * 11.0
        var tint: Color = [Color("#ffe08a"), Color("#7cecff"), Color("#ff79ad"), Color("#a7ee83")][i % 4]
        draw_arc(Vector2(x, y), radius, 0.25, 5.6, 40, Color(tint, 0.14), 3.0, true)
        draw_circle(Vector2(x + radius * 0.72, y - radius * 0.55), 3.0, Color(tint, 0.42))
    for i in range(32):
        var x := float((i * 197 + 83) % 1280)
        var y := float((i * 113 + 41) % 620)
        var radius := 1.5 + float(i % 4) * 0.8
        var tint: Color = [Color("#ffe08a"), Color("#7cecff"), Color("#ff79ad"), Color("#a7ee83")][i % 4]
        draw_circle(Vector2(x, y), radius, Color(tint, 0.28))
    draw_arc(Vector2(160, 350), 190.0, -1.2, 1.2, 64, Color("#a77cff", 0.22), 24.0, true)
    draw_arc(Vector2(1120, 340), 210.0, 1.9, 4.3, 64, Color("#50eaff", 0.15), 20.0, true)

func _draw_arena_backdrop() -> void:
    var floor_colour := Color("#284c71")
    var trim_colour := Color("#62e5e0")
    match mode:
        Mode.ROOFTOP:
            floor_colour = Color("#315b78")
            trim_colour = Color("#75e8dc")
        Mode.METEOR, Mode.GEM_HOARD:
            floor_colour = Color("#29265c")
            trim_colour = Color("#9b8bff")
        Mode.CROWN, Mode.GHOST_TAG, Mode.GHOST_LANTERN_TAG:
            floor_colour = Color("#3d285e")
            trim_colour = Color("#ff8bd0")
        Mode.RELAY_CRATE, Mode.BUMPER_RING:
            floor_colour = Color("#36534d")
            trim_colour = Color("#c5f18a")
        Mode.WALL_BOUNCE_VOLLEY, Mode.MIRROR_TUG, Mode.TWIN_SWITCH:
            floor_colour = Color("#244e73")
            trim_colour = Color("#ffd36e")
        Mode.LASER_SWEEPER_HOP, Mode.SHOCKWAVE_STAND_OFF, Mode.RICOCHET_DODGE:
            floor_colour = Color("#4b294b")
            trim_colour = Color("#ff987b")
        Mode.COLOR_PAD_FREEZE:
            floor_colour = Color("#35456e")
            trim_colour = Color("#8deaff")
    draw_rect(Rect2(0, 0, 1280, 720), Color("#17162e"), true)
    if mode == Mode.WALL_BOUNCE_VOLLEY:
        # Bright poolside court, inspired by toy-like party arenas but fully original.
        draw_rect(Rect2(0, 0, 1280, 720), Color("#218b55"), true)
        for i in range(24):
            var leaf_x := float((i * 173 + 39) % 1280)
            var leaf_y := float((i * 97 + 21) % 720)
            var leaf_tint := Color("#6bc66a", 0.22)
            draw_line(Vector2(leaf_x, leaf_y), Vector2(leaf_x + 28.0, leaf_y - 7.0), leaf_tint, 7.0, true)
            draw_line(Vector2(leaf_x + 5.0, leaf_y + 2.0), Vector2(leaf_x + 22.0, leaf_y + 10.0), leaf_tint, 5.0, true)
        draw_rect(ARENA.grow(24.0), Color("#e7a83e"), true)
        draw_rect(ARENA.grow(14.0), Color("#d84d78"), true)
        draw_rect(ARENA, Color("#39a8d5"), true)
        for row_index in range(12):
            var y := ARENA.position.y + float(row_index) * 44.0
            draw_line(Vector2(ARENA.position.x + 8.0, y), Vector2(ARENA.end.x - 8.0, y), Color("#d6f6ff", 0.10), 2.0, true)
        for wave_index in range(18):
            var x := ARENA.position.x + float(wave_index) * 56.0 + 18.0
            var y := ARENA.position.y + float((wave_index * 31) % 490)
            draw_arc(Vector2(x, y), 12.0, 0.2, 2.7, 16, Color("#e5fbff", 0.16), 2.0, true)
        draw_rect(ARENA, Color("#b8f4ff", 0.78), false, 6.0)
        draw_rect(Rect2(ARENA.position.x + 10.0, ARENA.position.y + 12.0, 38.0, ARENA.size.y - 24.0), Color("#f6fbff", 0.78), false, 3.0)
        draw_rect(Rect2(ARENA.end.x - 48.0, ARENA.position.y + 12.0, 38.0, ARENA.size.y - 24.0), Color("#f6fbff", 0.78), false, 3.0)
        draw_line(Vector2(640.0, ARENA.position.y + 8.0), Vector2(640.0, ARENA.end.y - 8.0), Color("#e9fbff", 0.22), 3.0, true)
        for goal_y in [ARENA.position.y + 125.0, ARENA.end.y - 125.0]:
            draw_arc(Vector2(640.0, goal_y), 48.0, 0.0, TAU, 48, Color("#e8fbff", 0.15), 3.0, true)
        return
    draw_rect(ARENA.grow(18.0), Color(trim_colour, 0.16), true)
    draw_rect(ARENA, floor_colour, true)
    for row_index in range(9):
        var y := ARENA.position.y + float(row_index) * 58.0
        draw_line(Vector2(ARENA.position.x + 5.0, y), Vector2(ARENA.end.x - 5.0, y), Color(1, 1, 1, 0.035), 2.0)
    for col_index in range(15):
        var x := ARENA.position.x + float(col_index) * 66.0
        draw_line(Vector2(x, ARENA.position.y + 4.0), Vector2(x, ARENA.end.y - 4.0), Color(1, 1, 1, 0.025), 1.0)
    draw_rect(ARENA, Color(trim_colour, 0.78), false, 5.0)
    draw_rect(ARENA.grow(8.0), Color(1, 1, 1, 0.12), false, 2.0)
    for i in range(4):
        var corners := [ARENA.position + Vector2(18, 18), Vector2(ARENA.end.x - 18, ARENA.position.y + 18), ARENA.end - Vector2(18, 18), Vector2(ARENA.position.x + 18, ARENA.end.y - 18)]
        draw_circle(corners[i], 5.0, Color("#fff2c6"))

func _draw() -> void:
    # Fill the complete display first, then render the original 16:9 play space
    # proportionally in the centre. This avoids stretching characters or physics.
    var viewport_size := get_viewport_rect().size
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("#10182b"))
    draw_set_transform(world_offset + game_feel.shake_offset(), 0.0, Vector2.ONE * world_scale)
    draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color("#10182b"))
    if screen == Screen.MENU:
        _draw_menu_backdrop()
    else:
        _draw_arena_backdrop()
    # Draw the quality-controlled star layer after the opaque backdrop.
    for i in range(graphics_star_count):
        var star_pos := Vector2(float((i * 173) % 1280), float((i * 97) % 720))
        draw_circle(star_pos, 2.0 + float(i % 3), Color(0.35, 0.48, 0.72, 0.18))
    if screen == Screen.MENU:
        return

    if mode == Mode.ROOFTOP:
        for tile in tiles:
            if tile.gone:
                continue
            var rect: Rect2 = tile.rect
            draw_rect(rect, Color("#526b8c"), true)
            draw_rect(rect, Color("#a5bad1"), false, 2.0)
            if tile.cracked:
                draw_line(rect.position + Vector2(20, 12), rect.position + Vector2(45, 35), Color("#202b40"), 3.0)
                draw_line(rect.position + Vector2(45, 35), rect.position + Vector2(65, 20), Color("#202b40"), 3.0)
    elif mode == Mode.METEOR:
        for obj in objects:
            if obj.type == "star":
                draw_circle(obj.pos, 13.0, Color("#ffd45c"))
                draw_circle(obj.pos, 6.0, Color("#fff4bf"))
            else:
                draw_circle(obj.pos, 21.0, Color("#e36b46"))
                draw_circle(obj.pos + Vector2(-5, -6), 7.0, Color("#ffb45b"))
    elif mode == Mode.BUMPER_RING:
        draw_arc(Vector2(640.0, 360.0), bumper_ring_radius, 0.0, TAU, 96, Color("#ffe08a"), 7.0)
        draw_circle(Vector2(640.0, 360.0), 5.0, Color("#ffe08a"))
    elif mode == Mode.GHOST_LANTERN_TAG:
        if lantern_holder >= 0 and lantern_holder < players.size() and players[lantern_holder].alive:
            var lantern_pos: Vector2 = players[lantern_holder].pos + Vector2(0.0, -45.0)
            draw_circle(lantern_pos, 25.0, Color(1.0, 0.79, 0.28, 0.13))
            draw_circle(lantern_pos, 13.0, Color("#ffd45c"))
            draw_circle(lantern_pos, 6.0, Color("#fff4c2"))
            draw_line(lantern_pos + Vector2(-8, 12), lantern_pos + Vector2(8, 12), Color("#a76d32"), 3.0)
    elif mode == Mode.GEM_HOARD:
        for gem in objects:
            var gem_pos: Vector2 = gem.pos + Vector2(0.0, sin(float(gem.phase)) * 4.0)
            if gem.type == "gold_gem":
                draw_colored_polygon(PackedVector2Array([gem_pos + Vector2(0, -17), gem_pos + Vector2(13, 0), gem_pos + Vector2(0, 17), gem_pos + Vector2(-13, 0)]), Color("#ffd34e"))
                draw_arc(gem_pos, 19.0, 0.0, TAU, 24, Color("#fff2a8"), 3.0)
            else:
                draw_colored_polygon(PackedVector2Array([gem_pos + Vector2(0, -14), gem_pos + Vector2(11, -4), gem_pos + Vector2(7, 12), gem_pos + Vector2(-7, 12), gem_pos + Vector2(-11, -4)]), Color("#62e6d2"))
                draw_arc(gem_pos, 15.0, 0.0, TAU, 20, Color("#d2fff5"), 2.0)
    elif mode == Mode.LASER_SWEEPER_HOP:
        var laser_centre := Vector2(640.0, 360.0)
        var laser_direction := Vector2(cos(laser_angle), sin(laser_angle))
        draw_circle(laser_centre, 30.0, Color("#f4b85c"))
        draw_line(laser_centre - laser_direction * 900.0, laser_centre + laser_direction * 900.0, Color(1.0, 0.24, 0.32, 0.25), 30.0)
        draw_line(laser_centre - laser_direction * 900.0, laser_centre + laser_direction * 900.0, Color("#ff6575"), 8.0)
        draw_circle(laser_centre, 12.0, Color("#fff0b0"))
    elif mode == Mode.GHOST_TAG:
        draw_circle(Vector2(640, 360), 96.0, Color(0.45, 0.68, 0.95, 0.07))
        for i in range(12):
            var mote := Vector2(640, 360) + Vector2(cos(float(i) * TAU / 12.0), sin(float(i) * TAU / 12.0)) * (120.0 + float((i * 37) % 90))
            draw_circle(mote, 3.0, Color(0.65, 0.83, 1.0, 0.35))
    elif mode == Mode.COLOR_PAD_FREEZE:
        for pad_index in range(COLOR_PAD_POSITIONS.size()):
            var pad_position: Vector2 = COLOR_PAD_POSITIONS[pad_index]
            var pad_color: Color = COLOR_PAD_COLORS[pad_index]
            var active := pad_index == color_pad_target
            draw_circle(pad_position, 58.0, Color(pad_color, 0.24 if active else 0.10))
            draw_circle(pad_position, 43.0, pad_color if active else Color(pad_color, 0.58))
            draw_arc(pad_position, 54.0, 0.0, TAU, 40, Color.WHITE if active else Color(1, 1, 1, 0.45), 5.0 if active else 2.0)
            draw_string(ThemeDB.fallback_font, pad_position + Vector2(-34, 7), COLOR_PAD_NAMES[pad_index], HORIZONTAL_ALIGNMENT_LEFT, 72, 18, Color.WHITE)
    elif mode == Mode.RICOCHET_DODGE:
        for disc in objects:
            draw_circle(disc.pos, 18.0, Color("#e96b7b"))
            draw_circle(disc.pos, 10.0, Color("#ffe0a3"))
            draw_arc(disc.pos, 18.0, 0.0, TAU, 24, Color.WHITE, 2.0)
    elif mode == Mode.RELAY_CRATE:
        for i in range(players.size()):
            var goal: Vector2 = relay_goal_positions[i]
            draw_rect(Rect2(goal - Vector2(34, 27), Vector2(68, 54)), Color(_player_color(i), 0.28), true)
            draw_rect(Rect2(goal - Vector2(34, 27), Vector2(68, 54)), _player_color(i), false, 4.0)
            draw_string(ThemeDB.fallback_font, goal + Vector2(-24, 5), "P%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        for crate in objects:
            draw_rect(Rect2(crate.pos - Vector2(13, 13), Vector2(26, 26)), Color("#b9824a"), true)
            draw_rect(Rect2(crate.pos - Vector2(13, 13), Vector2(26, 26)), Color("#f2d0a0"), false, 3.0)
            draw_line(crate.pos + Vector2(-9, -9), crate.pos + Vector2(9, 9), Color("#6d482d"), 2.0)
            draw_line(crate.pos + Vector2(9, -9), crate.pos + Vector2(-9, 9), Color("#6d482d"), 2.0)
    elif mode == Mode.CROWN:
        if crown_holder < players.size() and players[crown_holder].alive:
            var crown_pos: Vector2 = players[crown_holder].pos + Vector2(0, -48)
            draw_colored_polygon(PackedVector2Array([
                crown_pos + Vector2(-16, 8), crown_pos + Vector2(-12, -12),
                crown_pos + Vector2(0, -2), crown_pos + Vector2(12, -14),
                crown_pos + Vector2(17, 8)
            ]), Color("#ffd54f"))
            draw_rect(Rect2(crown_pos + Vector2(-17, 8), Vector2(34, 8)), Color("#e6a82d"), true)

    elif mode == Mode.SHOCKWAVE_STAND_OFF:
        for i in range(2):
            if shockwave_time[i] > 0.0:
                draw_arc(shockwave_origin[i], shockwave_radius[i], 0.0, TAU, 64, Color("#ffe08a"), 7.0)
                draw_circle(shockwave_origin[i], 10.0, Color("#fff0b0"))
        draw_arc(Vector2(640.0, 360.0), 235.0, 0.0, TAU, 80, Color(1, 1, 1, 0.16), 3.0)
    elif mode == Mode.WALL_BOUNCE_VOLLEY:
        draw_line(Vector2(640.0, ARENA.position.y), Vector2(640.0, ARENA.end.y), Color(1, 1, 1, 0.18), 3.0)
        draw_rect(Rect2(players[0].pos + Vector2(-12, -76 - (42 if duel_volley_guard[0] > 0.0 else 0)), Vector2(24, 152 + (84 if duel_volley_guard[0] > 0.0 else 0))), Color(_player_color(0), 0.45), true)
        draw_rect(Rect2(players[1].pos + Vector2(-12, -76 - (42 if duel_volley_guard[1] > 0.0 else 0)), Vector2(24, 152 + (84 if duel_volley_guard[1] > 0.0 else 0))), Color(_player_color(1), 0.45), true)
        draw_circle(duel_orb_pos, 18.0, Color("#ffd45c"))
        draw_circle(duel_orb_pos, 8.0, Color("#fff4bf"))
    elif mode == Mode.MIRROR_TUG:
        draw_line(Vector2(ARENA.position.x + 18, ARENA.position.y), Vector2(ARENA.position.x + 18, ARENA.end.y), Color("#f05b67"), 5.0)
        draw_line(Vector2(ARENA.end.x - 18, ARENA.position.y), Vector2(ARENA.end.x - 18, ARENA.end.y), Color("#4aa3ff"), 5.0)
        draw_circle(duel_orb_pos, 23.0, Color("#ffd45c"))
        draw_circle(duel_orb_pos, 12.0, Color("#fff4bf"))
    elif mode == Mode.TWIN_SWITCH:
        for i in range(2):
            var target_index: int = duel_switch_progress[i] % DUEL_SWITCH_ROUTES[i].size()
            var target_pos: Vector2 = DUEL_SWITCH_ROUTES[i][target_index]
            draw_circle(target_pos, 28.0, _player_color(i))
            draw_arc(target_pos, 36.0, 0.0, TAU, 32, Color.WHITE, 3.0)

    for i in range(players.size()):
        var p: Dictionary = players[i]
        if not p.alive:
            continue
        var hop_offset := player_controller.hop_height(p)
        var pos: Vector2 = p.pos - Vector2(0.0, hop_offset)
        var body_colour := Color("#9cecff") if mode == Mode.GHOST_TAG and bool(p.is_ghost) else _player_color(i)
        var run_phase := elapsed * 8.0 + float(i) * 1.25
        var stride := sin(run_phase) * 5.0
        var shoulder := pos + Vector2(0.0, 13.0)
        var hip := pos + Vector2(0.0, 29.0)
        var left_elbow := shoulder + Vector2(-12.0 - stride * 0.35, 7.0)
        var left_hand := left_elbow + Vector2(-5.0 - stride * 0.45, 9.0)
        var right_elbow := shoulder + Vector2(12.0 + stride * 0.35, 7.0)
        var right_hand := right_elbow + Vector2(5.0 + stride * 0.45, 9.0)
        var left_knee := hip + Vector2(-7.0 + stride * 0.45, 12.0)
        var left_foot := left_knee + Vector2(-5.0 + stride, 10.0)
        var right_knee := hip + Vector2(7.0 - stride * 0.45, 12.0)
        var right_foot := right_knee + Vector2(5.0 - stride, 10.0)
        var shadow_scale := clampf(1.0 - hop_offset / 70.0, 0.45, 1.0)
        draw_circle(p.pos + Vector2(0, 43), 22.0 * shadow_scale, Color(0, 0, 0, 0.28 * shadow_scale))
        draw_line(shoulder, hip, body_colour.lightened(0.12), 8.0, true)
        draw_line(shoulder, left_elbow, body_colour, 6.0, true)
        draw_line(left_elbow, left_hand, body_colour, 5.0, true)
        draw_line(shoulder, right_elbow, body_colour, 6.0, true)
        draw_line(right_elbow, right_hand, body_colour, 5.0, true)
        draw_line(hip, left_knee, body_colour, 7.0, true)
        draw_line(left_knee, left_foot, body_colour.darkened(0.05), 6.0, true)
        draw_line(hip, right_knee, body_colour, 7.0, true)
        draw_line(right_knee, right_foot, body_colour.darkened(0.05), 6.0, true)
        draw_circle(pos, PLAYER_RADIUS, body_colour)
        if mode == Mode.LASER_SWEEPER_HOP and float(p.hop_time) > 0.0:
            draw_arc(pos, PLAYER_RADIUS + 13.0, 0.0, TAU, 32, Color("#fff0a6"), 5.0)
            draw_circle(pos + Vector2(0, -25), 5.0 + 3.0 * sin(float(p.hop_time) * 10.0), Color("#fff0a6"))
        if mode == Mode.GHOST_TAG and bool(p.is_ghost):
            draw_circle(pos + Vector2(0, -5), PLAYER_RADIUS + 7.0, Color(0.55, 0.9, 1.0, 0.25))
            draw_arc(pos + Vector2(0, -5), PLAYER_RADIUS + 9.0, 0.0, TAU, 24, Color("#b8f3ff"), 3.0)
            draw_circle(pos + Vector2(-6, -5), 3.0, Color("#253552"))
            draw_circle(pos + Vector2(6, -5), 3.0, Color("#253552"))
        var hat_name: String = str(p.get("hat", "None"))
        match hat_name:
            "Beanie":
                draw_colored_polygon(PackedVector2Array([pos + Vector2(-15, -16), pos + Vector2(-12, -29), pos + Vector2(12, -29), pos + Vector2(15, -16)]), Color("#e9eef7"))
                draw_rect(Rect2(pos + Vector2(-15, -18), Vector2(30, 5)), Color("#c6d2e2"), true)
            "Crown":
                draw_colored_polygon(PackedVector2Array([pos + Vector2(-15, -22), pos + Vector2(-12, -36), pos + Vector2(-4, -28), pos + Vector2(0, -39), pos + Vector2(5, -28), pos + Vector2(13, -36), pos + Vector2(16, -22)]), Color("#ffd24d"))
                draw_rect(Rect2(pos + Vector2(-15, -23), Vector2(31, 5)), Color("#e6a82d"), true)
            "Headphones":
                draw_arc(pos + Vector2(0, -5), 21.0, PI, TAU, 20, Color("#dce7f8"), 5.0)
                draw_rect(Rect2(pos + Vector2(-22, -11), Vector2(6, 15)), Color("#7f91ad"), true)
                draw_rect(Rect2(pos + Vector2(16, -11), Vector2(6, 15)), Color("#7f91ad"), true)
            "Headband":
                draw_line(pos + Vector2(-17, -17), pos + Vector2(17, -17), Color("#ffe08a"), 5.0)

        draw_circle(pos + Vector2(-7, -6), 5.0, Color.WHITE)
        draw_circle(pos + Vector2(7, -6), 5.0, Color.WHITE)
        draw_circle(pos + Vector2(-7, -6), 2.0, Color("#182338"))
        draw_circle(pos + Vector2(7, -6), 2.0, Color("#182338"))
        var character_id: String = p.character.id
        if character_id == "pip":
            draw_rect(Rect2(pos + Vector2(-9, -25), Vector2(18, 5)), Color("#8b5527"), true)
            draw_circle(pos + Vector2(0, -23), 5.0, Color("#f5d36c"))
        elif character_id == "bramble":
            draw_colored_polygon(PackedVector2Array([
                pos + Vector2(-15, -17), pos + Vector2(-8, -31),
                pos + Vector2(5, -33), pos + Vector2(16, -18)
            ]), Color("#8dbe77"))
            draw_circle(pos + Vector2(7, -31), 4.0, Color("#f1d9a0"))
        elif character_id == "zuzu":
            draw_colored_polygon(PackedVector2Array([
                pos + Vector2(-16, -20), pos + Vector2(0, -43),
                pos + Vector2(16, -20)
            ]), Color("#7c69d9"))
            draw_rect(Rect2(pos + Vector2(-17, -21), Vector2(34, 5)), Color("#a28cf0"), true)
            draw_circle(pos + Vector2(-20, 3), 3.0, Color("#a5f5ff"))
            draw_circle(pos + Vector2(20, -4), 3.0, Color("#a5f5ff"))
        elif character_id == "mochi":
            draw_line(pos + Vector2(17, 5), pos + Vector2(32, -13), Color("#9a6338"), 4.0)
            draw_circle(pos + Vector2(34, -15), 6.0, Color("#e8bd83"))
            draw_circle(pos + Vector2(0, 17), 3.0, Color("#fff0dc"))
        draw_arc(pos, PLAYER_RADIUS + 4.0, 0.0, TAU, 32, Color.WHITE, 2.0)
        draw_string(ThemeDB.fallback_font, pos + Vector2(-10, 39), "P%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
        if mode == Mode.CROWN and i == crown_holder:
            draw_string(ThemeDB.fallback_font, pos + Vector2(-10, -35), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#ffe08a"))
        if mode == Mode.RELAY_CRATE and bool(p.carrying):
            draw_rect(Rect2(pos + Vector2(-11, -48), Vector2(22, 20)), Color("#b9824a"), true)
            draw_rect(Rect2(pos + Vector2(-11, -48), Vector2(22, 20)), Color("#f2d0a0"), false, 2.0)
        if mode == Mode.RICOCHET_DODGE:
            for hit_index in range(3):
                draw_circle(pos + Vector2(-12.0 + hit_index * 12.0, -38.0), 4.0, Color("#ff687b") if hit_index < int(p.hits) else Color(0.7, 0.8, 0.95, 0.35))

    for particle in game_feel.particles:
        var life_ratio := clampf(float(particle.life) / maxf(0.001, float(particle.max_life)), 0.0, 1.0)
        draw_circle(particle.pos, float(particle.size) * (0.4 + 0.6 * life_ratio), Color(particle.color, life_ratio))
    for ring_state in game_feel.rings:
        var ring_alpha := clampf(float(ring_state.life) / maxf(0.001, float(ring_state.max_life)), 0.0, 1.0)
        draw_arc(ring_state.pos, float(ring_state.radius), 0.0, TAU, 32, Color(ring_state.color, ring_alpha * 0.85), 3.0, true)
    for popup_state in game_feel.popups:
        var popup_alpha := clampf(float(popup_state.life) / maxf(0.001, float(popup_state.max_life)), 0.0, 1.0)
        draw_string(ThemeDB.fallback_font, popup_state.pos, popup_state.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(popup_state.color, popup_alpha))
    if banner_time > 0.0:
        draw_rect(Rect2(390, 82, 500, 58), Color(0.04, 0.06, 0.12, 0.86), true)
        var text_width := ThemeDB.fallback_font.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
        draw_string(ThemeDB.fallback_font, Vector2(640.0 - text_width * 0.5, 120), banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#ffe08a"))

    if screen == Screen.PLAYING and DisplayServer.is_touchscreen_available():
        for i in range(selected_players):
            var stick_pos := _touch_stick_position(i)
            var ability_pos := _touch_ability_position(i)
            draw_circle(stick_pos, 64.0, Color(0.12, 0.18, 0.28, 0.72))
            draw_arc(stick_pos, 64.0, 0.0, TAU, 40, _player_color(i), 3.0)
            draw_circle(stick_pos + input_router.touch_vectors[i] * 48.0, 23.0, Color(_player_color(i), 0.85))
            draw_circle(ability_pos, 38.0, Color(0.25, 0.3, 0.42, 0.88))
            draw_arc(ability_pos, 38.0, 0.0, TAU, 32, Color("#ffe08a"), 3.0)
            draw_string(ThemeDB.fallback_font, ability_pos + Vector2(-9, 6), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
