extends Node

signal android_back_pressed

func _ready() -> void:
    set_keep_screen_on(false)

func set_keep_screen_on(enabled: bool) -> void:
    if OS.has_feature("android"):
        DisplayServer.screen_set_keep_on(enabled)

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        android_back_pressed.emit()

func vibrate_impact(duration_ms: int = 35) -> void:
    if OS.has_feature("android") and duration_ms > 0:
        Input.vibrate_handheld(clampi(duration_ms, 1, 100))

func get_safe_area_rect(viewport_size: Vector2, extra_padding: float = 12.0) -> Rect2:
    if not OS.has_feature("android"):
        return Rect2(Vector2.ZERO, viewport_size)
    var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
    var window_size: Vector2i = DisplayServer.window_get_size()
    if window_size.x <= 0 or window_size.y <= 0 or safe_rect.size.x <= 0 or safe_rect.size.y <= 0:
        return Rect2(Vector2.ZERO, viewport_size)
    var scale := Vector2(viewport_size.x / float(window_size.x), viewport_size.y / float(window_size.y))
    var origin := Vector2(safe_rect.position) * scale + Vector2(extra_padding, extra_padding)
    var size := Vector2(safe_rect.size) * scale - Vector2(extra_padding * 2.0, extra_padding * 2.0)
    return Rect2(origin, Vector2(maxf(0.0, size.x), maxf(0.0, size.y)))
