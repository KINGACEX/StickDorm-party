extends Control
## Original local hot-seat colour-shedding card game for 2–4 players.

const COLORS := ["CORAL", "AZURE", "LIME", "AMBER"]
const COLOR_VALUES := [Color("#f05b67"), Color("#4aa3ff"), Color("#69c779"), Color("#f3c94d")]
const COLOR_DARK := [Color("#842d43"), Color("#205b91"), Color("#286c42"), Color("#806021")]
const HAND_SIZE := 7

var player_count := 4
var player_names: Array[String] = ["Pip", "Bramble", "Zuzu", "Mochi"]
var player_colors: Array[Color] = [Color("#4aa3ff"), Color("#f05b67"), Color("#69c779"), Color("#f3c94d")]
var hands: Array = []
var draw_pile: Array[Dictionary] = []
var discard_pile: Array[Dictionary] = []
var current_player := 0
var direction := 1
var current_color := 0
var pending_draw := 0
var awaiting_ready := true
var choosing_color := false
var selected_card_index := -1
var round_over := false
var status_message := ""
var rng := RandomNumberGenerator.new()

var root_box: VBoxContainer
var title_label: Label
var status_label: Label
var turn_label: Label
var discard_label: Button
var opponents_label: Label
var hand_grid: GridContainer
var action_row: HBoxContainer
var color_row: HBoxContainer
var ready_button: Button
var draw_button: Button
var back_button: Button

static func build_deck_data() -> Array[Dictionary]:
    var deck: Array[Dictionary] = []
    for colour in range(4):
        deck.append({"color": colour, "kind": "number", "value": 0})
        for value in range(1, 10):
            for copy in range(2):
                deck.append({"color": colour, "kind": "number", "value": value})
        for kind in ["skip", "reverse", "draw2", "swap"]:
            for copy in range(2):
                deck.append({"color": colour, "kind": kind, "value": -1})
    for copy in range(4):
        deck.append({"color": -1, "kind": "wild", "value": -1})
        deck.append({"color": -1, "kind": "wild4", "value": -1})
    return deck

static func can_play_card(card: Dictionary, top: Dictionary, active_color: int) -> bool:
    var kind := str(card.get("kind", ""))
    if kind == "wild" or kind == "wild4":
        return true
    return int(card.get("color", -2)) == active_color or (str(card.get("kind", "")) == str(top.get("kind", "")) and kind != "number") or (kind == "number" and str(top.get("kind", "")) == "number" and int(card.get("value", -99)) == int(top.get("value", -98)))

func _ready() -> void:
    rng.randomize()
    player_count = clampi(player_count, 2, 4)
    _start_round()
    _build_ui()
    _refresh_ui()

func _start_round() -> void:
    draw_pile = build_deck_data()
    draw_pile.shuffle()
    discard_pile.clear()
    hands.clear()
    for player in range(player_count):
        var hand: Array[Dictionary] = []
        for card_index in range(HAND_SIZE):
            hand.append(_draw_from_pile())
        hands.append(hand)
    var first := _draw_from_pile()
    while str(first.kind) != "number":
        draw_pile.append(first)
        draw_pile.shuffle()
        first = _draw_from_pile()
    discard_pile.append(first)
    current_color = int(first.color)
    current_player = 0
    direction = 1
    pending_draw = 0
    awaiting_ready = true
    choosing_color = false
    round_over = false
    status_message = "A new table is ready. Pass the device to Player 1."

func _draw_from_pile() -> Dictionary:
    if draw_pile.is_empty():
        if discard_pile.size() <= 1:
            return {"color": rng.randi_range(0, 3), "kind": "number", "value": rng.randi_range(0, 9)}
        var top: Dictionary = discard_pile.pop_back()
        for card in discard_pile:
            draw_pile.append(card)
        discard_pile.clear()
        discard_pile.append(top)
        draw_pile.shuffle()
    return draw_pile.pop_back()

