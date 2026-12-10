class_name Thievery
extends RefCounted
## Locks, traps and pickpocketing (Security and Sneak).

## Try to get past a lock/trap on a feature. Spends the player's time.
## Returns true when the feature is now free to open.
static func open_secured(g: Game, f: Dictionary, what: String) -> bool:
	var p: Actor = g.player
	if str(f.get("trap", "")) != "":
		var probe: Item = p.best_tool("probe")
		if probe == null:
			g.msg("The %s was trapped!" % what, "ff6060")
			var sp: Dictionary = DB.spells[f["trap"]]
			f["trap"] = ""
			Magic.apply_effects(g, null, p, sp["effects"], sp["name"])
			g.spend(p, Rules.secs(1.0))
			return false
		var sp2: Dictionary = DB.spells[f["trap"]]
		var x: float = Rules.disarm_chance(p.skill("security"), p.attr("agi"), p.attr("luc"), float(probe.d["quality"]),
			p.fterm(), float(sp2["cost"]))
		_use_tool(g, probe)
		g.spend(p, Rules.secs(2.0))
		if g.rng.roll100() <= int(x):
			f["trap"] = ""
			g.msg("You disarm the trap on the %s." % what, "80ff80")
			Progression.use_skill(g, p, "security", "disarm")
		else:
			g.msg("You fail to disarm the trap (%d%%)." % clampi(int(x), 0, 100))
		return false
	var lock: int = int(f.get("lock", 0))
	if lock > 0:
		var pick: Item = p.best_tool("lockpick")
		if pick == null:
			g.msg("The %s is locked (level %d) and you have no lockpick." % [what, lock])
			return false
		var x2: float = Rules.lockpick_chance(p.skill("security"), p.attr("agi"), p.attr("luc"), float(pick.d["quality"]),
			p.fterm(), lock)
		if x2 <= 0.0:
			g.msg("This lock (level %d) is beyond your skill." % lock)
			return false
		_use_tool(g, pick)
		g.spend(p, Rules.secs(2.0))
		if g.rng.roll100() <= int(x2):
			f["lock"] = 0
			g.msg("You pick the lock on the %s." % what, "80ff80")
			Progression.use_skill(g, p, "security", "pick")
		else:
			g.msg("You fail to pick the lock (level %d, %d%%)." % [lock, clampi(int(x2), 0, 100)])
		return false
	return true

static func _use_tool(g: Game, tool: Item) -> void:
	tool.condition -= 1.0
	if tool.condition <= 0.0:
		g.player.remove_item(tool, 1)
		g.msg("Your %s is used up." % tool.name())

## Attempt to lift one item (or some gold) from a neutral NPC.
static func pickpocket(g: Game, victim: Actor) -> void:
	var p: Actor = g.player
	g.spend(p, Rules.secs(2.0))
	var options: Array = []
	for it: Item in victim.inv:
		if not victim.is_equipped(it):
			options.append(it)
	var value: float = 0.0
	var take: Item = null
	var gold: int = 0
	if not options.is_empty() and g.rng.chance(0.5):
		take = g.rng.pick(options)
		value = take.value()
	elif victim.gold > 0:
		gold = mini(victim.gold, g.rng.range_i(5, 40))
		value = gold
	elif not options.is_empty():
		take = g.rng.pick(options)
		value = take.value()
	else:
		g.msg("%s has nothing worth taking." % g.The(victim))
		return
	var chance: int = Rules.pickpocket_chance(p.skill("sneak"), p.attr("agi"), p.attr("luc"), p.fterm(),
		victim.skill("sneak"), victim.attr("agi"), victim.attr("luc"), victim.fterm(), value * 0.1)
	if g.rng.roll100() <= chance:
		if take != null:
			var got: Item = victim.remove_item(take, 1)
			got.stolen = true
			p.add_item(got)
			g.msg("You lift %s from %s." % [got.name(), g.the(victim)], "80ff80")
		else:
			victim.gold -= gold
			p.gold += gold
			g.msg("You lift %d gold from %s." % [gold, g.the(victim)], "80ff80")
		Progression.use_skill(g, p, "sneak", "pickpocket")
	else:
		g.msg("%s catches your hand in their purse!" % g.The(victim), "ff6060")
		victim.temp_disp -= 30.0
		Social.crime(g, int(Rules.c("iCrimePickPocket")), victim)
