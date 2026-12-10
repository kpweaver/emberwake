class_name DB
extends RefCounted
## Content database. Loads a content pack (a directory of JSON files).
## The engine never hardcodes setting-specific names; swap the pack to reskin.

static var pack_dir: String = ""
static var meta: Dictionary = {}
static var effects: Dictionary = {}
static var items: Dictionary = {}
static var creatures: Dictionary = {}
static var npcs: Dictionary = {}
static var spells: Dictionary = {}
static var races: Dictionary = {}
static var omens: Dictionary = {}
static var classes: Dictionary = {}
static var factions: Dictionary = {}
static var towns: Dictionary = {}
static var dungeons: Dictionary = {}
static var quests: Dictionary = {}
static var tables: Dictionary = {}
static var race_ids: Array = []
static var omen_ids: Array = []
static var class_ids: Array = []

static func load_pack(dir: String = "res://content/saltreach") -> void:
	Rules.load_rules()
	pack_dir = dir
	meta = Rules.read_json(dir + "/meta.json")
	effects = _index(dir + "/effects.json")
	items = _index(dir + "/items.json")
	creatures = _index(dir + "/creatures.json")
	npcs = _index(dir + "/npcs.json")
	spells = _index(dir + "/spells.json")
	races = _index(dir + "/races.json")
	omens = _index(dir + "/omens.json")
	classes = _index(dir + "/classes.json")
	factions = _index(dir + "/factions.json")
	towns = _index(dir + "/towns.json")
	dungeons = _index(dir + "/dungeons.json")
	quests = _index(dir + "/quests.json")
	tables = Rules.read_json(dir + "/tables.json")
	race_ids = _ids(dir + "/races.json")
	omen_ids = _ids(dir + "/omens.json")
	class_ids = _ids(dir + "/classes.json")
	for id: String in spells:
		finalize_spell(spells[id])

static func _index(path: String) -> Dictionary:
	var out: Dictionary = {}
	var arr: Array = Rules.read_json(path)
	for e: Dictionary in arr:
		out[e["id"]] = e
	return out

static func _ids(path: String) -> Array:
	var out: Array = []
	var arr: Array = Rules.read_json(path)
	for e: Dictionary in arr:
		out.append(e["id"])
	return out

## Normalise one spell effect entry and return its magicka cost.
static func spell_effect_cost(e: Dictionary) -> float:
	var ed: Dictionary = effects[e["eff"]]
	var mn: float = float(e.get("min", e.get("mag", 1)))
	var mx: float = float(e.get("max", e.get("mag", mn)))
	return Rules.effect_cost(float(ed["cost"]), mn, mx, float(e.get("dur", 1)), float(e.get("area", 0)),
		str(e.get("range", "self")) == "target", not ed.get("no_mag", false), not ed.get("no_dur", false))

## Fills in cost and school (school of the costliest effect) if absent.
static func finalize_spell(sp: Dictionary) -> void:
	var total: float = 0.0
	var best: float = -1.0
	var school: String = "restoration"
	for e: Dictionary in sp["effects"]:
		var cst: float = spell_effect_cost(e)
		total += cst
		if cst > best:
			best = cst
			school = effects[e["eff"]]["school"]
	if not sp.has("cost"):
		sp["cost"] = maxi(1, roundi(total))
	sp["school"] = school

static func effect_label(e: Dictionary) -> String:
	var ed: Dictionary = effects[e["eff"]]
	var s: String = ed["name"]
	var arg: String = e.get("arg", "")
	if arg != "":
		if Rules.ATTR_NAMES.has(arg):
			s += " " + Rules.ATTR_NAMES[arg]
		elif Rules.SKILLS.has(arg):
			s += " " + Rules.SKILLS[arg]["name"]
		elif creatures.has(arg):
			s += " " + creatures[arg]["name"]
		elif items.has(arg):
			s += " " + items[arg]["name"]
	if not ed.get("no_mag", false):
		var mn: float = float(e.get("min", e.get("mag", 1)))
		var mx: float = float(e.get("max", e.get("mag", mn)))
		s += " %d" % int(mn) if mn == mx else " %d-%d" % [int(mn), int(mx)]
	if not ed.get("no_dur", false) and float(e.get("dur", 1)) > 1:
		s += " for %ds" % int(e.get("dur", 1))
	if e.has("range") and e["range"] != "self":
		s += " on " + str(e["range"])
	if float(e.get("area", 0)) > 0:
		s += " (%d ft)" % int(e["area"])
	return s
