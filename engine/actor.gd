class_name Actor
extends RefCounted
## Any living thing: the player, an NPC or a creature. Pure simulation state.

var id: int = 0
var name: String = ""
var glyph: String = "?"
var color: String = "ffffff"
var x: int = 0
var y: int = 0
var def_id: String = ""
var kind: String = "creature"      # player | npc | creature
var is_player: bool = false
var d: Dictionary = {}             # source definition (creature / npc)

var attrs: Dictionary = {}         # base attributes
var skills: Dictionary = {}        # base skills (humanoids)
var progress: Dictionary = {}      # skill id -> progress points
var level: int = 1
var base_hp: float = 1.0
var hp: float = 1.0
var mp: float = 0.0
var fp: float = 0.0
var magicka_mult: float = 1.0

var inv: Array[Item] = []
var equip: Dictionary = {}         # slot -> Item
var gold: int = 0
var effects: Array = []            # active effect instances (dictionaries)
var spells: Array = []             # known spell ids
var powers_used: Dictionary = {}   # spell id -> tick it becomes available again
var diseases: Array = []

# player build
var race: String = ""
var omen: String = ""
var cls_name: String = ""
var spec: String = "combat"
var majors: Array = []
var minors: Array = []
var fav_attrs: Array = []
var level_progress: int = 0
var attr_ups: Dictionary = {}      # attribute -> skill increases since last level
var pending_levels: int = 0
var faction_ranks: Dictionary = {} # faction id -> rank index
var faction_rep: Dictionary = {}
var reputation: int = 0
var bounty: int = 0

# behaviour / state
var side: String = "neutral"       # hostile | neutral | ally
var aware: bool = false
var last_seen: Vector2i = Vector2i(-1, -1)
var home: Vector2i = Vector2i(-1, -1)
var next_tick: int = 0
var dead: bool = false
var running: bool = false
var sneaking: bool = false
var detected: bool = true
var knocked_until: int = 0
var summon_until: int = -1
var temp_disp: float = 0.0
var stock: Array[Item] = []        # merchant goods
var stock_day: int = -1
var facing: Vector2i = Vector2i(0, 1)
var boss: bool = false
var quick_attack: bool = false
var mem: Dictionary = {}          # transient AI memory (not saved)

# ---------------------------------------------------------------- effects
func eff(effect_id: String, arg: String = "") -> float:
	var total: float = 0.0
	for e: Dictionary in effects:
		if e["eff"] == effect_id and (arg == "" or e.get("arg", "") == arg):
			total += float(e["mag"])
	return total

func has_eff(effect_id: String) -> bool:
	for e: Dictionary in effects:
		if e["eff"] == effect_id:
			return true
	return false

func remove_effects_from(src: String) -> void:
	for i: int in range(effects.size() - 1, -1, -1):
		if effects[i].get("src", "") == src:
			effects.remove_at(i)

func add_constant(e: Dictionary, src: String) -> void:
	effects.append({"eff": e["eff"], "arg": e.get("arg", ""), "mag": float(e.get("mag", e.get("min", 1))),
		"left": -1, "src": src, "name": src})

# ---------------------------------------------------------------- stats
func attr(a: String) -> float:
	var v: float = float(attrs.get(a, 50)) + eff("fortify_attribute", a) - eff("drain_attribute", a)
	return maxf(v, 0.0)

func is_creature() -> bool:
	return kind == "creature"

func skill(s: String) -> float:
	var base: float
	if kind == "creature":
		base = float(d.get(Rules.SKILLS[s]["spec"], 30))
	else:
		base = float(skills.get(s, 5))
	return maxf(0.0, base + eff("fortify_skill", s) - eff("drain_skill", s))

func max_hp() -> float:
	return maxf(1.0, base_hp + eff("fortify_health") - eff("drain_health"))

func max_mp() -> float:
	if kind == "creature":
		return float(d.get("mp", 0)) + eff("fortify_magicka")
	return maxf(0.0, Rules.max_magicka(attr("int"), magicka_mult, eff("fortify_max_magicka")) + eff("fortify_magicka"))

func max_fp() -> float:
	if kind == "creature":
		return float(d.get("fp", 200)) + eff("fortify_fatigue")
	return maxf(1.0, Rules.max_fatigue(attr("str"), attr("wil"), attr("agi"), attr("end")) + eff("fortify_fatigue")
		- eff("drain_fatigue"))

