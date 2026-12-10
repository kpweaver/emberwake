class_name Progression
extends RefCounted
## Use-based skill advancement and level-ups. There are no experience points.

static func requirement(a: Actor, s: String) -> float:
	return Rules.skill_requirement(float(a.skills.get(s, 5)), a.skill_kind(s), Rules.SKILLS[s]["spec"] == a.spec)

## Record one use of a skill. `mult` scales the gain (e.g. seconds spent running).
static func use_skill(g: Game, a: Actor, s: String, use_key: String, mult: float = 1.0) -> void:
	if not a.is_player or not Rules.SKILLS.has(s):
		return
	var sd: Dictionary = Rules.SKILLS[s]
	if sd.get("disabled", false):
		return
	var gain: float = float(sd["uses"].get(use_key, 0.0)) * mult
	if gain <= 0.0:
		return
	a.progress[s] = float(a.progress.get(s, 0.0)) + gain
	if float(a.skills.get(s, 5)) >= 100.0:
		return
	if floorf(float(a.progress[s])) >= floorf(requirement(a, s)) and float(a.progress[s]) >= requirement(a, s) - 1.0:
		if float(a.progress[s]) >= requirement(a, s):
			skill_up(g, a, s)

static func skill_up(g: Game, a: Actor, s: String) -> void:
	if float(a.skills.get(s, 5)) >= 100.0:
		return
	a.skills[s] = int(a.skills.get(s, 5)) + 1
	a.progress[s] = 0.0
	var attr: String = Rules.SKILLS[s]["attr"]
	a.attr_ups[attr] = int(a.attr_ups.get(attr, 0)) + 1
	if g != null:
		g.msg("Your %s skill increases to %d." % [Rules.SKILLS[s]["name"], int(a.skills[s])], "60ff60")
	if a.skill_kind(s) != "misc":
		a.level_progress += 1
		if a.level_progress >= int(Rules.c("iLevelupTotal")):
			a.level_progress -= int(Rules.c("iLevelupTotal"))
			a.pending_levels += 1
			if g != null:
				g.msg("You have learned much. Rest, and reflect on what you have become.", "ffff60")

static func multipliers(a: Actor) -> Dictionary:
	var out: Dictionary = {}
	for at: String in Rules.ATTRS:
		out[at] = 1 if at == "luc" else Rules.attribute_multiplier(int(a.attr_ups.get(at, 0)))
	return out

## Apply a pending level-up. `chosen` is three distinct attribute ids.
static func level_up(g: Game, a: Actor, chosen: Array) -> bool:
	if a.pending_levels <= 0 or chosen.size() != 3:
		return false
	var m: Dictionary = multipliers(a)
	for at: String in chosen:
		a.attrs[at] = mini(100, int(a.attrs[at]) + int(m[at]))
	a.level += 1
	a.pending_levels -= 1
	a.attr_ups = {}
	var gain: float = Rules.health_per_level(float(a.attrs["end"]))
	a.base_hp += gain
	a.hp += gain
	a.clamp_stats()
	if g != null:
		g.msg("You are now level %d." % a.level, "ffff60")
	return true

static func read_book(g: Game, it: Item) -> void:
	var a: Actor = g.player
	if it.d.has("skill"):
		var s: String = it.d["skill"]
		g.msg("You study %s." % it.name())
		if Rules.SKILLS[s].get("disabled", false):
			g.msg("Its lessons do not seem to stick.")
		else:
			skill_up(g, a, s)
		a.remove_item(it, 1)
	else:
		g.msg(str(it.d.get("text", "The pages are blank.")))
