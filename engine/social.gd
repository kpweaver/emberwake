class_name Social
extends RefCounted
## Disposition, persuasion, barter, training, factions, quests and crime.

static func disposition(g: Game, npc: Actor) -> int:
	var p: Actor = g.player
	var fac: String = npc.d.get("faction", "")
	var same_fac: bool = fac != "" and p.faction_ranks.has(fac)
	var temp: float = npc.temp_disp + p.eff("charm") * 0.0 + npc.eff("charm")
	if not p.diseases.is_empty():
		temp += Rules.c("fDispDiseaseMod")
	temp += float(p.reputation) * 0.5
	return Rules.disposition(float(npc.d.get("disp", 40)), p.attr("per"), npc.race == p.race, same_fac,
		int(p.faction_ranks.get(fac, 0)), p.bounty, temp)

static func terms(g: Game, npc: Actor) -> Vector2:
	var p: Actor = g.player
	return Rules.barter_terms(disposition(g, npc), p.skill("mercantile"), p.attr("luc"), p.attr("per"), p.fterm(),
		npc.skill("mercantile"), npc.attr("luc"), npc.attr("per"), npc.fterm())

static func price(g: Game, npc: Actor, base: float, buying: bool) -> int:
	var t: Vector2 = terms(g, npc)
	return Rules.barter_price(base, buying, t.x, t.y)

static func restock(g: Game, npc: Actor) -> void:
	if npc.stock_day >= 0 and g.day() - npc.stock_day < 3:
		return
	npc.stock_day = g.day()
	npc.stock.clear()
	npc.gold = int(npc.d.get("gold", 0))
	var list: Array = DB.tables["shops"].get(npc.d.get("sells", ""), [])
	for spec: String in list:
		var parts: PackedStringArray = spec.split(":")
		npc.stock.append(Item.make(parts[0], int(parts[1]) if parts.size() > 1 else 1))

## Buy `n` of a stock item. haggle_pct > 0 asks for a discount.
static func buy(g: Game, npc: Actor, it: Item, n: int, haggle_pct: int = 0) -> bool:
	var p: Actor = g.player
	var unit: int = price(g, npc, it.value(), true)
	var total: int = unit * n
	if haggle_pct > 0:
		if not _haggle(g, npc, haggle_pct):
			return false
		total = maxi(1, int(total * (100 - haggle_pct) / 100.0))
	if p.gold < total:
		g.msg("You cannot afford that (%d gold)." % total)
		return false
	p.gold -= total
	npc.gold += total
	var got: Item = it
	if it.count > n:
		got = it.split(n)
	else:
		npc.stock.erase(it)
	p.add_item(got)
	g.msg("You buy %s for %d gold." % [got.label(), total], "e0e080")
	return true

static func sell(g: Game, npc: Actor, it: Item, n: int, haggle_pct: int = 0) -> bool:
	var p: Actor = g.player
	if it.d.get("quest", false) or it.d.get("bound", false):
		g.msg("%s won't buy that." % g.The(npc))
		return false
	var unit: int = price(g, npc, it.value(), false)
	var total: int = unit * n
	if haggle_pct > 0:
		if not _haggle(g, npc, haggle_pct):
			return false
		total = int(total * (100 + haggle_pct) / 100.0)
	total = mini(total, npc.gold)
	if total <= 0:
		g.msg("%s has no gold left." % g.The(npc))
		return false
	p.gold += total
	npc.gold -= total
	var sold: Item = p.remove_item(it, n)
	sold.stolen = false
	for o: Item in npc.stock:
		if o.can_stack_with(sold):
			o.count += sold.count
			sold = null
			break
	if sold != null:
		npc.stock.append(sold)
	g.msg("You sell it for %d gold." % total, "e0e080")
	return true

static func _haggle(g: Game, npc: Actor, pct: int) -> bool:
	var t: Vector2 = terms(g, npc)
	var x: float = Rules.haggle_chance(pct, t.x, t.y)
	if g.rng.roll100() + 1 <= int(x):
		g.msg("%s accepts your offer." % g.The(npc), "80ff80")
		Progression.use_skill(g, g.player, "mercantile", "bargain", float(pct))
		npc.temp_disp += Rules.c("fDispBargainSuccessMod")
		return true
	g.msg("%s refuses your offer." % g.The(npc), "ff8060")
	npc.temp_disp += Rules.c("fDispBargainFailMod")
	return false

