class_name Magic
extends RefCounted
## Spellcasting and magic effect resolution.

static func spell_chance(a: Actor, sp: Dictionary) -> float:
	if sp.get("power", false):
		return 100.0
	if a.has_eff("silence"):
		return 0.0
	var skill: float = a.skill(sp["school"]) if a.kind != "creature" else float(a.d["magic"])
	return clampf(Rules.spell_chance(skill, a.attr("wil"), a.attr("luc"), float(sp["cost"]), a.eff("sound"), a.fterm()), 0.0, 100.0)

static func spell_needs_target(sp_effects: Array) -> String:
	var r: String = "self"
	for e: Dictionary in sp_effects:
		var er: String = e.get("range", "self")
		if er == "target":
			return "target"
		if er == "touch":
			r = "touch"
	return r

## Cast a known spell. Returns false if it could not even be attempted.
static func cast(g: Game, a: Actor, spell_id: String, tx: int, ty: int) -> bool:
	var sp: Dictionary = DB.spells[spell_id]
	var is_power: bool = sp.get("power", false)
	if is_power:
		if int(a.powers_used.get(spell_id, 0)) > g.now:
			if a.is_player:
				g.msg("You have already used %s today." % sp["name"])
			return false
	elif a.mp < float(sp["cost"]):
		if a.is_player:
			g.msg("You do not have enough magicka to cast %s." % sp["name"], "8080ff")
		return false
	g.spend(a, Rules.secs(Rules.c("aCastSeconds")))
	if a.has_eff("invisibility"):
		a.remove_effects_named("invisibility")
	if is_power:
		a.powers_used[spell_id] = g.now + int(86400.0 / Rules.c("fTimeScale") * Rules.TPS)
	else:
		a.mp -= float(sp["cost"])
		if g.rng.unit() * 100.0 >= spell_chance(a, sp):
			g.pmsg(a, "%s spell fizzles." % ("Your" if a.is_player else g.The(a) + "'s"), "8080c0")
			return true
		Progression.use_skill(g, a, sp["school"], "cast")
	g.pmsg(a, "%s cast%s %s." % [g.The(a), "" if a.is_player else "s", sp["name"]], "a0a0ff")
	deliver(g, a, sp["effects"], tx, ty, sp["name"])
	return true

## Deliver a bundle of effects from a caster toward a point.
static func deliver(g: Game, a: Actor, effects: Array, tx: int, ty: int, src: String) -> void:
	var self_effs: Array = []
	var touch_effs: Array = []
	var target_effs: Array = []
	var area: float = 0.0
	for e: Dictionary in effects:
		match str(e.get("range", "self")):
			"touch": touch_effs.append(e)
			"target":
				target_effs.append(e)
				area = maxf(area, float(e.get("area", 0)))
			_: self_effs.append(e)
	if not self_effs.is_empty():
		apply_effects(g, a, a, self_effs, src, a.x, a.y)
	if not touch_effs.is_empty():
		var t: Actor = g.map.actor_at(tx, ty)
		if maxi(absi(tx - a.x), absi(ty - a.y)) > 1:
			t = null
		apply_effects(g, a, t, touch_effs, src, tx, ty)
	if not target_effs.is_empty():
		var end := Vector2i(a.x, a.y)
		var hit: Actor = null
		for c: Vector2i in g.map.line(a.x, a.y, tx, ty):
			if not g.map.transparent(c.x, c.y) and g.map.actor_at(c.x, c.y) == null and g.map.get_t(c.x, c.y) != GameMap.T.DOOR:
				break
			end = c
			hit = g.map.actor_at(c.x, c.y)
			if hit != null or g.map.get_t(c.x, c.y) == GameMap.T.DOOR:
				break
		var fxc: String = DB.effects[target_effs[0]["eff"]].get("fx", "c0c0ff")
		g.fx.append({"type": "bolt", "from": Vector2i(a.x, a.y), "to": end, "color": fxc, "glyph": "*"})
		if area > 0.0:
			var rad: int = maxi(1, ceili(area / Rules.c("aFeetPerTile")))
			g.fx.append({"type": "burst", "at": end, "radius": rad, "color": fxc})
			for o: Actor in g.map.actors.duplicate():
				if not o.dead and maxi(absi(o.x - end.x), absi(o.y - end.y)) <= rad and g.map.los(end.x, end.y, o.x, o.y):
					apply_effects(g, a, o, target_effs, src, end.x, end.y)
		else:
			apply_effects(g, a, hit, target_effs, src, end.x, end.y)

static func apply_effects(g: Game, caster: Actor, target: Actor, effects: Array, src: String, px: int = -1, py: int = -1) -> void:
	for e: Dictionary in effects:
		apply_effect(g, caster, target, e, src, px, py)

