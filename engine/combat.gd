class_name Combat
extends RefCounted
## Melee and ranged attack resolution.

## Describes how an actor attacks right now.
static func profile(a: Actor) -> Dictionary:
	var w: Item = a.weapon()
	if a.kind == "creature":
		var dm: Array = a.d["dmg"]
		return {"skill": "", "val": float(a.d["combat"]) + a.eff("fortify_skill") * 0.0, "min": float(dm[0]),
			"max": float(dm[1]), "speed": float(a.d.get("atk_speed", 1.0)), "weight": 0.0, "weapon": null, "hand": false,
			"reach": 1.0, "ranged": false}
	if w == null:
		return {"skill": "hand_to_hand", "val": a.skill("hand_to_hand"), "min": 0.0, "max": 0.0, "speed": 1.6,
			"weight": 0.0, "weapon": null, "hand": true, "reach": 1.0, "ranged": false}
	var best: Array = w.d["chop"]
	for k: String in ["slash", "thrust"]:
		var r: Array = w.d[k]
		if float(r[1]) + float(r[0]) > float(best[1]) + float(best[0]):
			best = r
	return {"skill": w.d["skill"], "val": a.skill(w.d["skill"]), "min": float(best[0]), "max": float(best[1]),
		"speed": float(w.d["speed"]), "weight": w.weight(), "weapon": w, "hand": false,
		"reach": float(w.d.get("reach", 1.0)), "ranged": w.d.get("ranged", false)}

static func reach_tiles(a: Actor) -> int:
	var w: Item = a.weapon()
	if w != null and not w.d.get("ranged", false) and float(w.d.get("reach", 1.0)) >= 1.5:
		return 2
	return 1

static func to_hit(g: Game, att: Actor, def: Actor, p: Dictionary) -> int:
	var atk: float = Rules.hit_chance(p["val"], att.attr("agi"), att.attr("luc"), att.fterm(), att.eff("fortify_attack"), att.eff("blind"))
	var ev: float = 0.0
	if not def.is_helpless(g.now) and (def.is_player or def.aware):
		ev = Rules.evasion(def.attr("agi"), def.attr("luc"), def.fterm(), def.eff("sanctuary"))
		ev += minf(100.0, Rules.c("fCombatInvisoMult") * def.eff("chameleon"))
		if def.has_eff("invisibility"):
			ev += minf(100.0, Rules.c("fCombatInvisoMult") * 100.0)
	return roundi(atk - ev)

static func melee(g: Game, att: Actor, def: Actor) -> void:
	var p: Dictionary = profile(att)
	if p["ranged"]:
		# bashing with a bow: treat as unarmed
		p = {"skill": "hand_to_hand", "val": att.skill("hand_to_hand"), "min": 0.0, "max": 0.0, "speed": 1.6,
			"weight": 0.0, "weapon": null, "hand": true, "reach": 1.0, "ranged": false}
	var charge: float = 1.0
	if att.is_player:
		charge = 0.0 if att.quick_attack else 1.0
	else:
		charge = g.rng.unit()
	_resolve(g, att, def, p, charge, 0.0)
	g.spend(att, Rules.attack_ticks(p["speed"], charge))

static func shoot(g: Game, att: Actor, tx: int, ty: int) -> bool:
	var p: Dictionary = profile(att)
	var ammo: Item = att.equip.get("ammo", null)
	if ammo == null:
		for it: Item in att.inv:
			if it.type() == "ammo":
				ammo = it
				break
	if not p["ranged"] or ammo == null:
		if att.is_player:
			g.msg("You need a bow and arrows to shoot.")
		return false
	var charge: float = 1.0 if att.is_player and not att.quick_attack else (0.0 if att.is_player else g.rng.unit())
	var path: Array[Vector2i] = g.map.line(att.x, att.y, tx, ty)
	var target: Actor = null
	var end: Vector2i = Vector2i(att.x, att.y)
	for c: Vector2i in path:
		if not g.map.transparent(c.x, c.y) and g.map.actor_at(c.x, c.y) == null:
			break
		end = c
		var a: Actor = g.map.actor_at(c.x, c.y)
		if a != null:
			target = a
			break
	g.fx.append({"type": "bolt", "from": Vector2i(att.x, att.y), "to": end, "color": "e0d0a0", "glyph": "*"})
	var admg: Array = ammo.d["dmg"]
	var bonus: float = g.rng.range_f(float(admg[0]), float(admg[1]))
	var ammo_id: String = ammo.id()
	att.remove_item(ammo, 1)
	if target == null:
		g.pmsg(att, "%s arrow flies wide." % ("Your" if att.is_player else g.The(att) + "'s"))
		if g.rng.chance(0.5):
			g.map.add_item(end.x, end.y, Item.make(ammo_id))
	else:
		var hit: bool = _resolve(g, att, target, p, charge, bonus)
		if not hit and g.rng.chance(0.5):
			g.map.add_item(target.x, target.y, Item.make(ammo_id))
	g.spend(att, Rules.attack_ticks(p["speed"], charge))
	return true

