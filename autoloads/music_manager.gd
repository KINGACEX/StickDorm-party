extends Node
## Persistent, original procedural soundtrack. All tracks are generated locally.

const RATE := 22050
const DURATION := 8.0
const SETTINGS_PATH := "user://stickdorm_settings.cfg"
var fade_duration := 0.8
var duck_music_db := -9.0
var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _jingle: AudioStreamPlayer
var _active: AudioStreamPlayer
var _fade: Tween
var _duck: Tween
var _home: AudioStream
var _tracks: Array[AudioStream] = []
var _bag: Array[AudioStream] = []
var _sfx_voices: Array[AudioStreamPlayer] = []
var _sfx_cache: Dictionary = {}
var _sfx_voice_index := 0
var _sfx_rng := RandomNumberGenerator.new()

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _ensure_bus("Music")
    _ensure_bus("SFX")
    _a = AudioStreamPlayer.new()
    _b = AudioStreamPlayer.new()
    _jingle = AudioStreamPlayer.new()
    _a.bus = "Music"
    _b.bus = "Music"
    _jingle.bus = "SFX"
    add_child(_a)
    add_child(_b)
    add_child(_jingle)
    _active = _a
    _sfx_rng.randomize()
    for i in range(6):
        var voice := AudioStreamPlayer.new()
        voice.bus = "SFX"
        add_child(voice)
        _sfx_voices.append(voice)
    _jingle.finished.connect(_on_jingle_finished)
    _home = _load_mp3_asset("res://assets/audio/main_menu_loop.mp3.b64")
    if _home == null:
        _home = _make_track(0)
    var arcade_track := _load_mp3_asset("res://assets/audio/arcade_loop.mp3.b64")
    if arcade_track != null:
        _tracks.append(arcade_track)
    else:
        for i in range(1, 4):
            _tracks.append(_make_track(i))
    _refill_bag()
    _load_audio_levels()

func _load_mp3_asset(path: String) -> AudioStreamMP3:
    if not FileAccess.file_exists(path):
        push_warning("MusicManager: Optional music asset missing: " + path)
        return null
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        push_warning("MusicManager: Could not open music asset: " + path)
        return null
    var encoded := file.get_as_text().strip_edges()
    file.close()
    var bytes := Marshalls.base64_to_raw(encoded)
    if bytes.size() < 1024:
        push_warning("MusicManager: Music asset is empty or invalid: " + path)
        return null
    var stream := AudioStreamMP3.new()
    stream.data = bytes
    stream.loop = true
    return stream

func _ensure_bus(bus_name: String) -> void:
    if AudioServer.get_bus_index(bus_name) >= 0:
        return
    AudioServer.add_bus()
    var index := AudioServer.bus_count - 1
    AudioServer.set_bus_name(index, bus_name)
    AudioServer.set_bus_send(index, "Master")

