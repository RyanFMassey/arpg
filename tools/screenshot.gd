extends SceneTree
## Capture the arena mid-move with the debug overlay on. Needs a real renderer:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --audio-driver Dummy -s tools/screenshot.gd -- screenshots/arena.png

const ARENA_SCENE: String = "res://scenes/arena/test_arena.tscn"
const SETTLE_FRAMES: int = 10
const MOVE_FRAMES: int = 25


func _initialize() -> void:
	var out_path: String = "screenshots/arena.png"
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	var arena: Node = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(arena)
	for i: int in range(SETTLE_FRAMES):
		await physics_frame
	# Press the pointer right of and below the player, exercising the full input chain.
	var player_input: PlayerInput = arena.get_node("PlayerInput") as PlayerInput
	var size: Vector2 = root.get_visible_rect().size
	player_input.submit_pointer(size * Vector2(0.9, 0.3), true)
	player_input.submit_pointer(size * Vector2(0.9, 0.3), false)
	Input.action_press("toggle_debug")
	for i: int in range(MOVE_FRAMES):
		await physics_frame
	Input.action_release("toggle_debug")
	await process_frame
	await process_frame
	var image: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	var error: int = image.save_png(out_path)
	print("Saved %s (%dx%d) error=%d" % [out_path, image.get_width(), image.get_height(), error])
	quit(0 if error == OK else 1)
