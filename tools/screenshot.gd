extends SceneTree
## Capture reference screenshots of the lobby and live gameplay.
## The simulation is driven with a fixed step so the images are deterministic.

const Main = preload("res://scripts/main.gd")

const OUT_DIR := "/workspace/output/screenshots"
const STEP := 0.016

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    DirAccess.make_dir_recursive_absolute(OUT_DIR)
    var main := Main.new()
    root.add_child(main)
    main.set_process(false)
    await process_frame
    # The creator splash fades on a real time tween, so drop it for clean captures.
    main.creator_splash.visible = false
    _advance(main, 40)
    await process_frame
    _save("lobby.png")
    main.selected_players = 4
    main.lobby_player_count = 4
    main._start_game(0)
    _advance(main, 24)
    await process_frame
    _save("gameplay_rooftop.png")
    main._start_game(8)
    _advance(main, 24)
    await process_frame
    _save("gameplay_laser.png")
    main._start_game(6)
    _advance(main, 24)
    await process_frame
    _save("gameplay_color_pad.png")
    main._start_game(4)
    _advance(main, 24)
    await process_frame
    _save("gameplay_relay_crate.png")
    print("SCREENSHOT_DONE")
    quit(0)

func _advance(main: Node, frames: int) -> void:
    for i in range(frames):
        main._process(STEP)

func _save(file_name: String) -> void:
    var image := root.get_texture().get_image()
    var path := OUT_DIR + "/" + file_name
    var error := image.save_png(path)
    print("SCREENSHOT ", path, " error=", error)
