class_name Crafting
extends RefCounted
## Alchemy, repair, spellmaking, enchanting and soul capture.

static func visible_effects(a: Actor, ing: Item) -> Array:
	var n: int = Rules.visible_ingredient_effects(a.skill("alchemy"))
	var out: Array = []
	for i: int in mini(n, (ing.d["effects"] as Array).size()):
		out.append(ing.d["effects"][i])
	return out

static func eat(g: Game, ing: Item) -> void:
	var p: Actor = g.player
	var e: Dictionary = ing.d["effects"][0]
	var x: float = (p.skill("alchemy") + 0.2 * p.attr("int") + 0.1 * p.attr("luc")) * p.fterm()
	g.msg("You eat the %s." % ing.name())
	p.remove_item(ing, 1)
	if g.rng.roll100() > int(x):
		g.msg("You learn nothing from it.")
		return
	var ed: Dictionary = DB.effects[e["eff"]]
	var mag: float = maxf(1.0, roundf(x / 10.0 / maxf(float(ed["cost"]), 0.5)))
	Magic.apply_effects(g, null, p, [{"eff": e["eff"], "arg": e.get("arg", ""), "mag": mag, "dur": 5}], ing.name())
	Progression.use_skill(g, p, "alchemy", "eat")

## Effects shared by two or more of the chosen ingredients.
static func shared_effects(ings: Array) -> Array:
	var counts: Dictionary = {}
	var order: Array = []
	for ing: Item in ings:
		var seen: Array = []
		for e: Dictionary in ing.d["effects"]:
			var key: String = str(e["eff"]) + "|" + str(e.get("arg", ""))
			if seen.has(key):
				continue
			seen.append(key)
			counts[key] = int(counts.get(key, 0)) + 1
			if not order.has(key):
				order.append(key)
	var out: Array = []
	for key: String in order:
		if int(counts[key]) >= 2:
			out.append(key)
	return out

static func brew(g: Game, ings: Array) -> Item:
	var p: Actor = g.player
	var mortar: Item = null
	for it: Item in p.inv:
		if it.type() == "apparatus" and (mortar == null or float(it.d["quality"]) > float(mortar.d["quality"])):
			mortar = it
	if mortar == null:
		g.msg("You need a mortar and pestle.")
		return null
	if ings.size() < 2:
		g.msg("Choose at least two ingredients.")
		return null
	var shared: Array = shared_effects(ings)
	g.spend(p, Rules.secs(10.0))
	for ing: Item in ings:
		p.remove_item(ing, 1)
	var factor: float = Rules.alchemy_factor(p.skill("alchemy"), p.attr("int"), p.attr("luc"))
	if shared.is_empty() or g.rng.roll100() > int(factor):
		g.msg("Your brew comes to nothing.", "ff8060")
		return null
	var q: float = float(mortar.d["quality"])
	var effs: Array = []
	var names: Array = []
	for key: String in shared:
		var parts: PackedStringArray = key.split("|")
		var ed: Dictionary = DB.effects[parts[0]]
		var e: Dictionary = {"eff": parts[0], "arg": parts[1],
			"mag": Rules.potion_magnitude(factor, q, float(ed["cost"])),
			"dur": Rules.potion_duration(factor, q, float(ed["cost"]))}
		if ed.get("no_mag", false):
			e["mag"] = 1
		if ed.get("no_dur", false):
			e["dur"] = 1
		effs.append(e)
		names.append(ed["name"])
	g.custom_n += 1
	var def: Dictionary = {"id": "custom_potion_%d" % g.custom_n, "name": "draught of %s" % str(names[0]).to_lower(),
		"type": "potion", "effects": effs, "weight": 0.5, "value": Rules.potion_value(factor, q), "color": "ff80ff"}
	var pot: Item = Item.make_custom(def)
	p.inv.append(pot)
	g.msg("You brew a %s." % pot.name(), "80ff80")
	Progression.use_skill(g, p, "alchemy", "brew")
	return pot

