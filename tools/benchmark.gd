extends SceneTree
## Headless gameplay benchmark.
## Runs every minigame with a fixed 60 Hz step and reports the CPU cost of the
## simulation loop per frame. Headless Godot skips rendering, so these numbers
## measure gameplay logic cost, not GPU fill cost.

const Main = preload("res://scripts/main.gd")
const ModeProfiles = preload("res://scripts/mode_profiles.gd")

const WARMUP_FRAMES := 10
const MEASURED_FRAMES := 600
const STEP := 0.016

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var main := Main.new()
    root.add_child(main)
    await process_frame
    print("BENCHMARK_BEGIN")
    var worst := 0.0
    var total := 0.0
    for mode_index in range(15):
        main.selected_players = 4
        main.lobby_player_count = 4
        main._start_game(mode_index)
        for i in range(WARMUP_FRAMES):
            main._process(STEP)
        var started := Time.get_ticks_usec()
        for i in range(MEASURED_FRAMES):
            main._process(STEP)
        var elapsed := float(Time.get_ticks_usec() - started)
        var per_frame_ms := elapsed / float(MEASURED_FRAMES) / 1000.0
        worst = maxf(worst, per_frame_ms)
        total += per_frame_ms
        print("BENCHMARK %-24s %.4f ms/frame  %.1f fps-equivalent" % [ModeProfiles.display_name(mode_index), per_frame_ms, 1000.0 / maxf(0.0001, per_frame_ms)])
    print("BENCHMARK average %.4f ms/frame, worst %.4f ms/frame" % [total / 15.0, worst])
    print("BENCHMARK_END")
    quit(0)
