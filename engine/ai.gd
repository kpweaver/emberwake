class_name AI
extends RefCounted
## Behaviour for every non-player actor.

static func take_turn(g: Game, a: Actor) -> void:
	if a.is_helpless(g.now):
		g.spend(a, Rules.TPS)
		return
	var fleeing: bool = a.eff("demoralize") > 0.0 or a.eff("turn_undead") > 0.0
	if a.side == "hostile" and a.eff("calm") > 0.0:
		_wander(g, a)
		return
	var target: Actor = _find_target(g, a)
	if target == null:
		if a.side == "ally":
			_follow(g, a)
		elif a.side == "hostile" and a.aware and a.last_seen.x >= 0 and not g.player.dead:
			_step_dist(g, a, false)
		else:
			_wander(g, a)
		return
	var d: int = maxi(absi(target.x - a.x), absi(target.y - a.y))
	var los: bool = g.map.los(a.x, a.y, target.x, target.y)
	if fleeing or (a.kind == "creature" and a.hp < a.max_hp() * 0.15 and a.level < 5 and not a.boss):
		_step_away(g, a, target)
		return
	# spells
	if los and not a.spells.is_empty() and not a.has_eff("silence") and g.rng.chance(0.4):
		if _try_cast(g, a, target, d):
			return
	# ranged
	var w: Item = a.weapon()
	if w != null and w.d.get("ranged", false):
		var has_ammo: bool = false
		for it: Item in a.inv:
			if it.type() == "ammo":
				has_ammo = true
		if has_ammo and los and d > 1 and d <= 10:
			a.facing = Vector2i(signi(target.x - a.x), signi(target.y - a.y))
			Combat.shoot(g, a, target.x, target.y)
			return
		if not has_ammo or d <= 1:
			var alt: Item = null
			for it: Item in a.inv:
				if it.type() == "weapon" and not it.d.get("ranged", false):
					alt = it
			if alt != null:
				a.equip_item(alt)
	if d <= Combat.reach_tiles(a) and (d == 1 or los):
		a.facing = Vector2i(signi(target.x - a.x), signi(target.y - a.y))
		Combat.melee(g, a, target)
		return
	if target.is_player:
		_step_dist(g, a, true)
	else:
		_step_toward(g, a, target.x, target.y)

static func _find_target(g: Game, a: Actor) -> Actor:
	var best: Actor = null
	var best_d: int = 999
	if a.side == "hostile":
		if not a.aware:
			return null
		for o: Actor in g.map.actors:
			if o.dead or o == a:
				continue
			if o.is_player or o.side == "ally":
				var d: int = maxi(absi(o.x - a.x), absi(o.y - a.y))
				if o.is_player and not g.map.los(a.x, a.y, o.x, o.y) and d > 1:
					# still hunts by memory, but prefers visible foes
					d += 6
				if o.is_player and o.has_eff("invisibility") and d > 2:
					continue
				if d < best_d:
					best_d = d
					best = o
		if best != null and best_d > 30:
			return null
		return best
	if a.side == "ally" or (a.side == "neutral" and a.d.get("guard", false)):
		for o: Actor in g.map.actors:
			if o.dead or o.side != "hostile":
				continue
			var d2: int = maxi(absi(o.x - a.x), absi(o.y - a.y))
			if d2 < best_d and d2 <= 9 and g.map.los(a.x, a.y, o.x, o.y):
				if a.side == "neutral" and o.kind == "npc" and not o.d.get("hostile", false):
					continue
				best_d = d2
				best = o
		return best
	return null

static func _try_cast(g: Game, a: Actor, target: Actor, d: int) -> bool:
	var sid: String = g.rng.pick(a.spells)
	var sp: Dictionary = DB.spells[sid]
	if a.mp < float(sp["cost"]):
		return false
	var need: String = Magic.spell_needs_target(sp["effects"])
	if need == "touch" and d > 1:
		return false
	if need == "target" and d > 12:
		return false
	if need == "self":
		var first: String = sp["effects"][0]["eff"]
		if a.has_eff(first) or first == "bound_item":
			return false
		if first == "summon":
			var n: int = 0
			for o: Actor in g.map.actors:
				if o.summon_until >= 0 and o.side == a.side:
					n += 1
			if n >= 1:
				return false
		if first == "restore_health" and a.hp > a.max_hp() * 0.6:
			return false
	return Magic.cast(g, a, sid, target.x, target.y)

