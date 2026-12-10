extends SceneTree
## Drives the real UI headlessly and dumps the character buffer as text.
## godot --headless --path . --script tests/ui_smoke.gd

func dump(ui: Control, title: String) -> void:
	ui.call("_draw_to_term")
	var t: Term = ui.get("term")
	print("---------------- ", title)
	for y: int in t.rows:
		var line: String = ""
		for x: int in t.cols:
			line += t.ch[y * t.cols + x]
		print(line.rstrip(" "))

func _init() -> void:
	var ui: Control = (load("res://ui/main.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	await process_frame
	await process_frame
	dump(ui, "title")
	ui.set("build", {"name": "Smoke", "race": "saltborn", "omen": "heron", "cls": "marshwarden"})
	ui.call("pick_race")
	dump(ui, "race menu")
	ui.call("start_game")
	var g: Game = ui.get("g")
	dump(ui, "play")
	for k: String in ["l", "l", "j", "r", "s", "Tab", "z"]:
		ui.call("play_input", k)
	for scr: String in ["inventory_menu", "magic_menu", "journal_menu", "alchemy_menu", "rest_menu", "levelup_menu"]:
		ui.call(scr)
		dump(ui, scr)
		ui.call("close_all_menus")
	for pg: String in ["draw_character", "draw_help", "draw_world_map", "draw_effects"]:
		ui.call("show_page", Callable(ui, pg))
		dump(ui, pg)
		ui.set("screen", "play")
	for a: Actor in g.map.actors:
		if a.kind == "npc" and a.d.has("services"):
			ui.call("talk_menu", a)
			if a.def_id == "trader_mirelle":
				dump(ui, "talk " + a.name)
				ui.call("trade_menu", a, true)
				dump(ui, "buy")
			if (a.d["services"] as Array).has("training"):
				ui.call("train_menu", a)
			if (a.d["services"] as Array).has("spells"):
				ui.call("spells_menu", a)
			if (a.d["services"] as Array).has("spellmaking"):
				ui.call("spellmaking_menu", a)
				ui.call("enchant_menu", a)
			ui.call("close_all_menus")
	ui.call("start_fire")
	ui.call("start_target", "Look", Callable())
	dump(ui, "target")
	ui.set("screen", "play")
	print("UI SMOKE OK")
	quit(0)