func _build_ui() -> void:
    var background := ColorRect.new()
    background.color = Color("#17102f")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 18)
    margin.add_theme_constant_override("margin_right", 18)
    margin.add_theme_constant_override("margin_top", 14)
    margin.add_theme_constant_override("margin_bottom", 14)
    add_child(margin)
    root_box = VBoxContainer.new()
    root_box.add_theme_constant_override("separation", 10)
    margin.add_child(root_box)

    var header := HBoxContainer.new()
    header.alignment = BoxContainer.ALIGNMENT_CENTER
    root_box.add_child(header)
    title_label = Label.new()
    title_label.text = "COLOR CIRCUIT"
    title_label.add_theme_font_size_override("font_size", 30)
    title_label.add_theme_color_override("font_color", Color("#ffe08a"))
    title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title_label)
    back_button = Button.new()
    back_button.text = "LOBBY"
    back_button.custom_minimum_size = Vector2(100, 42)
    back_button.pressed.connect(_return_to_lobby)
    header.add_child(back_button)

    turn_label = Label.new()
    turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    turn_label.add_theme_font_size_override("font_size", 23)
    turn_label.add_theme_color_override("font_color", Color("#a9f7ff"))
    root_box.add_child(turn_label)

    opponents_label = Label.new()
    opponents_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    opponents_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    opponents_label.add_theme_color_override("font_color", Color("#d7caff"))
    root_box.add_child(opponents_label)

    var centre := HBoxContainer.new()
    centre.alignment = BoxContainer.ALIGNMENT_CENTER
    centre.add_theme_constant_override("separation", 18)
    root_box.add_child(centre)
    var draw_stack := VBoxContainer.new()
    draw_stack.alignment = BoxContainer.ALIGNMENT_CENTER
    centre.add_child(draw_stack)
    var draw_caption := Label.new()
    draw_caption.text = "DRAW PILE"
    draw_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    draw_stack.add_child(draw_caption)
    draw_button = Button.new()
    draw_button.custom_minimum_size = Vector2(116, 148)
    draw_button.text = "＋\nDRAW"
    draw_button.add_theme_font_size_override("font_size", 22)
    draw_button.pressed.connect(_draw_action)
    draw_stack.add_child(draw_button)

    var discard_stack := VBoxContainer.new()
    discard_stack.alignment = BoxContainer.ALIGNMENT_CENTER
    centre.add_child(discard_stack)
    var discard_caption := Label.new()
    discard_caption.text = "CIRCUIT TOP"
    discard_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    discard_stack.add_child(discard_caption)
    discard_label = Button.new()
    discard_label.custom_minimum_size = Vector2(142, 148)
    discard_label.focus_mode = Control.FOCUS_NONE
    discard_label.disabled = true
    discard_label.add_theme_font_size_override("font_size", 26)
    discard_label.add_theme_color_override("font_disabled_color", Color.WHITE)
    discard_label.add_theme_color_override("font_shadow_color", Color("#1b1630"))
    discard_label.add_theme_constant_override("shadow_offset_x", 2)
    discard_label.add_theme_constant_override("shadow_offset_y", 2)
    discard_stack.add_child(discard_label)

    status_label = Label.new()
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_color_override("font_color", Color("#ffe08a"))
    root_box.add_child(status_label)

    var hand_title := Label.new()
    hand_title.text = "YOUR HAND  ·  PLAY A MATCHING COLOUR, NUMBER OR ACTION"
    hand_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hand_title.add_theme_color_override("font_color", Color("#a9f7ff"))
    root_box.add_child(hand_title)

    var hand_scroll := ScrollContainer.new()
    hand_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    hand_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    root_box.add_child(hand_scroll)
    hand_grid = GridContainer.new()
    hand_grid.columns = 4
    hand_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    hand_grid.add_theme_constant_override("h_separation", 8)
    hand_grid.add_theme_constant_override("v_separation", 8)
    hand_scroll.add_child(hand_grid)

    color_row = HBoxContainer.new()
    color_row.alignment = BoxContainer.ALIGNMENT_CENTER
    color_row.add_theme_constant_override("separation", 8)
    root_box.add_child(color_row)
    for colour in range(4):
        var colour_button := Button.new()
        colour_button.text = COLORS[colour]
        colour_button.custom_minimum_size = Vector2(110, 44)
        colour_button.add_theme_color_override("font_color", Color.WHITE)
        colour_button.add_theme_stylebox_override("normal", _card_style(colour, true))
        colour_button.pressed.connect(_choose_color.bind(colour))
        color_row.add_child(colour_button)
    action_row = HBoxContainer.new()
    action_row.alignment = BoxContainer.ALIGNMENT_CENTER
    root_box.add_child(action_row)
    ready_button = Button.new()
    ready_button.text = "I'M READY"
    ready_button.custom_minimum_size = Vector2(220, 52)
    ready_button.pressed.connect(_reveal_turn)
    action_row.add_child(ready_button)
    var rules := Label.new()
    rules.text = "Match colour or number; otherwise draw 1 and pass. Skip · Reverse · Draw 2 · Wild · Wild 4 · Swap a random card"
    rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    rules.add_theme_font_size_override("font_size", 12)
    rules.add_theme_color_override("font_color", Color("#a99acb"))
    root_box.add_child(rules)

