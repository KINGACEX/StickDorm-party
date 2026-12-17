extends Control
## Lightweight, original vector stickman loops for the loading and home screens.
## Drawn at runtime so the visuals stay crisp and add no texture memory overhead.

@export_enum("run", "celebrate") var animation_style: String = "run"
@export var accent_color: Color = Color("#5de4ff")
@export_range(0, 3, 1) var character_variant: int = 0

var _clock := 0.0
const INK := Color("#f5f7ff")

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    visibility_changed.connect(_sync_processing)
    _sync_processing()

func _sync_processing() -> void:
    set_process(is_visible_in_tree())

func _process(delta: float) -> void:
    _clock += delta
    queue_redraw()

func _draw() -> void:
    var scale_factor := minf(size.x / 280.0, size.y / 150.0)
    if scale_factor <= 0.0:
        return
    var center := size * 0.5
    var ground := center + Vector2(0.0, 49.0 * scale_factor)
    draw_arc(ground, 70.0 * scale_factor, 0.0, TAU, 56, Color(accent_color, 0.20), 2.0 * scale_factor, true)
    draw_line(ground + Vector2(-88.0, 0.0) * scale_factor, ground + Vector2(88.0, 0.0) * scale_factor, Color(accent_color, 0.24), 2.0 * scale_factor, true)
    if animation_style == "celebrate":
        _draw_celebrator(center, scale_factor)
    elif animation_style == "party":
        _draw_party(center, scale_factor)
    else:
        _draw_runner(center, scale_factor)

func _draw_runner(center: Vector2, s: float) -> void:
    var phase := _clock * 10.5
    var stride := sin(phase) * 22.0 * s
    var lift := absf(cos(phase)) * 5.0 * s
    var bob := sin(phase * 2.0) * 2.8 * s
    var hip: Vector2 = center + Vector2(0.0, 25.0 * s + bob - lift)
    var shoulder: Vector2 = center + Vector2(0.0, -7.0 * s + bob - lift)
    var head: Vector2 = center + Vector2(0.0, -34.0 * s + bob - lift)

    for i in range(3):
        var alpha := 0.18 - float(i) * 0.045
        var y := -4.0 + float(i) * 13.0
        draw_line(center + Vector2(-75.0, y) * s, center + Vector2(-48.0, y) * s, Color(accent_color, alpha), 2.5 * s, true)

    _segment(hip, shoulder, 7.0 * s, INK)
    var left_elbow: Vector2 = shoulder + Vector2(-18.0 - stride * 0.24, 10.0 * s)
    var left_hand: Vector2 = left_elbow + Vector2(-10.0 - stride * 0.42, 15.0 * s)
    var right_elbow: Vector2 = shoulder + Vector2(18.0 + stride * 0.24, 8.0 * s)
    var right_hand: Vector2 = right_elbow + Vector2(10.0 + stride * 0.42, -14.0 * s)
    _segment(shoulder, left_elbow, 6.0 * s, INK)
    _segment(left_elbow, left_hand, 5.5 * s, INK)
    _segment(shoulder, right_elbow, 6.0 * s, INK)
    _segment(right_elbow, right_hand, 5.5 * s, INK)

    var left_knee: Vector2 = hip + Vector2(-12.0 * s + stride * 0.30, 22.0 * s)
    var left_foot: Vector2 = left_knee + Vector2(-8.0 * s + stride * 0.62, 18.0 * s + lift * 0.35)
    var right_knee: Vector2 = hip + Vector2(12.0 * s - stride * 0.30, 22.0 * s)
    var right_foot: Vector2 = right_knee + Vector2(8.0 * s - stride * 0.62, 18.0 * s + (5.0 * s - lift * 0.35))
    _segment(hip, left_knee, 7.0 * s, INK)
    _segment(left_knee, left_foot, 6.0 * s, INK)
    _segment(hip, right_knee, 7.0 * s, INK)
    _segment(right_knee, right_foot, 6.0 * s, INK)
    _shoe(left_foot, Vector2(-1.0, 0.0), s)
    _shoe(right_foot, Vector2(1.0, 0.0), s)
    _head(head, s)

