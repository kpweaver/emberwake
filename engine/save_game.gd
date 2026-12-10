class_name SaveGame
extends RefCounted
## JSON persistence. Permadeath: the save is deleted on load and on death.

const PATH: String = "user://save.json"

static func to_dict(g: Game) -> Dictionary:
	var ms: Dictionary = {}
	for mid: String in g.maps:
		ms[mid] = (g.maps[mid] as GameMap).to_dict()
	var customs: Dictionary = {}
	for sid: String in DB.spells:
		if DB.spells[sid].get("custom", false):
			customs[sid] = DB.spells[sid]
	return {"version": 1, "seed": g.seed_value, "rng": str(g.rng.get_state()), "now": g.now, "next_pulse": g.next_pulse,
		"next_id": g.next_id, "quests": g.quests, "kills": g.kills, "anchor": g.anchor, "custom_n": g.custom_n,
		"map": g.map.id, "maps": ms, "player": g.player.to_dict(), "log": g.log.slice(maxi(0, g.log.size() - 40)),
		"spells": customs}

static func from_dict(o: Dictionary) -> Game:
	for sid: String in o.get("spells", {}):
		DB.spells[sid] = o["spells"][sid]
	var g := Game.new()
	g.seed_value = int(o["seed"])
	g.rng = Rng.new(g.seed_value)
	g.rng.set_state(int(str(o["rng"])))
	g.now = int(o["now"])
	g.next_pulse = int(o["next_pulse"])
	g.next_id = int(o["next_id"])
	g.quests = o["quests"]
	g.kills = o["kills"]
	g.anchor = o["anchor"]
	g.custom_n = int(o["custom_n"])
	for mid: String in o["maps"]:
		g.maps[mid] = GameMap.from_dict(o["maps"][mid])
	g.map = g.maps[o["map"]]
	g.player = Actor.from_dict(o["player"])
	g.map.actors.append(g.player)
	g.log = o["log"]
	g.update_fov()
	return g

static func save(g: Game, path: String = PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(g)))
	return true

static func exists(path: String = PATH) -> bool:
	return FileAccess.file_exists(path)

static func load_game(path: String = PATH) -> Game:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var o: Variant = JSON.parse_string(f.get_as_text())
	if o == null:
		return null
	return from_dict(o)

static func delete(path: String = PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