func fterm() -> float:
	return Rules.fatigue_term(fp, max_fp())

func carried() -> float:
	var w: float = 0.0
	for it: Item in inv:
		w += it.weight() * it.count
	return maxf(0.0, w + eff("burden") - eff("feather"))

func capacity() -> float:
	return maxf(1.0, Rules.capacity(attr("str")))

func enc_ratio() -> float:
	if kind == "creature":
		return 0.0
	return carried() / capacity()

func weapon() -> Item:
	return equip.get("weapon", null)

func weapon_skill() -> String:
	var w: Item = weapon()
	if w == null:
		return "hand_to_hand"
	return w.d["skill"]

func armor_skill_for(slot: String) -> String:
	var it: Item = equip.get(slot, null)
	if it == null or it.type() != "armor":
		return "unarmored"
	return Rules.armor_weight_class(slot, it.weight())

func armor_rating() -> float:
	if kind == "creature":
		return float(d.get("ar", 0)) + eff("shield")
	var total: float = 0.0
	for slot: String in Rules.ARMOR_SLOTS:
		var w: float = Rules.ARMOR_SLOTS[slot]
		var it: Item = equip.get(slot, null)
		if it != null and it.type() == "armor":
			total += w * Rules.armor_piece_rating(float(it.d["ar"]), skill(armor_skill_for(slot)), it.cond_ratio())
		else:
			total += w * Rules.unarmored_rating(skill("unarmored"))
	return total + eff("shield")

func move_speed() -> float:
	if kind == "creature":
		return Rules.creature_walk_speed(attr("spd")) * (1.75 if aware else 1.0)
	var e: float = enc_ratio()
	if e > 1.0:
		return 0.0
	if sneaking:
		return Rules.sneak_speed(attr("spd"), e)
	if running or (not is_player and aware):
		return Rules.run_speed(attr("spd"), skill("athletics"), e)
	return Rules.walk_speed(attr("spd"), e)

func is_helpless(now: int) -> bool:
	return has_eff("paralyze") or knocked_until > now or fp <= 0.0

func skill_kind(s: String) -> String:
	if majors.has(s):
		return "major"
	if minors.has(s):
		return "minor"
	return "misc"

func resist(elem: String) -> float:
	return eff("resist_" + elem) - eff("weakness_" + elem)

# ---------------------------------------------------------------- inventory
func add_item(it: Item) -> void:
	for o: Item in inv:
		if o.can_stack_with(it):
			o.count += it.count
			return
	inv.append(it)

func find_item(item_id: String) -> Item:
	for it: Item in inv:
		if it.id() == item_id:
			return it
	return null

func count_item(item_id: String) -> int:
	var n: int = 0
	for it: Item in inv:
		if it.id() == item_id:
			n += it.count
	return n

func remove_item(it: Item, n: int = 1) -> Item:
	if it.count > n:
		return it.split(n)
	inv.erase(it)
	for slot: String in equip.keys():
		if equip[slot] == it:
			equip.erase(slot)
			remove_effects_from("item:" + slot)
	return it

func is_equipped(it: Item) -> bool:
	return equip.values().has(it)

func best_tool(tool: String) -> Item:
	var best: Item = null
	for it: Item in inv:
		if it.type() == "tool" and it.d["tool"] == tool:
			if best == null or float(it.d["quality"]) > float(best.d["quality"]):
				best = it
	return best

func equip_item(it: Item) -> String:
	var slot: String = it.slot()
	if slot == "":
		return ""
	if slot == "ring" and equip.has("ring") and not equip.has("ring2"):
		slot = "ring2"
	if slot == "weapon" and it.d.get("two_handed", false):
		unequip("shield")
	if slot == "shield" and equip.has("weapon") and (equip["weapon"] as Item).d.get("two_handed", false):
		unequip("weapon")
	if slot == "light":
		unequip("shield")
		if equip.has("weapon") and (equip["weapon"] as Item).d.get("two_handed", false):
			unequip("weapon")
	if slot == "shield" or (slot == "weapon" and it.d.get("two_handed", false)):
		unequip("light")
	unequip(slot)
	equip[slot] = it
	if not it.ench.is_empty() and it.ench.get("mode", "") == "constant":
		for e: Dictionary in it.ench["effects"]:
			add_constant(e, "item:" + slot)
	return slot