func _draw_celebrator(center: Vector2, s: float) -> void:
    var bounce := sin(_clock * 3.8) * 4.0 * s
    var wave := sin(_clock * 5.0) * 7.0 * s
    var hip: Vector2 = center + Vector2(0.0, 25.0 * s + bounce)
    var shoulder: Vector2 = center + Vector2(0.0, -7.0 * s + bounce)
    var head: Vector2 = center + Vector2(0.0, -34.0 * s + bounce)

    _segment(hip, shoulder, 7.0 * s, INK)
    var left_elbow: Vector2 = shoulder + Vector2(-20.0 * s, -24.0 * s)
    var left_hand: Vector2 = left_elbow + Vector2(-9.0 * s, -15.0 * s - wave)
    var right_elbow: Vector2 = shoulder + Vector2(20.0 * s, -24.0 * s)
    var right_hand: Vector2 = right_elbow + Vector2(9.0 * s, -15.0 * s + wave)
    _segment(shoulder, left_elbow, 6.0 * s, INK)
    _segment(left_elbow, left_hand, 5.5 * s, INK)
    _segment(shoulder, right_elbow, 6.0 * s, INK)
    _segment(right_elbow, right_hand, 5.5 * s, INK)

    var left_knee: Vector2 = hip + Vector2(-15.0 * s, 23.0 * s)
    var left_foot: Vector2 = left_knee + Vector2(-8.0 * s, 18.0 * s)
    var right_knee: Vector2 = hip + Vector2(15.0 * s, 23.0 * s)
    var right_foot: Vector2 = right_knee + Vector2(11.0 * s, 16.0 * s + sin(_clock * 3.8) * 3.0 * s)
    _segment(hip, left_knee, 7.0 * s, INK)
    _segment(left_knee, left_foot, 6.0 * s, INK)
    _segment(hip, right_knee, 7.0 * s, INK)
    _segment(right_knee, right_foot, 6.0 * s, INK)
    _shoe(left_foot, Vector2(-1.0, 0.0), s)
    _shoe(right_foot, Vector2(1.0, 0.0), s)
    _head(head, s)

    for i in range(6):
        var angle := _clock * 0.45 + TAU * float(i) / 6.0
        var point: Vector2 = center + Vector2(cos(angle) * 65.0, sin(angle) * 39.0 - 5.0) * s
        var pulse := 0.65 + 0.35 * sin(_clock * 4.0 + float(i))
        draw_circle(point, (2.2 + pulse * 1.6) * s, Color(accent_color, 0.45 + pulse * 0.4))

func _segment(a: Vector2, b: Vector2, width: float, color: Color) -> void:
    draw_line(a, b, color, width, true)
    draw_circle(a, width * 0.48, color)
    draw_circle(b, width * 0.48, color)

func _head(point: Vector2, s: float) -> void:
    draw_circle(point, 18.0 * s, INK)
    draw_arc(point, 18.0 * s, 0.0, TAU, 40, accent_color, 2.0 * s, true)
    draw_circle(point + Vector2(-5.5, -1.0) * s, 1.8 * s, Color("#18233d"))
    draw_circle(point + Vector2(5.5, -1.0) * s, 1.8 * s, Color("#18233d"))
    draw_arc(point + Vector2(0.0, 2.0) * s, 5.0 * s, 0.25, PI - 0.25, 16, Color("#18233d"), 1.5 * s, true)
    match character_variant:
        0:
            draw_line(point + Vector2(0, -16) * s, point + Vector2(2, -25) * s, accent_color, 3.0 * s, true)
            draw_circle(point + Vector2(2, -26) * s, 3.0 * s, accent_color)
        1:
            draw_colored_polygon(PackedVector2Array([point + Vector2(-13, -12) * s, point + Vector2(-19, -24) * s, point + Vector2(-5, -17) * s]), accent_color)
            draw_colored_polygon(PackedVector2Array([point + Vector2(3, -15) * s, point + Vector2(12, -27) * s, point + Vector2(13, -11) * s]), accent_color)
        2:
            draw_arc(point, 22.0 * s, PI + 0.15, TAU - 0.15, 24, accent_color, 2.5 * s, true)
            draw_line(point + Vector2(-21, -8) * s, point + Vector2(-27, -15) * s, accent_color, 2.0 * s, true)
            draw_line(point + Vector2(21, -8) * s, point + Vector2(27, -15) * s, accent_color, 2.0 * s, true)
        3:
            draw_arc(point + Vector2(0, -2) * s, 21.0 * s, PI + 0.25, TAU - 0.25, 24, Color("#fff0c9"), 4.0 * s, true)
            draw_circle(point + Vector2(-13, -9) * s, 2.0 * s, Color("#fff0c9"))
            draw_circle(point + Vector2(13, -9) * s, 2.0 * s, Color("#fff0c9"))

