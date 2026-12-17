extends Control
## Lightweight, original vector stickman loops for the loading and home screens.
## Drawn at runtime so the visuals stay crisp and add no texture memory overhead.

@export_enum("run", "celebrate") var animation_style: String = "run"
@export var accent_color: Color = Color("#5de4ff")

var _clock := 0.0
const INK := Color("#f5f7ff")
const SOFT_INK := Color(0.86, 0.93, 1.0, 0.72)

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
    else:
        _draw_runner(center, scale_factor)

func _draw_runner(center: Vector2, s: float) -> void:
    var phase := _clock * 10.5
    var stride := sin(phase) * 22.0 * s
    var lift := absf(cos(phase)) * 5.0 * s
    var bob := sin(phase * 2.0) * 2.8 * s
    var hip := center + Vector2(0.0, 25.0 * s + bob - lift)
    var shoulder := center + Vector2(0.0, -7.0 * s + bob - lift)
    var head := center + Vector2(0.0, -34.0 * s + bob - lift)

    for i in range(3):
        var alpha := 0.18 - float(i) * 0.045
        var y := -4.0 + float(i) * 13.0
        draw_line(center + Vector2(-75.0, y) * s, center + Vector2(-48.0, y) * s, Color(accent_color, alpha), 2.5 * s, true)

    _segment(hip, shoulder, 7.0 * s, INK)
    var left_elbow := shoulder + Vector2(-18.0 - stride * 0.24, 10.0 * s)
    var left_hand := left_elbow + Vector2(-10.0 - stride * 0.42, 15.0 * s)
    var right_elbow := shoulder + Vector2(18.0 + stride * 0.24, 8.0 * s)
    var right_hand := right_elbow + Vector2(10.0 + stride * 0.42, -14.0 * s)
    _segment(shoulder, left_elbow, 6.0 * s, INK)
    _segment(left_elbow, left_hand, 5.5 * s, INK)
    _segment(shoulder, right_elbow, 6.0 * s, INK)
    _segment(right_elbow, right_hand, 5.5 * s, INK)

    var left_knee := hip + Vector2(-12.0 * s + stride * 0.30, 22.0 * s)
    var left_foot := left_knee + Vector2(-8.0 * s + stride * 0.62, 18.0 * s + lift * 0.35)
    var right_knee := hip + Vector2(12.0 * s - stride * 0.30, 22.0 * s)
    var right_foot := right_knee + Vector2(8.0 * s - stride * 0.62, 18.0 * s + (5.0 * s - lift * 0.35))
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
    var hip := center + Vector2(0.0, 25.0 * s + bounce)
    var shoulder := center + Vector2(0.0, -7.0 * s + bounce)
    var head := center + Vector2(0.0, -34.0 * s + bounce)

    _segment(hip, shoulder, 7.0 * s, INK)
    var left_elbow := shoulder + Vector2(-20.0 * s, -24.0 * s)
    var left_hand := left_elbow + Vector2(-9.0 * s, -15.0 * s - wave)
    var right_elbow := shoulder + Vector2(20.0 * s, -24.0 * s)
    var right_hand := right_elbow + Vector2(9.0 * s, -15.0 * s + wave)
    _segment(shoulder, left_elbow, 6.0 * s, INK)
    _segment(left_elbow, left_hand, 5.5 * s, INK)
    _segment(shoulder, right_elbow, 6.0 * s, INK)
    _segment(right_elbow, right_hand, 5.5 * s, INK)

    var left_knee := hip + Vector2(-15.0 * s, 23.0 * s)
    var left_foot := left_knee + Vector2(-8.0 * s, 18.0 * s)
    var right_knee := hip + Vector2(15.0 * s, 23.0 * s)
    var right_foot := right_knee + Vector2(11.0 * s, 16.0 * s + sin(_clock * 3.8) * 3.0 * s)
    _segment(hip, left_knee, 7.0 * s, INK)
    _segment(left_knee, left_foot, 6.0 * s, INK)
    _segment(hip, right_knee, 7.0 * s, INK)
    _segment(right_knee, right_foot, 6.0 * s, INK)
    _shoe(left_foot, Vector2(-1.0, 0.0), s)
    _shoe(right_foot, Vector2(1.0, 0.0), s)
    _head(head, s)

    for i in range(6):
        var angle := _clock * 0.45 + TAU * float(i) / 6.0
        var point := center + Vector2(cos(angle) * 65.0, sin(angle) * 39.0 - 5.0) * s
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

func _shoe(point: Vector2, direction: Vector2, s: float) -> void:
    var end := point + Vector2(12.0 * direction.x, 2.0) * s
    draw_line(point, end, accent_color, 5.0 * s, true)