func unequip(slot: String) -> void:
	if equip.has(slot):
		equip.erase(slot)
		remove_effects_from("item:" + slot)

func clamp_stats() -> void:
	hp = minf(hp, max_hp())
	mp = clampf(mp, 0.0, max_mp())
	fp = minf(fp, max_fp())

# ---------------------------------------------------------------- persistence
func to_dict() -> Dictionary:
	var items: Array = []
	var eq: Dictionary = {}
	for i: int in inv.size():
		items.append(inv[i].to_dict())
		for slot: String in equip:
			if equip[slot] == inv[i]:
				eq[slot] = i
	var st: Array = []
	for it: Item in stock:
		st.append(it.to_dict())
	return {"id": id, "name": name, "glyph": glyph, "color": color, "x": x, "y": y, "def_id": def_id, "kind": kind,
		"attrs": attrs, "skills": skills, "progress": progress, "level": level, "base_hp": base_hp, "hp": hp,
		"mp": mp, "fp": fp, "mm": magicka_mult, "inv": items, "equip": eq, "gold": gold, "effects": effects,
		"spells": spells, "powers": powers_used, "diseases": diseases, "race": race, "omen": omen,
		"cls": cls_name, "spec": spec, "majors": majors, "minors": minors, "fav": fav_attrs,
		"lp": level_progress, "au": attr_ups, "pl": pending_levels, "fr": faction_ranks, "frep": faction_rep,
		"rep": reputation, "bounty": bounty, "side": side, "aware": aware, "home": [home.x, home.y],
		"nt": next_tick, "run": running, "sneak": sneaking, "su": summon_until, "td": temp_disp, "stock": st,
		"sd": stock_day, "boss": boss, "qa": quick_attack}

static func from_dict(o: Dictionary) -> Actor:
	var a := Actor.new()
	a.id = int(o["id"]); a.name = o["name"]; a.glyph = o["glyph"]; a.color = o["color"]
	a.x = int(o["x"]); a.y = int(o["y"]); a.def_id = o["def_id"]; a.kind = o["kind"]
	a.is_player = a.kind == "player"
	if a.kind == "creature":
		a.d = DB.creatures.get(a.def_id, {})
	elif a.kind == "npc":
		a.d = DB.npcs.get(a.def_id, {})
	a.attrs = o["attrs"]; a.skills = o["skills"]; a.progress = o["progress"]; a.level = int(o["level"])
	a.base_hp = float(o["base_hp"]); a.hp = float(o["hp"]); a.mp = float(o["mp"]); a.fp = float(o["fp"])
	a.magicka_mult = float(o["mm"])
	for io: Dictionary in o["inv"]:
		a.inv.append(Item.from_dict(io))
	for slot: String in o["equip"]:
		a.equip[slot] = a.inv[int(o["equip"][slot])]
	a.gold = int(o["gold"]); a.effects = o["effects"]; a.spells = o["spells"]; a.powers_used = o["powers"]
	a.diseases = o["diseases"]; a.race = o["race"]; a.omen = o["omen"]; a.cls_name = o["cls"]; a.spec = o["spec"]
	a.majors = o["majors"]; a.minors = o["minors"]; a.fav_attrs = o["fav"]; a.level_progress = int(o["lp"])
	a.attr_ups = o["au"]; a.pending_levels = int(o["pl"]); a.faction_ranks = o["fr"]; a.faction_rep = o["frep"]
	a.reputation = int(o["rep"]); a.bounty = int(o["bounty"]); a.side = o["side"]; a.aware = o["aware"]
	a.home = Vector2i(int(o["home"][0]), int(o["home"][1])); a.next_tick = int(o["nt"])
	a.running = o["run"]; a.sneaking = o["sneak"]; a.summon_until = int(o["su"]); a.temp_disp = float(o["td"])
	for so: Dictionary in o["stock"]:
		a.stock.append(Item.from_dict(so))
	a.stock_day = int(o["sd"]); a.boss = o["boss"]; a.quick_attack = o.get("qa", false)
	return a

func remove_effects_named(effect_id: String) -> void:
	for i: int in range(effects.size() - 1, -1, -1):
		if effects[i]["eff"] == effect_id and int(effects[i]["left"]) >= 0:
			effects.remove_at(i)