func _shoe(point: Vector2, direction: Vector2, s: float) -> void:
    var end: Vector2 = point + Vector2(12.0 * direction.x, 2.0) * s
    draw_line(point, end, accent_color, 5.0 * s, true)

func _draw_party(center: Vector2, s: float) -> void:
    draw_circle(center + Vector2(0, 17.0) * s, 112.0 * s, Color(accent_color, 0.07))
    draw_arc(center + Vector2(0, 17.0) * s, 104.0 * s, 0.0, TAU, 64, Color(accent_color, 0.28), 2.0 * s, true)
    var colours := [Color("#ff638c"), Color("#ffd34f"), Color("#65e5ff"), Color("#8ee77e")]
    var offsets := [Vector2(-83, 8), Vector2(-28, -5), Vector2(32, -3), Vector2(84, 9)]
    for i in range(4):
        var phase := _clock * 3.4 + float(i) * 1.1
        var bob := sin(phase) * 5.0 * s
        var hip: Vector2 = center + (offsets[i] + Vector2(0, 40 + bob)) * s
        var shoulder: Vector2 = center + (offsets[i] + Vector2(0, 5 + bob)) * s
        var head: Vector2 = center + (offsets[i] + Vector2(0, -25 + bob)) * s
        var arm_wave := sin(phase * 1.4) * 12.0 * s
        var left_elbow: Vector2 = shoulder + Vector2(-16, -13 + arm_wave) * s
        var left_hand: Vector2 = left_elbow + Vector2(-9, -13 - arm_wave * 0.25) * s
        var right_elbow: Vector2 = shoulder + Vector2(16, -15 - arm_wave) * s
        var right_hand: Vector2 = right_elbow + Vector2(9, -13 + arm_wave * 0.25) * s
        _segment(hip, shoulder, 6.0 * s, colours[i])
        _segment(shoulder, left_elbow, 5.0 * s, colours[i])
        _segment(left_elbow, left_hand, 4.5 * s, colours[i])
        _segment(shoulder, right_elbow, 5.0 * s, colours[i])
        _segment(right_elbow, right_hand, 4.5 * s, colours[i])
        var left_knee: Vector2 = hip + Vector2(-9, 17) * s
        var left_foot: Vector2 = left_knee + Vector2(-8 + sin(phase) * 4.0, 16) * s
        var right_knee: Vector2 = hip + Vector2(9, 17) * s
        var right_foot: Vector2 = right_knee + Vector2(8 - sin(phase) * 4.0, 16) * s
        _segment(hip, left_knee, 6.0 * s, colours[i])
        _segment(left_knee, left_foot, 5.0 * s, colours[i])
        _segment(hip, right_knee, 6.0 * s, colours[i])
        _segment(right_knee, right_foot, 5.0 * s, colours[i])
        draw_circle(head, 15.0 * s, colours[i])
        draw_arc(head, 15.0 * s, 0.0, TAU, 32, Color.WHITE, 2.0 * s, true)
        draw_circle(head + Vector2(-4.5, -1) * s, 1.8 * s, Color("#19203b"))
        draw_circle(head + Vector2(4.5, -1) * s, 1.8 * s, Color("#19203b"))
        draw_arc(head + Vector2(0, 3) * s, 4.0 * s, 0.2, PI - 0.2, 12, Color("#19203b"), 1.4 * s, true)
        if i == 1:
            draw_colored_polygon(PackedVector2Array([head + Vector2(-12, -10) * s, head + Vector2(-8, -22) * s, head + Vector2(0, -13) * s, head + Vector2(8, -22) * s, head + Vector2(12, -10) * s]), Color("#ffe08a"))
        elif i == 3:
            draw_arc(head + Vector2(0, -1) * s, 18.0 * s, PI, TAU, 24, Color("#fff0a8"), 3.0 * s, true)
    for i in range(10):
        var angle := _clock * 0.35 + TAU * float(i) / 10.0
        var sparkle: Vector2 = center + Vector2(cos(angle) * (125.0 + float(i % 3) * 7.0), sin(angle) * 68.0 - 5.0) * s
        draw_circle(sparkle, (2.0 + float(i % 2)) * s, Color(colours[i % 4], 0.72))