func _make_track(track_id: int) -> AudioStreamWAV:
    var count := int(RATE * DURATION)
    var pcm := PackedByteArray()
    pcm.resize(count * 2)
    var roots := [110.0, 98.0, 130.81, 116.54]
    var progression := [0, 3, 5, 4]
    var major := [0, 2, 4, 7, 9, 7, 4, 2]
    var minor := [0, 3, 5, 7, 10, 7, 5, 3]
    var melody: Array = minor if track_id == 2 else major
    var root: float = roots[track_id]
    var bpm: float = [104.0, 124.0, 132.0, 116.0][track_id]
    var beat: float = 60.0 / bpm
    for n in range(count):
        var t := float(n) / RATE
        var bar := int(t / (beat * 4.0)) % 4
        var local := fposmod(t, beat * 4.0)
        var chord := root * pow(2.0, float(progression[bar]) / 12.0)
        var beat_time := fposmod(local, beat)
        var beat_index := int(local / beat)
        var pad := (sin(TAU * chord * local) + 0.48 * sin(TAU * chord * 1.25 * local) + 0.32 * sin(TAU * chord * 1.5 * local)) * 0.10
        var bass := sin(TAU * chord * 0.5 * beat_time) * exp(-beat_time * 5.0) * 0.22
        var note: int = melody[(beat_index * 2 + int(local / (beat * 0.5))) % melody.size()]
        var eighth := fposmod(local, beat * 0.5)
        var lead_hz := chord * pow(2.0, float(note) / 12.0) * 2.0
        var lead := sin(TAU * lead_hz * eighth) * exp(-eighth * 3.2) * 0.12
        var kick_env := exp(-beat_time * 18.0)
        var kick := sin(TAU * (48.0 + 42.0 * kick_env) * beat_time) * kick_env * 0.12
        var texture := 0.0
        if track_id == 1:
            texture = sin(TAU * 880.0 * t) * 0.018
        elif track_id == 2:
            texture = sin(TAU * 660.0 * t) * 0.016
        elif track_id == 3:
            texture = sin(TAU * 990.0 * t) * 0.014
        var edge := minf(1.0, minf(t / 0.045, (DURATION - t) / 0.045))
        var sample := clampf((pad + bass + lead + kick + texture) * edge, -0.92, 0.92)
        pcm.encode_s16(n * 2, int(sample * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.stereo = false
    stream.data = pcm
    stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
    stream.loop_begin = 0
    stream.loop_end = count
    return stream


func play_sfx(effect: String) -> void:
    if not ["ui_click", "score", "impact", "win", "draw", "jump", "countdown", "bump", "eliminate", "pickup"].has(effect):
        return
    if not _sfx_cache.has(effect):
        _sfx_cache[effect] = _make_sfx(effect)
    if _sfx_voices.is_empty():
        return
    var voice: AudioStreamPlayer = _sfx_voices[_sfx_voice_index]
    _sfx_voice_index = (_sfx_voice_index + 1) % _sfx_voices.size()
    voice.stream = _sfx_cache[effect]
    voice.play()

func _make_sfx(effect: String) -> AudioStreamWAV:
    var duration := 0.10
    var base_frequency := 620.0
    if effect == "score":
        duration = 0.22
        base_frequency = 660.0
    elif effect == "impact":
        duration = 0.13
        base_frequency = 145.0
    elif effect == "win":
        duration = 0.52
        base_frequency = 523.25
    elif effect == "draw":
        duration = 0.34
        base_frequency = 392.0
    elif effect == "jump":
        duration = 0.15
        base_frequency = 420.0
    elif effect == "countdown":
        duration = 0.09
        base_frequency = 880.0
    elif effect == "bump":
        duration = 0.12
        base_frequency = 190.0
    elif effect == "eliminate":
        duration = 0.36
        base_frequency = 520.0
    elif effect == "pickup":
        duration = 0.14
        base_frequency = 780.0
    var count := int(RATE * duration)
    var pcm := PackedByteArray()
    pcm.resize(count * 2)
    for n in range(count):
        var t := float(n) / RATE
        var progress := t / duration
        var frequency := base_frequency
        var amplitude := 0.20
        if effect == "ui_click":
            frequency = lerpf(560.0, 880.0, progress)
            amplitude = 0.15
        elif effect == "score":
            frequency = 660.0 if progress < 0.48 else 880.0
            amplitude = 0.18
        elif effect == "impact":
            frequency = lerpf(150.0, 58.0, progress)
            amplitude = 0.22
        elif effect == "win":
            if progress < 0.34:
                frequency = 523.25
            elif progress < 0.67:
                frequency = 659.25
            else:
                frequency = 783.99
            amplitude = 0.19
        elif effect == "draw":
            frequency = lerpf(392.0, 261.63, progress)
            amplitude = 0.16
        elif effect == "jump":
            frequency = lerpf(420.0, 760.0, progress)
            amplitude = 0.17
        elif effect == "countdown":
            frequency = 880.0
            amplitude = 0.15
        elif effect == "bump":
            frequency = lerpf(190.0, 92.0, progress)
            amplitude = 0.21
        elif effect == "eliminate":
            frequency = lerpf(520.0, 118.0, progress)
            amplitude = 0.20
        elif effect == "pickup":
            frequency = lerpf(780.0, 1180.0, progress)
            amplitude = 0.16
        var attack := minf(1.0, t / 0.008)
        var release := pow(maxf(0.0, 1.0 - progress), 1.8)
        var envelope := attack * release
        var tone := sin(TAU * frequency * t)
        var overtone := sin(TAU * frequency * 2.01 * t) * 0.16
        var sample := clampf((tone + overtone) * amplitude * envelope, -0.88, 0.88)
        pcm.encode_s16(n * 2, int(sample * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.stereo = false
    stream.data = pcm
    return stream

func play_home_theme(fade_time: float = -1.0) -> void:
    play_music(_home, fade_time)

func play_next_minigame_track(fade_time: float = 0.55) -> void:
    if _bag.is_empty():
        _refill_bag()
    if _bag.is_empty():
        return
    var track: AudioStream = _bag.pop_back()
    if track == _active.stream and not _bag.is_empty():
        _bag.push_front(track)
        track = _bag.pop_back()
    play_music(track, fade_time)

func play_music(stream: AudioStream, fade_time: float = -1.0) -> void:
    if stream == null or (_active.stream == stream and _active.playing):
        return
    var duration := fade_duration if fade_time < 0.0 else maxf(0.0, fade_time)
    var next := _b if _active == _a else _a
    if _fade != null and _fade.is_valid():
        _fade.kill()
    next.stream = stream
    next.volume_db = -36.0
    next.play()
    var old := _active
    _active = next
    _fade = create_tween()
    _fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _fade.set_parallel(true)
    _fade.tween_property(next, "volume_db", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    if old.playing:
        _fade.parallel().tween_property(old, "volume_db", -36.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
        _fade.chain().tween_callback(old.stop)

func stop_music(fade_time: float = -1.0) -> void:
    if _active == null or not _active.playing:
        return
    if _fade != null and _fade.is_valid():
        _fade.kill()
    var duration := fade_duration if fade_time < 0.0 else maxf(0.0, fade_time)
    _fade = create_tween()
    _fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _fade.tween_property(_active, "volume_db", -36.0, duration)
    _fade.tween_callback(_active.stop)

func play_jingle(stream: AudioStream, duck_music: bool = true) -> void:
    if stream == null:
        return
    _jingle.stream = stream
    _jingle.play()
    if duck_music and _active.playing:
        if _duck != null and _duck.is_valid():
            _duck.kill()
        _duck = create_tween()
        _duck.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
        _duck.tween_property(_active, "volume_db", duck_music_db, 0.12)

func _on_jingle_finished() -> void:
    if _active.playing:
        if _duck != null and _duck.is_valid():
            _duck.kill()
        _duck = create_tween()
        _duck.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
        _duck.tween_property(_active, "volume_db", 0.0, 0.28)

func _refill_bag() -> void:
    _bag = _tracks.duplicate()
    _bag.shuffle()

func set_bus_volume_linear(bus_name: String, value: float) -> void:
    var index := AudioServer.get_bus_index(bus_name)
    if index >= 0:
        AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.0001, clampf(value, 0.0, 1.0))))

func get_bus_volume_linear(bus_name: String) -> float:
    var index := AudioServer.get_bus_index(bus_name)
    return db_to_linear(AudioServer.get_bus_volume_db(index)) if index >= 0 else 1.0

func save_audio_settings() -> void:
    var config := ConfigFile.new()
    config.load(SETTINGS_PATH)
    config.set_value("settings", "music_volume", get_bus_volume_linear("Music"))
    config.set_value("settings", "sfx_volume", get_bus_volume_linear("SFX"))
    var error := config.save(SETTINGS_PATH)
    if error != OK:
        push_warning("MusicManager: Could not save audio preferences (error %d)." % error)

func _load_audio_levels() -> void:
    var config := ConfigFile.new()
    var error := config.load(SETTINGS_PATH)
    if error != OK and error != ERR_FILE_NOT_FOUND:
        push_warning("MusicManager: Could not load audio preferences (error %d)." % error)
        return
    set_bus_volume_linear("Music", float(config.get_value("settings", "music_volume", 0.8)))
    set_bus_volume_linear("SFX", float(config.get_value("settings", "sfx_volume", 1.0)))
