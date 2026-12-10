extends SceneTree
## Renders the real game window and saves a PNG:  godot --path . --script tests/screenshot.gd -- <out.png>

func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://shot.png"
	var ui: Control = (load("res://ui/main.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	await process_frame
	ui.set("build", {"name": "Veyra", "race": "cindermarked", "omen": "lantern", "cls": "kilnmage"})
	ui.call("start_game")
	for k: String in ["l", "l", "l", "j", "j"]:
		ui.call("play_input", k)
	for i: int in 6:
		await process_frame
	root.get_texture().get_image().save_png(out)
	quit(0)
