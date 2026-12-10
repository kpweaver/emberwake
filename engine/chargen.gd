class_name CharGen
extends RefCounted
## Builds actors: the player from a character build, NPCs and creatures from data.

static func class_def(build_cls: Variant) -> Dictionary:
	if build_cls is Dictionary:
		return build_cls
	return DB.classes[str(build_cls)]

static func base_skills(race: Dictionary, cls: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for s: String in Rules.SKILL_IDS:
		var v: int = 5
		if (cls["major"] as Array).has(s):
			v = 30
		elif (cls["minor"] as Array).has(s):
			v = 15
		if Rules.SKILLS[s]["spec"] == cls["spec"]:
			v += 5
		v += int(race["skills"].get(s, 0))
		out[s] = v
	return out

static func make_player(g: Game, build: Dictionary) -> Actor:
	var a := Actor.new()
	a.id = g.next_id
	g.next_id += 1
	a.kind = "player"
	a.is_player = true
	a.side = "player"
	a.name = build.get("name", "Nameless")
	a.glyph = "@"
	a.color = "ffffff"
	var race: Dictionary = DB.races[build["race"]]
	var cls: Dictionary = class_def(build["cls"])
	a.race = build["race"]
	a.omen = build["omen"]
	a.cls_name = cls["name"]
	a.spec = cls["spec"]
	a.majors = (cls["major"] as Array).duplicate()
	a.minors = (cls["minor"] as Array).duplicate()
	a.fav_attrs = (cls["fav"] as Array).duplicate()
	for at: String in Rules.ATTRS:
		a.attrs[at] = int(race["attrs"][at]) + (10 if a.fav_attrs.has(at) else 0)
	a.skills = base_skills(race, cls)
	a.magicka_mult = Rules.c("fPCbaseMagickaMult")
	for e: Dictionary in race["abilities"]:
		a.add_constant(e, "ability")
	for e: Dictionary in DB.omens[a.omen]["abilities"]:
		a.add_constant(e, "ability")
	for p: String in race["powers"] + DB.omens[a.omen]["powers"]:
		a.spells.append(p)
	for sch: String in Rules.SCHOOLS:
		if a.majors.has(sch) or a.minors.has(sch):
			var sid: String = DB.meta["starter_spells"][sch]
			if not a.spells.has(sid):
				a.spells.append(sid)
	for sid: String in cls.get("spells", []):
		if not a.spells.has(sid):
			a.spells.append(sid)
	a.base_hp = Rules.start_health(a.attr("str"), a.attr("end"))
	a.hp = a.max_hp()
	a.mp = a.max_mp()
	a.fp = a.max_fp()
	a.gold = int(DB.meta["start_gold"])
	a.running = false
	for spec: String in cls.get("gear", []) + DB.meta["start_items"]:
		_give(a, spec, true)
	a.add_item(Item.make("writ_of_release"))
	return a

static func _give(a: Actor, spec: String, auto_equip: bool) -> void:
	var parts: PackedStringArray = spec.split(":")
	var n: int = int(parts[1]) if parts.size() > 1 else 1
	var it: Item = Item.make(parts[0], n)
	a.add_item(it)
	if auto_equip and it.slot() != "" and not a.equip.has(it.slot()) and a.inv.has(it):
		if it.slot() == "shield" and a.equip.has("weapon") and (a.equip["weapon"] as Item).d.get("two_handed", false):
			return
		if it.slot() == "light":
			return
		a.equip_item(it)

static func make_npc(g: Game, d: Dictionary) -> Actor:
	var a := Actor.new()
	a.kind = "npc"
	a.d = d
	a.def_id = d["id"]
	a.name = d["name"]
	a.glyph = d.get("glyph", "@")
	a.color = d.get("color", "d0c0a0")
	a.level = int(d["level"])
	a.race = d["race"]
	var race: Dictionary = DB.races[d["race"]]
	var cls: Dictionary = DB.classes[d["cls"]]
	a.cls_name = cls["name"]
	a.spec = cls["spec"]
	a.majors = cls["major"]
	a.minors = cls["minor"]
	var lv: int = a.level - 1
	for at: String in Rules.ATTRS:
		var v: float = float(race["attrs"][at])
		if (cls["fav"] as Array).has(at):
			v += 10.0 + lv * 2.0
		elif at != "luc":
			v += lv * 0.6
		a.attrs[at] = mini(100, int(v))
	var sk: Dictionary = base_skills(race, cls)
	for s: String in sk:
		var growth: float = 0.3
		if a.majors.has(s):
			growth = 2.5
		elif a.minors.has(s):
			growth = 1.5
		sk[s] = mini(100, int(float(sk[s]) + lv * growth))
	for s: String in d.get("trains", []):
		sk[s] = maxi(int(sk[s]), mini(100, 40 + a.level * 4))
	if d.has("skills"):
		for s: String in d["skills"]:
			sk[s] = int(d["skills"][s])
	a.skills = sk
	a.magicka_mult = Rules.c("fNPCbaseMagickaMult")
	for e: Dictionary in race["abilities"]:
		a.add_constant(e, "ability")
	a.base_hp = Rules.start_health(a.attr("str"), a.attr("end")) + lv * Rules.health_per_level(a.attr("end"))
	a.hp = a.max_hp()
	a.mp = a.max_mp()
	a.fp = a.max_fp()
	a.gold = int(d.get("gold", 0))
	if d.get("hostile", false):
		a.gold = 0
	a.side = "hostile" if d.get("hostile", false) else "neutral"
	a.spells = (d.get("spells", []) as Array).duplicate()
	for spec: String in d.get("gear", []):
		_give(a, spec, true)
	return a

static func make_creature(_g: Game, d: Dictionary) -> Actor:
	var a := Actor.new()
	a.kind = "creature"
	a.d = d
	a.def_id = d["id"]
	a.name = d["name"]
	a.glyph = d["glyph"]
	a.color = d["color"]
	a.level = int(d["level"])
	for at: String in Rules.ATTRS:
		a.attrs[at] = 50
	a.attrs["spd"] = int(d.get("spd", 40))
	for at: String in d.get("attrs", {}):
		a.attrs[at] = int(d["attrs"][at])
	for e: Dictionary in d.get("abilities", []):
		a.add_constant(e, "ability")
	a.base_hp = float(d["hp"])
	a.hp = a.base_hp
	a.mp = float(d.get("mp", 0))
	a.fp = float(d.get("fp", 200))
	a.side = "hostile"
	a.spells = (d.get("spells", []) as Array).duplicate()
	return a