## mode: admire | intimidate | taunt | bribe10 | bribe100 | bribe1000
static func persuade(g: Game, npc: Actor, mode: String) -> void:
	var p: Actor = g.player
	var disp: float = disposition(g, npc)
	var lvl_p: float = p.level * Rules.c("fLevelMod")
	var lvl_n: float = npc.level * Rules.c("fLevelMod")
	var bribe: int = 0
	var bribe_mod: float = 0.0
	var pc_r: float
	var npc_r: float
	match mode:
		"intimidate":
			pc_r = Rules.persuasion_rating(p.skill("speechcraft"), p.attr("per"), p.attr("luc"), p.reputation, p.fterm(), lvl_p)
			npc_r = Rules.persuasion_rating(npc.skill("speechcraft"), npc.attr("per"), npc.attr("luc"), 0, npc.fterm(), 0.0) + lvl_n * npc.fterm()
		"bribe10", "bribe100", "bribe1000":
			bribe = int(mode.substr(5))
			if p.gold < bribe:
				g.msg("You don't have %d gold." % bribe)
				return
			bribe_mod = Rules.c("fBribe%dMod" % bribe)
			pc_r = Rules.persuasion_rating(p.skill("mercantile"), p.attr("per"), p.attr("luc"), 0, p.fterm(), 0.0)
			npc_r = Rules.persuasion_rating(npc.skill("mercantile"), npc.attr("per"), npc.attr("luc"), 0, npc.fterm(), 0.0)
		_:
			pc_r = Rules.persuasion_rating(p.skill("speechcraft"), p.attr("per"), p.attr("luc"), p.reputation, p.fterm(), 0.0)
			npc_r = Rules.persuasion_rating(npc.skill("speechcraft"), npc.attr("per"), npc.attr("luc"), 0, npc.fterm(), 0.0)
	var target: float = Rules.persuasion_target(pc_r, npc_r, disp, bribe_mod)
	var roll: int = g.rng.roll100()
	var success: bool = roll <= int(target)
	var change: int = Rules.persuasion_change(target, roll)
	g.spend(p, Rules.secs(3.0))
	if bribe > 0:
		p.gold -= bribe
		npc.gold += bribe
	if success:
		match mode:
			"taunt":
				npc.temp_disp -= change
				g.msg("Your taunt stings %s." % g.the(npc), "e0e080")
				if disposition(g, npc) <= 10 and not npc.d.get("guard", false):
					npc.side = "hostile"
					npc.aware = true
					g.msg("%s attacks you in a rage!" % g.The(npc), "ff6060")
			"intimidate":
				npc.temp_disp += change
				g.msg("%s is cowed." % g.The(npc), "e0e080")
			_:
				npc.temp_disp += change
				g.msg("%s warms to you (+%d)." % [g.The(npc), change], "80ff80")
		Progression.use_skill(g, p, "mercantile" if bribe > 0 else "speechcraft", "bribe" if bribe > 0 else "success")
	else:
		npc.temp_disp -= change if mode != "taunt" else 0
		g.msg("%s is unimpressed (-%d)." % [g.The(npc), change], "ff8060")

static func train_cost(g: Game, npc: Actor, s: String) -> int:
	return price(g, npc, Rules.training_cost(float(g.player.skills.get(s, 5))), true)

static func train(g: Game, npc: Actor, s: String) -> bool:
	var p: Actor = g.player
	var cur: int = int(p.skills.get(s, 5))
	if cur >= int(npc.skill(s)):
		g.msg("%s has nothing more to teach you about that." % g.The(npc))
		return false
	if cur >= int(p.attrs[Rules.SKILLS[s]["attr"]]):
		g.msg("Your %s is too low to learn more." % Rules.ATTR_NAMES[Rules.SKILLS[s]["attr"]])
		return false
	var cost: int = train_cost(g, npc, s)
	if p.gold < cost:
		g.msg("Training costs %d gold." % cost)
		return false
	p.gold -= cost
	npc.gold += cost
	Progression.skill_up(g, p, s)
	g.now += int(2 * 3600.0 / Rules.c("fTimeScale") * Rules.TPS)
	g.next_pulse = g.now + Rules.TPS
	for a: Actor in g.map.actors:
		a.next_tick = maxi(a.next_tick, g.now)
	return true

static func spell_price(g: Game, npc: Actor, sid: String) -> int:
	return price(g, npc, float(DB.spells[sid]["cost"]) * Rules.c("fSpellValueMult"), true)

static func buy_spell(g: Game, npc: Actor, sid: String) -> bool:
	var p: Actor = g.player
	var cost: int = spell_price(g, npc, sid)
	if p.spells.has(sid):
		return false
	if p.gold < cost:
		g.msg("That spell costs %d gold." % cost)
		return false
	p.gold -= cost
	p.spells.append(sid)
	g.msg("You learn %s." % DB.spells[sid]["name"], "a0a0ff")
	return true

# ---------------------------------------------------------------- crime
static func crime(g: Game, amount: int, victim: Actor) -> void:
	var witnessed: bool = false
	for a: Actor in g.map.actors:
		if a.kind == "npc" and not a.dead and a != victim and a.side != "hostile" \
				and maxi(absi(a.x - g.player.x), absi(a.y - g.player.y)) <= 10 and g.map.los(a.x, a.y, g.player.x, g.player.y):
			witnessed = true
	if victim != null and not victim.dead:
		witnessed = true
	if not witnessed:
		return
	g.player.bounty += amount
	g.msg("Your crime has been reported. Bounty: %d gold." % g.player.bounty, "ff6060")
	if amount >= int(Rules.c("iCrimeAttack")):
		for a: Actor in g.map.actors:
			if a.d.get("guard", false) and not a.dead and maxi(absi(a.x - g.player.x), absi(a.y - g.player.y)) <= 14:
				a.side = "hostile"
				a.aware = true