static func repair(g: Game, hammer: Item, target: Item) -> void:
	var p: Actor = g.player
	if not target.d.has("health") or target.condition >= float(target.d["health"]):
		g.msg("That does not need repair.")
		return
	g.spend(p, Rules.secs(3.0))
	var x: float = Rules.repair_roll_target(p.skill("armorer"), p.attr("str"), p.attr("luc"), p.fterm())
	var roll: int = g.rng.roll100()
	hammer.condition -= 1.0
	if roll <= int(x):
		var amt: int = Rules.repair_amount(float(hammer.d["quality"]), roll)
		target.condition = minf(float(target.d["health"]), target.condition + amt)
		g.msg("You repair the %s (%d/%d)." % [target.name(), int(target.condition), int(target.d["health"])], "80ff80")
		Progression.use_skill(g, p, "armorer", "repair")
	else:
		g.msg("You fail to repair the %s." % target.name())
	if hammer.condition <= 0.0:
		p.remove_item(hammer, 1)
		g.msg("Your %s wears out." % hammer.name())

static func npc_repair_cost(g: Game, npc: Actor, target: Item) -> int:
	var missing: float = 1.0 - target.cond_ratio()
	return Social.price(g, npc, maxf(1.0, float(target.d.get("value", 1)) * missing * Rules.c("fRepairMult")), true)

static func npc_repair(g: Game, npc: Actor, target: Item) -> bool:
	var cost: int = npc_repair_cost(g, npc, target)
	if g.player.gold < cost:
		g.msg("That repair costs %d gold." % cost)
		return false
	g.player.gold -= cost
	target.condition = float(target.d["health"])
	g.msg("%s repairs your %s for %d gold." % [g.The(npc), target.name(), cost], "80ff80")
	return true

# ---------------------------------------------------------------- spellmaking
## effects: [{eff,arg,min,max,dur,area,range}]. Cost uses the spellmaker rule (1 + duration).
static func custom_spell_cost(effects: Array) -> int:
	var total: float = 0.0
	for e: Dictionary in effects:
		var ed: Dictionary = DB.effects[e["eff"]]
		var c: float = Rules.effect_cost(float(ed["cost"]), float(e.get("min", 1)), float(e.get("max", 1)),
			1.0 + float(e.get("dur", 1)) if not ed.get("no_dur", false) else 1.0, float(e.get("area", 1)), false,
			not ed.get("no_mag", false), true)
		total += maxf(1.0, c)
		if e.get("range", "self") == "target":
			total *= 1.5
	return maxi(1, int(total))

static func make_spell(g: Game, npc: Actor, name: String, effects: Array) -> bool:
	var p: Actor = g.player
	var cost: int = custom_spell_cost(effects)
	var gold: int = Social.price(g, npc, maxf(1.0, Rules.spellmaking_price(cost)), true)
	if p.gold < gold:
		g.msg("That spell would cost %d gold to devise." % gold)
		return false
	p.gold -= gold
	g.custom_n += 1
	var sid: String = "custom_spell_%d" % g.custom_n
	var sp: Dictionary = {"id": sid, "name": name, "effects": effects, "cost": cost, "custom": true}
	DB.finalize_spell(sp)
	DB.spells[sid] = sp
	p.spells.append(sid)
	g.msg("You learn your new spell, %s (cost %d)." % [name, cost], "a0a0ff")
	return true

# ---------------------------------------------------------------- enchanting
static func enchant_points(effects: Array, constant: bool) -> float:
	var total: float = 0.0
	for e: Dictionary in effects:
		var ed: Dictionary = DB.effects[e["eff"]]
		var mn: float = maxf(1.0, float(e.get("min", 1))) if not ed.get("no_mag", false) else 1.0
		var mx: float = maxf(1.0, float(e.get("max", mn))) if not ed.get("no_mag", false) else 1.0
		var dur: float = Rules.c("fEnchantmentConstantDurationMult") if constant else maxf(1.0, float(e.get("dur", 1)))
		if ed.get("no_dur", false):
			dur = 1.0
		total += ((mn + mx) * dur + maxf(1.0, float(e.get("area", 1)))) * float(ed["cost"]) * 0.5 * 0.05
		total = maxf(total, 1.0)
		if e.get("range", "self") == "target":
			total *= 1.5
	return total