static func apply_effect(g: Game, caster: Actor, target: Actor, e: Dictionary, src: String, px: int, py: int) -> void:
	var ed: Dictionary = DB.effects[e["eff"]]
	var eid: String = e["eff"]
	var mn: float = float(e.get("min", e.get("mag", 1)))
	var mx: float = float(e.get("max", e.get("mag", mn)))
	var mag: float = g.rng.range_f(mn, mx) if mx > mn else mn
	var dur: int = maxi(1, int(e.get("dur", 1)))
	# world-targeted specials
	match eid:
		"open":
			_open(g, caster, px, py, mag)
			return
		"lock":
			var f: Dictionary = g.map.feature_at(px, py)
			if f.has("lock"):
				f["lock"] = maxi(int(f["lock"]), int(mag))
				g.msg("The lock clicks shut.")
			return
		"summon":
			_summon(g, caster, str(e["arg"]), dur)
			return
		"bound_weapon":
			_bind_weapon(g, caster, str(e["arg"]), dur, src)
			return
		"anchor":
			g.anchor = {"map": g.map.id, "x": caster.x, "y": caster.y}
			g.msg("You fix an anchor to this place.", "a0a0ff")
			return
		"return":
			if g.anchor.is_empty():
				g.msg("You have set no anchor.")
			elif caster.is_player:
				g.travel(str(g.anchor["map"]), "", Vector2i(int(g.anchor["x"]), int(g.anchor["y"])))
			return
	if target == null or target.dead:
		return
	var harmful: bool = ed.get("harmful", false)
	if harmful and caster != null and caster != target:
		g.provoke(target, caster)
	if ed.has("resist"):
		var r: float = target.resist(ed["resist"])
		if ed["resist"] != "magicka" and ed["resist"] != "poison":
			r += 0.0
		if not ed.get("no_mag", false):
			mag = Rules.resisted(mag, r, 0.0)
		elif g.rng.unit() * 100.0 < r:
			g.pmsg(target, "%s resist%s the %s." % [g.The(target), "" if target.is_player else "s", ed["name"]])
			return
		if mag <= 0.0 and not ed.get("no_mag", false):
			g.pmsg(target, "%s resist%s the %s." % [g.The(target), "" if target.is_player else "s", ed["name"]])
			return
	match eid:
		"cure_disease":
			if not target.diseases.is_empty():
				for dz: String in target.diseases:
					target.remove_effects_from("disease:" + dz)
				target.diseases.clear()
				g.pmsg(target, "%s cured of disease." % ("You are" if target.is_player else g.The(target) + " is"), "80ff80")
			return
		"cure_poison":
			target.remove_effects_named("poison")
			g.pmsg(target, "The poison is purged.", "80ff80")
			return
		"dispel":
			for i: int in range(target.effects.size() - 1, -1, -1):
				if int(target.effects[i]["left"]) >= 0 and g.rng.unit() * 100.0 < mag:
					target.effects.remove_at(i)
			g.pmsg(target, "Magic unravels around %s." % g.the(target), "a0a0ff")
			return
	if ed.get("mind", false):
		if eid == "turn_undead" and not target.d.get("undead", false):
			return
		if mag < float(target.level) * 2.0:
			g.pmsg(target, "%s shrug%s off the %s." % [g.The(target), "" if target.is_player else "s", ed["name"]])
			return
	var inst: Dictionary = {"eff": eid, "arg": e.get("arg", ""), "mag": mag, "left": dur, "src": src, "name": src,
		"by": caster.id if caster != null else 0}
	if ed["kind"] == "tick":
		_tick_one(g, target, inst, ed)
		inst["left"] = dur - 1
		if dur - 1 <= 0 or target.dead:
			return
	else:
		if target.is_player or g.map.is_visible(target.x, target.y):
			if harmful:
				g.msg("%s %s afflicted: %s." % [g.The(target), "are" if target.is_player else "is", DB.effect_label({"eff": eid, "arg": inst["arg"], "mag": int(mag), "dur": dur})], "ff80c0" if target.is_player else "c0a0ff")
	target.effects.append(inst)
	target.clamp_stats()
	if eid == "calm" and target.side == "hostile":
		target.aware = false
	if eid == "frenzy" and target.side == "neutral":
		target.side = "hostile"
		target.mem["frenzied"] = true

static func _tick_one(g: Game, target: Actor, inst: Dictionary, ed: Dictionary) -> void:
	var mag: float = float(inst["mag"])
	var by: Actor = null
	if int(inst.get("by", 0)) != 0:
		for o: Actor in g.map.actors:
			if o.id == int(inst["by"]):
				by = o
				break
	match str(ed["stat"]):
		"hp":
			if int(ed["sign"]) > 0:
				target.hp = minf(target.max_hp(), target.hp + mag)
			else:
				if target.is_player or g.map.is_visible(target.x, target.y):
					g.msg("%s take%s %d %s." % [g.The(target), "" if target.is_player else "s", int(mag), str(ed["name"]).to_lower()],
						"ff7050" if target.is_player else "e0c0ff")
				if ed.get("absorb", false) and by != null:
					by.hp = minf(by.max_hp(), by.hp + mag)
				g.hurt(target, mag, by)
		"fp":
			target.fp = minf(target.max_fp(), target.fp + mag * int(ed["sign"]))
		"mp":
			target.mp = clampf(target.mp + mag * int(ed["sign"]), 0.0, target.max_mp())