func _card_style(colour: int, is_wild: bool = false) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#34304b") if is_wild else COLOR_VALUES[colour]
    style.border_color = Color("#fff0b0")
    style.set_border_width_all(2)
    style.set_corner_radius_all(12)
    style.content_margin_left = 8
    style.content_margin_right = 8
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    return style

func _card_name(card: Dictionary) -> String:
    match str(card.kind):
        "number": return str(card.value)
        "skip": return "SKIP"
        "reverse": return "REV"
        "draw2": return "+2"
        "swap": return "SWAP"
        "wild": return "WILD"
        "wild4": return "WILD\n+4"
    return "?"

func _refresh_ui() -> void:
    if root_box == null:
        return
    var top: Dictionary = discard_pile.back()
    turn_label.text = "%s'S TURN" % player_names[current_player].to_upper()
    turn_label.add_theme_color_override("font_color", player_colors[current_player])
    opponents_label.text = "   ".join(_opponent_summaries())
    discard_label.text = _card_name(top) + "\n" + COLORS[current_color]
    discard_label.add_theme_stylebox_override("disabled", _card_style(current_color))
    status_label.text = status_message
    draw_button.disabled = awaiting_ready or choosing_color or round_over
    draw_button.text = "＋\nDRAW %d" % pending_draw if pending_draw > 0 else "＋\nDRAW"
    ready_button.visible = awaiting_ready and not round_over
    color_row.visible = choosing_color
    hand_grid.visible = not awaiting_ready and not round_over and not choosing_color
    for child in hand_grid.get_children():
        child.queue_free()
    if hand_grid.visible:
        var hand: Array = hands[current_player]
        hand_grid.columns = 3 if size.x < 760.0 else 5 if size.x < 1100.0 else 7
        for card_index in range(hand.size()):
            var card: Dictionary = hand[card_index]
            var button := Button.new()
            button.text = _card_name(card) + ("" if int(card.color) < 0 else "\n" + COLORS[int(card.color)])
            button.custom_minimum_size = Vector2(92, 78)
            button.add_theme_font_size_override("font_size", 17)
            var wild := int(card.color) < 0
            var card_colour := int(card.color) if not wild else 0
            button.add_theme_stylebox_override("normal", _card_style(card_colour, wild))
            button.add_theme_stylebox_override("hover", _card_style(card_colour, wild))
            button.add_theme_stylebox_override("disabled", _card_style(card_colour, wild))
            button.add_theme_color_override("font_disabled_color", Color(1.0, 1.0, 1.0, 0.42))
            button.disabled = not can_play_card(card, top, current_color)
            button.pressed.connect(_play_card.bind(card_index))
            hand_grid.add_child(button)
    ready_button.text = "PLAYER %d  ·  REVEAL HAND" % (current_player + 1)
    ready_button.disabled = round_over
    queue_redraw()

