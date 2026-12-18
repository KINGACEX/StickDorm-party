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
    _refill_bag()
    _load_audio_levels()
    # Build the additional original loops after the menu has had a frame to
    # appear; this avoids delaying the first visible screen with synthesis.
    call_deferred("_build_procedural_tracks")

func _build_procedural_tracks() -> void:
    for track_id in range(1, 4):
        await get_tree().process_frame
        _tracks.append(_make_track(track_id))
    _refill_bag()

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
    var safe_id := clampi(track_id, 1, 3)
    var count := int(RATE * DURATION)
    var pcm := PackedByteArray()
    pcm.resize(count * 2)

    # Three distinct arrangements: bright synth-pop, playful swing, and
    # faster arcade energy. These are original procedural compositions.
    var roots := [110.0, 98.0, 130.81, 116.54]
    var progressions := [
        [0, 5, 7, 3],
        [0, 3, 8, 5],
        [0, 7, 5, 9]
    ]
    var major := [0, 2, 4, 7, 9, 7, 4, 2]
    var minor := [0, 3, 5, 7, 10, 7, 5, 3]
    var pentatonic := [0, 2, 5, 7, 9, 12, 9, 7]
    var melody: Array = major if safe_id == 1 else (minor if safe_id == 2 else pentatonic)
    var bpm: float = 120.0
    var beat := 60.0 / bpm
    var root: float = roots[safe_id]

    for n in range(count):
        var t := float(n) / RATE
        var bar := int(t / (beat * 4.0)) % 4
        var local := fposmod(t, beat * 4.0)
        var beat_time := fposmod(local, beat)
        var beat_index := int(local / beat)
        var eighth_index := int(local / (beat * 0.5))
        var eighth_time := fposmod(local, beat * 0.5)
        var chord := root * pow(2.0, float(progressions[safe_id - 1][bar]) / 12.0)

        # Warm chord bed with a little harmonic movement.
        var pad_phase := TAU * chord * local
        var pad := (sin(pad_phase) + 0.34 * sin(pad_phase * 2.0) + 0.16 * sin(pad_phase * 3.0)) * 0.075

        # Rounded bass pulse, retriggered each beat.
        var bass_env := exp(-beat_time * 3.2)
        var bass_phase := TAU * chord * 0.5 * beat_time
        var bass := (sin(bass_phase) + 0.18 * sin(bass_phase * 2.0)) * bass_env * 0.19

        # A short, bright lead motif with a soft second harmonic.
        var note: int = melody[eighth_index % melody.size()]
        var lead_hz := chord * pow(2.0, float(note) / 12.0) * 2.0
        var lead_env := exp(-eighth_time * 4.0)
        var lead_phase := TAU * lead_hz * eighth_time
        var lead := (sin(lead_phase) + 0.22 * sin(lead_phase * 2.0)) * lead_env * 0.105

        # Kick on each beat, with a deeper accent on the first beat of a bar.
        var kick_env := exp(-beat_time * 20.0)
        var kick_pitch := 48.0 + 52.0 * kick_env
        var kick_gain := 0.13 if beat_index % 4 == 0 else 0.085
        var kick := sin(TAU * kick_pitch * beat_time) * kick_env * kick_gain

        # Snare-like backbeat and short noise hats; deterministic wave layers
        # keep the loops reproducible and avoid runtime random-number work.
        var snare := 0.0
        if beat_index % 4 == 1 or beat_index % 4 == 3:
            var snare_env := exp(-beat_time * 17.0)
            var noise := sin(TAU * 947.0 * t) * sin(TAU * 1379.0 * t)
            snare = (noise * 0.65 + sin(TAU * 185.0 * beat_time) * 0.35) * snare_env * 0.075

        var hat_env := exp(-eighth_time * 42.0)
        var hat := sin(TAU * 7200.0 * t) * hat_env * 0.025
        if safe_id == 2:
            # Slightly swung offbeats make the second loop feel more playful.
            hat *= 0.55 if eighth_index % 2 == 0 else 1.0

        var sparkle := sin(TAU * (lead_hz * 2.0) * eighth_time) * lead_env * 0.018
        var edge := minf(1.0, minf(t / 0.035, (DURATION - t) / 0.035))
        var sample := clampf((pad + bass + lead + kick + snare + hat + sparkle) * edge, -0.92, 0.92)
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
    if not ["ui_click", "score", "impact", "win", "draw"].has(effect):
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
