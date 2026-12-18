extends RefCounted
class_name GameFeel
## Central feedback bus for the party game.
## Collects screen shake, hit stop, particles, impact rings and floating text.
## The main controller owns drawing; this class only owns state and timing.

const MAX_PARTICLES := 180
const MAX_POPUPS := 24
const MAX_RINGS := 16
const SHAKE_DECAY := 2.6
const SHAKE_MAX_OFFSET := 16.0

var trauma := 0.0
var hit_stop := 0.0
var particles: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var popups: Array[Dictionary] = []
var _clock := 0.0

## Registers a camera shake. Amounts are additive and clamped to keep the screen readable.
func shake(amount: float) -> void:
    if amount <= 0.0:
        return
    trauma = minf(1.0, trauma + amount)

## Freezes gameplay briefly so heavy impacts land with weight.
func freeze(seconds: float) -> void:
    if seconds <= 0.0:
        return
    hit_stop = maxf(hit_stop, seconds)

func burst(position: Vector2, color: Color, count: int = 8, speed: float = 190.0) -> void:
    for i in range(count):
        if particles.size() >= MAX_PARTICLES:
            particles.remove_at(0)
        var angle := TAU * float(i) / float(count) + randf() * 0.5
        var velocity := Vector2(cos(angle), sin(angle)) * speed * randf_range(0.45, 1.15)
        particles.append({
            "pos": position,
            "vel": velocity,
            "life": randf_range(0.24, 0.52),
            "max_life": 0.52,
            "color": color,
            "size": randf_range(2.0, 4.2),
            "gravity": 120.0
        })

func ring(position: Vector2, color: Color, radius: float = 40.0, life: float = 0.35) -> void:
    if rings.size() >= MAX_RINGS:
        rings.remove_at(0)
    rings.append({
        "pos": position,
        "radius": radius,
        "max_radius": radius,
        "life": life,
        "max_life": life,
        "color": color
    })

func popup(position: Vector2, text: String, color: Color = Color.WHITE) -> void:
    if popups.size() >= MAX_POPUPS:
        popups.remove_at(0)
    popups.append({
        "pos": position,
        "text": text,
        "color": color,
        "life": 0.85,
        "max_life": 0.85,
        "vel": Vector2(0.0, -46.0)
    })

func update(delta: float) -> void:
    _clock += delta
    trauma = maxf(0.0, trauma - SHAKE_DECAY * delta)
    for i in range(particles.size() - 1, -1, -1):
        var particle: Dictionary = particles[i]
        particle.life = float(particle.life) - delta
        if float(particle.life) <= 0.0:
            particles.remove_at(i)
            continue
        particle.pos += Vector2(particle.vel) * delta
        particle.vel.y += float(particle.gravity) * delta
        particle.vel = Vector2(particle.vel) * (1.0 - 2.4 * delta)
        particles[i] = particle
    for i in range(rings.size() - 1, -1, -1):
        var ring_state: Dictionary = rings[i]
        ring_state.life = float(ring_state.life) - delta
        if float(ring_state.life) <= 0.0:
            rings.remove_at(i)
            continue
        var progress := 1.0 - float(ring_state.life) / maxf(0.001, float(ring_state.max_life))
        ring_state.radius = float(ring_state.max_radius) * (0.25 + 0.75 * progress)
        rings[i] = ring_state
    for i in range(popups.size() - 1, -1, -1):
        var popup_state: Dictionary = popups[i]
        popup_state.life = float(popup_state.life) - delta
        if float(popup_state.life) <= 0.0:
            popups.remove_at(i)
            continue
        popup_state.pos += Vector2(popup_state.vel) * delta
        popup_state.vel.y += 34.0 * delta
        popups[i] = popup_state

## Camera offset produced by the current trauma level.
func shake_offset() -> Vector2:
    if trauma <= 0.0:
        return Vector2.ZERO
    var power := trauma * trauma * SHAKE_MAX_OFFSET
    return Vector2(sin(_clock * 57.0), cos(_clock * 43.0)) * power

func reset() -> void:
    trauma = 0.0
    hit_stop = 0.0
    particles.clear()
    rings.clear()
    popups.clear()