static func _move(g: Game, a: Actor, nx: int, ny: int) -> bool:
	if not g.map.inb(nx, ny):
		return false
	if g.map.get_t(nx, ny) == GameMap.T.DOOR and a.kind == "npc":
		var f: Dictionary = g.map.feature_at(nx, ny)
		if int(f.get("lock", 0)) > 0:
			return false
		g.map.set_t(nx, ny, GameMap.T.DOOR_OPEN)
		g.spend(a, Rules.secs(0.5))
		return true
	if not g.map.walkable(nx, ny) or g.map.actor_at(nx, ny) != null:
		return false
	a.facing = Vector2i(signi(nx - a.x), signi(ny - a.y))
	a.x = nx
	a.y = ny
	g.spend(a, int(Rules.move_ticks(a.move_speed()) * g.map.cost_mult(nx, ny)))
	return true

## Follow the distance field toward the player (or their last known position).
static func _step_dist(g: Game, a: Actor, _direct: bool) -> void:
	var df: PackedInt32Array = g.dist_to_player()
	var here: int = df[g.map.idx(a.x, a.y)]
	var best := Vector2i(0, 0)
	var best_v: int = here
	for dv: Vector2i in GameMap.DIRS:
		var nx: int = a.x + dv.x
		var ny: int = a.y + dv.y
		if not g.map.inb(nx, ny):
			continue
		var v: int = df[g.map.idx(nx, ny)]
		if v < best_v and (g.map.actor_at(nx, ny) == null) and (g.map.walkable(nx, ny) or (g.map.get_t(nx, ny) == GameMap.T.DOOR and a.kind == "npc")):
			best_v = v
			best = dv
	if best == Vector2i(0, 0) or not _move(g, a, a.x + best.x, a.y + best.y):
		g.spend(a, Rules.TPS / 2)

static func _step_toward(g: Game, a: Actor, tx: int, ty: int) -> void:
	var dx: int = signi(tx - a.x)
	var dy: int = signi(ty - a.y)
	for opt: Vector2i in [Vector2i(dx, dy), Vector2i(dx, 0), Vector2i(0, dy), Vector2i(dx, -dy), Vector2i(-dx, dy)]:
		if opt != Vector2i(0, 0) and _move(g, a, a.x + opt.x, a.y + opt.y):
			return
	g.spend(a, Rules.TPS / 2)

static func _step_away(g: Game, a: Actor, t: Actor) -> void:
	var dx: int = signi(a.x - t.x)
	var dy: int = signi(a.y - t.y)
	for opt: Vector2i in [Vector2i(dx, dy), Vector2i(dx, 0), Vector2i(0, dy), Vector2i(dy, dx), Vector2i(-dy, -dx)]:
		if opt != Vector2i(0, 0) and _move(g, a, a.x + opt.x, a.y + opt.y):
			return
	if maxi(absi(t.x - a.x), absi(t.y - a.y)) <= 1:
		Combat.melee(g, a, t)
	else:
		g.spend(a, Rules.TPS)

static func _follow(g: Game, a: Actor) -> void:
	var d: int = maxi(absi(g.player.x - a.x), absi(g.player.y - a.y))
	if d > 2:
		_step_dist(g, a, true)
	else:
		g.spend(a, Rules.TPS)

static func _wander(g: Game, a: Actor) -> void:
	if g.rng.chance(0.3):
		var dv: Vector2i = g.rng.pick(GameMap.DIRS)
		var nx: int = a.x + dv.x
		var ny: int = a.y + dv.y
		var leash: int = 2 if a.kind == "npc" and a.d.has("services") else 6
		if a.home.x >= 0 and maxi(absi(nx - a.home.x), absi(ny - a.home.y)) > leash:
			g.spend(a, Rules.TPS * 2)
			return
		if g.map.get_t(nx, ny) != GameMap.T.DOOR and g.map.get_t(nx, ny) != GameMap.T.WATER:
			var save_aware: bool = a.aware
			a.aware = false
			var moved: bool = _move(g, a, nx, ny)
			a.aware = save_aware
			if moved:
				a.next_tick += g.rng.range_i(50, 250)
				return
	a.facing = g.rng.pick(GameMap.DIRS)
	g.spend(a, Rules.TPS + g.rng.range_i(0, 200))