## Returns true on a hit.
static func _resolve(g: Game, att: Actor, def: Actor, p: Dictionary, charge: float, bonus_dmg: float) -> bool:
	var w: Item = p["weapon"]
	att.fp -= Rules.attack_fatigue(att.enc_ratio(), p["weight"], charge)
	if att.has_eff("invisibility"):
		att.remove_effects_named("invisibility")
	var unaware: bool = not def.is_player and not def.aware
	var chance: int = to_hit(g, att, def, p)
	var an: String = g.The(att)
	var dn: String = g.the(def)
	g.provoke(def, att)
	if g.rng.roll100() >= chance:
		if w != null:
			w.condition = maxf(0.0, w.condition - 1.0)
		if att.is_player:
			g.msg("You miss %s." % dn, "909090")
		else:
			g.pmsg(att, "%s misses %s." % [an, dn], "909090")
		return false
	# block
	var shield: Item = def.equip.get("shield", null)
	if shield != null and shield.type() == "armor" and not def.is_helpless(g.now) and not unaware:
		var bc: int = Rules.block_chance(def.skill("block"), def.attr("agi"), def.attr("luc"), def.fterm(),
			p["val"], att.attr("agi"), att.attr("luc"), att.fterm())
		if g.rng.roll100() < bc:
			var raw: float = Rules.weapon_damage(p["min"], p["max"], charge) * Rules.strength_mult(att.attr("str"))
			shield.condition = maxf(0.0, shield.condition - raw)
			def.fp -= Rules.block_fatigue(def.enc_ratio(), p["weight"])
			g.pmsg(def, "%s block%s %s attack." % [g.The(def), "" if def.is_player else "s", ("your" if att.is_player else an + "'s")], "a0c0ff")
			Progression.use_skill(g, def, "block", "block")
			return false
	if p["skill"] != "":
		Progression.use_skill(g, att, p["skill"], "hit")
	var crit: bool = att.is_player and unaware and att.sneaking
	# hand to hand: fatigue damage, health only against the helpless
	if p["hand"]:
		var hd: float = Rules.hand_damage(p["val"], charge)
		if crit:
			hd *= Rules.c("fCombatCriticalStrikeMult")
		if def.is_helpless(g.now):
			var hh: float = hd * Rules.c("fHandtoHandHealthPer")
			g.pmsg(def, "%s pummel%s %s for %d." % [an, "" if att.is_player else "s", dn, int(hh)], "ff9060" if def.is_player else "e0e0e0")
			g.hurt(def, hh, att)
		else:
			def.fp -= hd
			g.pmsg(def, "%s strike%s %s (%d fatigue)." % [an, "" if att.is_player else "s", dn, int(hd)], "ff9060" if def.is_player else "e0e0e0")
			if def.fp <= 0.0:
				g.pmsg(def, "%s collapse%s, exhausted!" % [g.The(def), "" if def.is_player else "s"], "ffff60")
		return true
	var dmg: float = Rules.weapon_damage(p["min"], p["max"], charge) + bonus_dmg
	if w != null:
		dmg *= w.cond_ratio()
	if att.kind != "creature":
		dmg *= Rules.strength_mult(att.attr("str"))
	if crit:
		dmg *= Rules.c("fCombatCriticalStrikeMult")
		g.msg("Sneak attack!", "ffff40")
	if def.is_helpless(g.now):
		dmg *= Rules.c("fCombatKODamageMult")
	var pre_armor: float = dmg
	if w != null:
		w.condition = maxf(0.0, w.condition - maxf(1.0, Rules.c("fWeaponDamageMult") * dmg))
		if w.condition <= 0.0 and att.is_player:
			g.msg("Your %s is broken!" % w.name(), "ff6060")
	# armour
	var slot: String = _hit_slot(g, def)
	var reduced: float = maxf(1.0, Rules.armor_reduce(dmg, def.armor_rating()))
	if def.kind != "creature":
		var piece: Item = def.equip.get(slot, null)
		if piece != null and piece.type() == "armor":
			piece.condition = maxf(0.0, piece.condition - maxf(1.0, floorf(dmg - reduced)))
		Progression.use_skill(g, def, def.armor_skill_for(slot), "hit_taken")
	dmg = reduced
	var col: String = "ff7050" if def.is_player else "e8e8e8"
	if att.is_player:
		g.msg("You hit %s for %d." % [dn, int(dmg)], col)
	else:
		g.pmsg(def, "%s hits %s for %d." % [an, dn, int(dmg)], col)
	g.hurt(def, dmg, att)
	if def.dead:
		return true
	if Rules.knockdown(pre_armor, def.attr("agi"), def.fterm(), g.rng.roll100()):
		def.knocked_until = g.now + Rules.secs(1.5)
		def.next_tick = maxi(def.next_tick, def.knocked_until)
		g.pmsg(def, "%s %s knocked down!" % [g.The(def), "are" if def.is_player else "is"], "ffff60")
	# on-strike enchantment / natural venom / disease
	if w != null and not w.ench.is_empty() and w.ench.get("mode", "") == "strike":
		var cost: float = Rules.enchant_cast_cost(float(w.ench.get("cost", 1)), att.skill("enchant"))
		if w.charge >= cost:
			w.charge -= cost
			var effs: Array = []
			for e: Dictionary in w.ench["effects"]:
				var c: Dictionary = e.duplicate()
				c["range"] = "touch"
				effs.append(c)
			Magic.apply_effects(g, att, def, effs, w.name())
			Progression.use_skill(g, att, "enchant", "cast_strike")
	if att.d.has("onhit") and g.rng.roll100() < int(att.d.get("onhit_chance", 25)):
		Magic.apply_effects(g, att, def, [att.d["onhit"]], att.name)
	if att.d.has("disease") and def.is_player:
		var ch: float = Rules.c("fDiseaseXferChance") * (1.0 - def.eff("resist_disease") / 100.0)
		if g.rng.unit() * 100.0 < ch:
			Magic.contract(g, def, att.d["disease"])
	return true

static func _hit_slot(g: Game, def: Actor) -> String:
	var r: float = g.rng.unit()
	var acc: float = 0.0
	var slot: String = "cuirass"
	for s: String in Rules.ARMOR_SLOTS:
		acc += float(Rules.ARMOR_SLOTS[s])
		if r < acc:
			slot = s
			break
	if slot == "shield" and not def.equip.has("shield"):
		slot = "cuirass" if g.rng.chance(0.5) else "pauldrons"
	return slot