static func pay_bounty(g: Game) -> bool:
	var p: Actor = g.player
	if p.gold < p.bounty:
		g.msg("You cannot pay your bounty of %d gold." % p.bounty)
		return false
	p.gold -= p.bounty
	p.bounty = 0
	for m: GameMap in g.maps.values():
		for a: Actor in m.actors:
			if a.d.get("guard", false) and a.side == "hostile":
				a.side = "neutral"
	g.msg("You pay your fine. The slate is clean.", "80ff80")
	return true

# ---------------------------------------------------------------- factions
static func rank_requirements(rank: int) -> Dictionary:
	return {"attr": 30 + 5 * rank, "skill": mini(90, 10 + 15 * rank), "others": 5 + 5 * rank, "rep": 10 * rank}

static func meets_rank(g: Game, fid: String, rank: int) -> String:
	var p: Actor = g.player
	var fd: Dictionary = DB.factions[fid]
	var req: Dictionary = rank_requirements(rank)
	for at: String in fd["attrs"]:
		if int(p.attrs[at]) < int(req["attr"]):
			return "%s of %d" % [Rules.ATTR_NAMES[at], int(req["attr"])]
	var vals: Array = []
	for s: String in fd["skills"]:
		vals.append(int(p.skills.get(s, 5)))
	vals.sort()
	vals.reverse()
	if int(vals[0]) < int(req["skill"]):
		return "one favoured skill at %d" % int(req["skill"])
	if int(vals[2]) < int(req["others"]):
		return "two more favoured skills at %d" % int(req["others"])
	if int(p.faction_rep.get(fid, 0)) < int(req["rep"]):
		return "more standing with the faction (%d)" % int(req["rep"])
	return ""

static func join_or_advance(g: Game, fid: String) -> void:
	var p: Actor = g.player
	var fd: Dictionary = DB.factions[fid]
	if not p.faction_ranks.has(fid):
		p.faction_ranks[fid] = 0
		p.faction_rep[fid] = int(p.faction_rep.get(fid, 0))
		g.msg("You join %s as a %s." % [fd["name"], fd["ranks"][0]], "ffff60")
		return
	var next: int = int(p.faction_ranks[fid]) + 1
	if next >= (fd["ranks"] as Array).size():
		g.msg("You hold the highest rank in %s." % fd["name"])
		return
	var lack: String = meets_rank(g, fid, next)
	if lack != "":
		g.msg("To become a %s you need %s." % [fd["ranks"][next], lack])
		return
	p.faction_ranks[fid] = next
	g.msg("You are promoted to %s of %s." % [fd["ranks"][next], fd["name"]], "ffff60")

# ---------------------------------------------------------------- quests
static func quest_for(g: Game, npc: Actor) -> Dictionary:
	for qid: String in DB.quests:
		var q: Dictionary = DB.quests[qid]
		if q["giver"] != npc.def_id or g.quests.get(qid, "") == "done":
			continue
		return q
	return {}

static func quest_ready(g: Game, q: Dictionary) -> bool:
	if q["type"] == "kill":
		return int(g.kills.get(q["target"], 0)) > 0
	return g.player.find_item(q["target"]) != null

## Talk to a quest giver about work. Returns the text to show.
static func quest_talk(g: Game, npc: Actor) -> String:
	var q: Dictionary = quest_for(g, npc)
	if q.is_empty():
		return "I have no more work for you."
	var p: Actor = g.player
	var qid: String = q["id"]
	var fid: String = q.get("faction", "")
	if g.quests.get(qid, "") == "":
		if fid != "" and not p.faction_ranks.has(fid):
			return "That is work for members of %s. Join us first." % DB.factions[fid]["name"]
		if fid != "" and int(p.faction_ranks[fid]) < int(q.get("rank", 0)):
			return "I have work, but not for a %s. Earn your next rank." % DB.factions[fid]["ranks"][int(p.faction_ranks[fid])]
		g.quests[qid] = "active"
		g.msg("New task: %s" % q["title"], "ffff60")
		return q["offer"]
	if not quest_ready(g, q):
		return "Is it done? No? Then why are you here? (%s)" % q["title"]
	if q["type"] == "fetch":
		p.remove_item(p.find_item(q["target"]), 1)
	g.quests[qid] = "done"
	p.gold += int(q.get("gold", 0))
	for iid: String in q.get("items", []):
		p.add_item(Item.make(iid))
	if fid != "":
		p.faction_rep[fid] = int(p.faction_rep.get(fid, 0)) + int(q.get("rep", 0))
	p.reputation += 1
	g.msg("Task complete: %s (+%d gold)" % [q["title"], int(q.get("gold", 0))], "ffff60")
	return q["done"]