static func capacity(it: Item) -> float:
	return float(it.d.get("ench_cap", 0)) * 10.0 * Rules.c("fEnchantmentMult") * 10.0

## mode: strike | use | constant. by_npc: pay instead of rolling.
static func enchant(g: Game, it: Item, gem: Item, mode: String, effects: Array, npc: Actor = null) -> bool:
	var p: Actor = g.player
	if not it.ench.is_empty():
		g.msg("That item is already enchanted.")
		return false
	if gem == null or gem.soul <= 0:
		g.msg("You need a filled soul shard.")
		return false
	var constant: bool = mode == "constant"
	if constant and gem.soul < int(Rules.c("iSoulAmountForConstantEffect")):
		g.msg("Only the greatest souls (400+) can sustain a constant effect.")
		return false
	var pts: float = enchant_points(effects, constant)
	if pts > capacity(it):
		g.msg("The %s cannot hold that much magic (%d of %d)." % [it.name(), int(pts), int(capacity(it))])
		return false
	if npc != null:
		var gold: int = Social.price(g, npc, pts * Rules.c("fEnchantmentValueMult") * 0.1, true)
		if p.gold < gold:
			g.msg("The enchanter asks %d gold." % gold)
			return false
		p.gold -= gold
	else:
		g.spend(p, Rules.secs(30.0))
		var ch: float = Rules.enchant_chance(p.skill("enchant"), p.attr("int"), p.attr("luc"), pts, constant) * p.fterm()
		if g.rng.roll100() >= int(ch):
			p.remove_item(gem, 1)
			g.msg("The enchantment fails and the soul is lost (%d%% chance)." % clampi(int(ch), 0, 100), "ff8060")
			return false
		Progression.use_skill(g, p, "enchant", "create")
	var was_equipped: bool = p.is_equipped(it)
	if was_equipped:
		for slot: String in p.equip.keys():
			if p.equip[slot] == it:
				p.unequip(slot)
	var single: Item = it
	if it.count > 1:
		single = it.split(1)
		p.inv.append(single)
	var effs: Array = []
	for e: Dictionary in effects:
		var c: Dictionary = e.duplicate()
		if constant:
			c["mag"] = c.get("min", 1)
		effs.append(c)
	single.ench = {"mode": mode, "effects": effs, "cost": maxi(1, int(pts)), "max_charge": gem.soul, "points": pts}
	single.charge = gem.soul
	p.remove_item(gem, 1)
	if was_equipped:
		p.equip_item(single)
	g.msg("The %s hums with bound magic." % single.name(), "a0e0ff")
	return true

static func recharge(g: Game, gem: Item, it: Item) -> void:
	var p: Actor = g.player
	if it.ench.is_empty() or not it.ench.has("max_charge"):
		g.msg("That item holds no charge.")
		return
	var x: float = (p.skill("enchant") + 0.25 * p.attr("int") + 0.125 * p.attr("luc")) * p.fterm()
	g.spend(p, Rules.secs(3.0))
	if g.rng.roll100() < int(x):
		it.charge = minf(float(it.ench["max_charge"]), it.charge + gem.soul * clampf(x / 100.0, 0.25, 1.0))
		g.msg("You recharge the %s." % it.name(), "a0e0ff")
		Progression.use_skill(g, p, "enchant", "recharge")
	else:
		g.msg("The soul slips away, wasted.")
	p.remove_item(gem, 1)

static func capture_soul(g: Game, victim: Actor) -> void:
	var soul: int = int(victim.d.get("soul", 0))
	var best: Item = null
	for it: Item in g.player.inv:
		if it.type() == "soulgem" and it.soul == 0 and float(it.d["capacity"]) >= soul:
			if best == null or float(it.d["capacity"]) < float(best.d["capacity"]):
				best = it
	if best == null:
		g.msg("You have no shard able to hold the soul of %s." % g.the(victim))
		return
	var gem: Item = best
	if best.count > 1:
		gem = best.split(1)
		g.player.inv.append(gem)
	gem.soul = soul
	gem.soul_name = victim.name
	g.msg("You bind the soul of %s into a %s." % [g.the(victim), gem.d["name"]], "a0e0ff")