func _opponent_summaries() -> Array[String]:
    var lines: Array[String] = []
    for i in range(player_count):
        if i == current_player:
            continue
        lines.append("P%d %s: %d cards" % [i + 1, player_names[i], hands[i].size()])
    return lines

func _reveal_turn() -> void:
    if round_over:
        return
    awaiting_ready = false
    status_message = "Match the active colour or number. Draw if you cannot play."
    _refresh_ui()

func _draw_action() -> void:
    if awaiting_ready or choosing_color or round_over:
        return
    var amount := pending_draw if pending_draw > 0 else 1
    for i in range(amount):
        hands[current_player].append(_draw_from_pile())
    if pending_draw > 0:
        status_message = "%s draws %d and loses the turn." % [player_names[current_player], amount]
        pending_draw = 0
        _advance_turn()
    else:
        status_message = "%s drew a card and passed." % player_names[current_player]
        _advance_turn()
    _refresh_ui()

func _play_card(card_index: int) -> void:
    if awaiting_ready or round_over or card_index < 0 or card_index >= hands[current_player].size():
        return
    var card: Dictionary = hands[current_player][card_index]
    if not can_play_card(card, discard_pile.back(), current_color):
        return
    selected_card_index = card_index
    if str(card.kind) == "wild" or str(card.kind) == "wild4":
        choosing_color = true
        status_message = "Choose the circuit colour."
        _refresh_ui()
        return
    _commit_card(card, int(card.color))

func _choose_color(colour: int) -> void:
    if not choosing_color or selected_card_index < 0:
        return
    var card: Dictionary = hands[current_player][selected_card_index]
    choosing_color = false
    _commit_card(card, colour)

func _commit_card(card: Dictionary, chosen_colour: int) -> void:
    hands[current_player].remove_at(selected_card_index)
    discard_pile.append(card)
    current_color = chosen_colour
    selected_card_index = -1
    var player_name := player_names[current_player]
    if hands[current_player].is_empty():
        round_over = true
        status_message = "%s completes the circuit and wins!" % player_name
        turn_label.text = "COLOR CIRCUIT CHAMPION"
        _refresh_ui()
        ready_button.visible = false
        return
    if hands[current_player].size() == 1:
        status_message = "%s is on the final card!" % player_name
    else:
        status_message = "%s played %s." % [player_name, _card_name(card).replace("\n", " ")]
    match str(card.kind):
        "skip":
            status_message += " Next player skipped."
            _advance_turn(2)
        "reverse":
            direction *= -1
            if player_count == 2:
                status_message += " Reverse gives another turn in this duel."
                awaiting_ready = true
                _refresh_ui()
            else:
                status_message += " Direction reversed."
                _advance_turn()
        "draw2":
            _advance_turn()
            pending_draw = 2
        "wild4":
            _advance_turn()
            pending_draw = 4
        "swap":
            var next_player := _next_player_index()
            if not hands[next_player].is_empty() and not hands[current_player].is_empty():
                var give_index := rng.randi_range(0, hands[current_player].size() - 1)
                var take_index := rng.randi_range(0, hands[next_player].size() - 1)
                var exchanged: Dictionary = hands[current_player][give_index]
                hands[current_player][give_index] = hands[next_player][take_index]
                hands[next_player][take_index] = exchanged
                status_message += " A random card was exchanged with %s." % player_names[next_player]
            _advance_turn()
        _:
            _advance_turn()
    _refresh_ui()

func _next_player_index() -> int:
    return posmod(current_player + direction, player_count)

func _advance_turn(steps: int = 1) -> void:
    current_player = posmod(current_player + direction * steps, player_count)
    awaiting_ready = true
    choosing_color = false
    selected_card_index = -1
    status_message += " Pass the device to %s." % player_names[current_player]

func _return_to_lobby() -> void:
    get_tree().change_scene_to_file("res://scenes/main.tscn")