## Called once per simulated second for every actor.
static func tick_effects(g: Game, a: Actor) -> void:
	var expired_bound: bool = false
	for i: int in range(a.effects.size() - 1, -1, -1):
		if i >= a.effects.size():
			continue
		var inst: Dictionary = a.effects[i]
		if int(inst["left"]) < 0:
			continue
		var ed: Dictionary = DB.effects[inst["eff"]]
		if ed["kind"] == "tick":
			_tick_one(g, a, inst, ed)
			if a.dead:
				return
		inst["left"] = int(inst["left"]) - 1
		if int(inst["left"]) <= 0:
			if inst["eff"] == "bound_item":
				expired_bound = true
			a.effects.erase(inst)
			if a.is_player and ed["kind"] != "tick":
				g.msg("%s wears off." % ed["name"], "8080a0")
	if expired_bound:
		_unbind(g, a)
	a.clamp_stats()

static func expire_all_timed(g: Game, a: Actor) -> void:
	var had_bound: bool = false
	for i: int in range(a.effects.size() - 1, -1, -1):
		if int(a.effects[i]["left"]) >= 0:
			if a.effects[i]["eff"] == "bound_item":
				had_bound = true
			a.effects.remove_at(i)
	if had_bound:
		_unbind(g, a)
	a.clamp_stats()

static func _open(g: Game, caster: Actor, px: int, py: int, mag: float) -> void:
	var f: Dictionary = g.map.feature_at(px, py)
	if f.is_empty() or int(f.get("lock", 0)) <= 0:
		if caster.is_player:
			g.msg("There is no lock there.")
		return
	if int(f["lock"]) <= int(mag):
		f["lock"] = 0
		g.msg("The lock springs open.", "ffff80")
	else:
		g.msg("The lock resists the spell (lock %d)." % int(f["lock"]))

static func _summon(g: Game, caster: Actor, cid: String, dur: int) -> void:
	var p: Vector2i = g.map.free_near(caster.x, caster.y, 2)
	if p.x < 0:
		return
	var s: Actor = g.spawn(cid, g.map, p.x, p.y)
	s.side = "ally" if (caster.is_player or caster.side == "ally") else caster.side
	s.aware = true
	s.summon_until = g.now + dur * Rules.TPS
	g.pmsg(s, "%s appears." % g.The(s).replace("the ", "A "), "a0a0ff")

static func _bind_weapon(g: Game, caster: Actor, item_id: String, dur: int, src: String) -> void:
	_unbind(g, caster)
	var it: Item = Item.make(item_id)
	caster.inv.append(it)
	caster.mem["prev_weapon"] = caster.weapon()
	caster.equip_item(it)
	caster.effects.append({"eff": "bound_item", "arg": item_id, "mag": 1.0, "left": dur, "src": src, "name": src})
	g.pmsg(caster, "A %s forms in %s hand." % [it.name(), "your" if caster.is_player else "its"], "80ffe0")

static func _unbind(g: Game, a: Actor) -> void:
	for it: Item in a.inv.duplicate():
		if it.d.get("bound", false):
			a.remove_item(it, it.count)
			g.pmsg(a, "The %s dissolves." % it.name(), "80ffe0")
	a.remove_effects_named("bound_item")
	var prev: Variant = a.mem.get("prev_weapon", null)
	if prev != null and a.inv.has(prev) and a.weapon() == null:
		a.equip_item(prev)
	a.mem.erase("prev_weapon")

static func contract(g: Game, a: Actor, disease_id: String) -> void:
	if a.diseases.has(disease_id):
		return
	var dz: Dictionary = DB.tables["diseases"][disease_id]
	a.diseases.append(disease_id)
	for e: Dictionary in dz["effects"]:
		a.add_constant(e, "disease:" + disease_id)
	g.pmsg(a, "You have contracted %s." % dz["name"], "c0ff40")

## Effects the actor understands well enough to use in spellmaking/enchanting.
static func known_effects(a: Actor) -> Array:
	var out: Array = []
	for sid: String in a.spells:
		var sp: Dictionary = DB.spells[sid]
		if sp.get("power", false):
			continue
		for e: Dictionary in sp["effects"]:
			var key: String = str(e["eff"]) + "|" + str(e.get("arg", ""))
			if not out.has(key):
				out.append(key)
	return out
