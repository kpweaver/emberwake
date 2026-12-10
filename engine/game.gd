class_name Game
extends RefCounted
## The simulation. Owns world state and advances it with a deterministic
## integer-tick scheduler. Contains no presentation code: the UI (or a headless
## test) calls the act_* methods and reads state back.

const T := GameMap.T

var seed_value: int = 1
var rng: Rng
var player: Actor
var maps: Dictionary = {}
var map: GameMap
var now: int = 0
var next_pulse: int = Rules.TPS
var log: Array = []               # [text, colour]
var next_id: int = 1
var quests: Dictionary = {}       # id -> "active" | "done"
var kills: Dictionary = {}
var anchor: Dictionary = {}
var custom_n: int = 0
var game_over: bool = false
var death_msg: String = ""
var ui_request: Dictionary = {}
var fx: Array = []
var auto_best_attack: bool = true
var _dist: PackedInt32Array
var _dist_key: Vector3i = Vector3i(-1, -1, -1)

static func new_game(seed_v: int, build: Dictionary) -> Game:
	var g := Game.new()
	g.seed_value = seed_v
	g.rng = Rng.new(seed_v)
	g.map = WorldGen.make_overworld(g)
	g.maps[g.map.id] = g.map
	g.player = CharGen.make_player(g, build)
	var td: Dictionary = DB.towns[DB.meta["start_town"]]
	var st: Array = td.get("start", [int(td["w"]) / 2, int(td["h"]) / 2])
	var p: Vector2i = g.map.free_near(int(td["x"]) + int(st[0]), int(td["y"]) + int(st[1]), 4)
	g.player.x = p.x
	g.player.y = p.y
	g.map.actors.append(g.player)
	g.msg(DB.meta["intro"], "c0c0ff")
	g.update_fov()
	return g

func msg(text: String, color: String = "c8c8c8") -> void:
	log.append([text, color])
	if log.size() > 400:
		log.remove_at(0)

func pmsg(a: Actor, text: String, color: String = "c8c8c8") -> void:
	if a.is_player or map.is_visible(a.x, a.y):
		msg(text, color)

func the(a: Actor) -> String:
	if a.is_player:
		return "you"
	if a.d.get("generic", false) or (a.kind == "creature" and not a.d.get("boss", false)):
		return "the " + a.name
	return a.name

func The(a: Actor) -> String:
	var s: String = the(a)
	return s.substr(0, 1).to_upper() + s.substr(1)

# ---------------------------------------------------------------- time
func seconds() -> float:
	return float(now) / Rules.TPS

func game_minutes() -> int:
	return 8 * 60 + int(seconds() * Rules.c("fTimeScale") / 60.0)

func hour() -> int:
	return (game_minutes() / 60) % 24

func day() -> int:
	return 1 + game_minutes() / 1440

func is_night() -> bool:
	return hour() < 6 or hour() >= 20

func clock() -> String:
	return "Day %d %02d:%02d" % [day(), hour(), game_minutes() % 60]

# ---------------------------------------------------------------- spawning / loot
func spawn(spec: String, m: GameMap, x: int, y: int) -> Actor:
	var a: Actor
	if spec.begins_with("npc:"):
		a = CharGen.make_npc(self, DB.npcs[spec.substr(4)])
	else:
		a = CharGen.make_creature(self, DB.creatures[spec])
	a.id = next_id
	next_id += 1
	a.x = x
	a.y = y
	a.home = Vector2i(x, y)
	a.next_tick = now + rng.range_i(0, 99)
	m.actors.append(a)
	return a

## Rolls a loot table. picks == 0: every entry rolls independently.
## picks > 0: that many random entries are tried.
func roll_table(table: Array, picks: int = 0) -> Array:
	var out: Array = []
	var entries: Array = table
	if picks > 0:
		entries = []
		for i: int in picks:
			entries.append(rng.pick(table))
	for e: Array in entries:
		if rng.roll100() < int(e[1]) or picks > 0 and e[0] == "gold":
			var n: int = rng.range_i(int(e[2]), int(e[3]))
			if n > 0:
				out.append(Item.make(str(e[0]), n))
	return out

func give(a: Actor, it: Item) -> void:
	if it.type() == "gold":
		a.gold += it.count
	else:
		a.add_item(it)

# ---------------------------------------------------------------- travel / fov
func get_map(map_id: String) -> GameMap:
	if not maps.has(map_id):
		var parts: PackedStringArray = map_id.split(":")
		maps[map_id] = WorldGen.make_dungeon(self, DB.dungeons[parts[0]], int(parts[1]))
	return maps[map_id]

func travel(map_id: String, from_id: String, pos: Vector2i = Vector2i(-1, -1)) -> void:
	var dest: GameMap = get_map(map_id)
	var followers: Array[Actor] = []
	for a: Actor in map.actors:
		if a.side == "ally" and not a.dead and maxi(absi(a.x - player.x), absi(a.y - player.y)) <= 3:
			followers.append(a)
	map.actors.erase(player)
	for a: Actor in followers:
		map.actors.erase(a)
	if pos.x < 0:
		for k: int in dest.features:
			var f: Dictionary = dest.features[k]
			if f.get("type", "") == "stairs" and f.get("to", "") == from_id:
				pos = Vector2i(k % dest.w, k / dest.w)
				break
	if pos.x < 0:
		pos = dest.free_near(dest.w / 2, dest.h / 2, 30)
	map = dest
	player.x = pos.x
	player.y = pos.y
	map.actors.append(player)
	for a: Actor in map.actors:
		if not a.is_player:
			a.next_tick = maxi(a.next_tick, now + rng.range_i(20, 120))
	for a: Actor in followers:
		var fp: Vector2i = map.free_near(pos.x, pos.y, 3)
		a.x = fp.x
		a.y = fp.y
		map.actors.append(a)
	msg("You enter %s." % map.name, "ffff80")
	update_fov()

func sight_radius() -> int:
	var r: float
	if map.dark:
		r = 2.0
	elif is_night():
		r = 5.0
	else:
		r = 16.0
	var light: Item = player.equip.get("light", null)
	var bonus: float = 0.0
	if light != null:
		bonus = float(light.d["radius"])
	bonus = maxf(bonus, player.eff("light") / 6.0)
	bonus = maxf(bonus, player.eff("night_eye") / 6.0)
	if map.dark or is_night():
		r += bonus
	r -= player.eff("blind") / 10.0
	return clampi(int(r), 1, 18)

func update_fov() -> void:
	map.compute_fov(player.x, player.y, sight_radius())

func dist_to_player() -> PackedInt32Array:
	var key := Vector3i(player.x, player.y, map.get_instance_id() % 100000)
	if key != _dist_key:
		_dist = map.distance_field(player.x, player.y, 40)
		_dist_key = key
	return _dist

# ---------------------------------------------------------------- main loop
## Run the world until it is the player's turn again (or the game ends).
func run() -> void:
	var guard: int = 0
	while not game_over and guard < 200000:
		guard += 1
		var a: Actor = _next_actor()
		if a == null:
			return
		if next_pulse <= a.next_tick:
			now = next_pulse
			next_pulse += Rules.TPS
			_pulse()
			continue
		now = maxi(now, a.next_tick)
		if a.is_player:
			if a.is_helpless(now) and not game_over:
				a.next_tick = now + Rules.TPS
				continue
			update_fov()
			return
		AI.take_turn(self, a)
		if a.next_tick <= now:
			a.next_tick = now + Rules.TPS

func _next_actor() -> Actor:
	var best: Actor = null
	for a: Actor in map.actors:
		if a.dead:
			continue
		if best == null or a.next_tick < best.next_tick or (a.next_tick == best.next_tick and a.id < best.id):
			best = a
	return best

func spend(a: Actor, ticks: int) -> void:
	a.next_tick = now + maxi(1, ticks)

## Once per simulated second: effects, regeneration, perception.
func _pulse() -> void:
	for a: Actor in map.actors.duplicate():
		if a.dead:
			continue
		Magic.tick_effects(self, a)
		if a.dead:
			continue
		if a.fp < a.max_fp():
			a.fp = minf(a.max_fp(), a.fp + Rules.fatigue_regen_per_sec(a.attr("end"), a.enc_ratio()))
		if a.summon_until >= 0 and now >= a.summon_until:
			pmsg(a, "%s fades away." % The(a), "a0a0ff")
			a.dead = true
			map.actors.erase(a)
			continue
		for it: Item in a.equip.values():
			if not it.ench.is_empty() and it.ench.has("max_charge") and it.charge < float(it.ench["max_charge"]):
				it.charge = minf(float(it.ench["max_charge"]), it.charge + Rules.c("fMagicItemRechargePerSecond"))
	if not player.dead:
		_perception()

func _perception() -> void:
	var observers_near: bool = false
	var noticed: bool = false
	for a: Actor in map.actors:
		if a.is_player or a.dead or a.side == "ally" or a.is_helpless(now):
			continue
		var d: int = maxi(absi(a.x - player.x), absi(a.y - player.y))
		var sight: int = int(a.d.get("sight", 9))
		if d > sight or not map.los(a.x, a.y, player.x, player.y):
			if a.aware:
				a.mem["unseen"] = int(a.mem.get("unseen", 0)) + 1
				if int(a.mem["unseen"]) > 12:
					a.aware = false
			continue
		var dist_units: float = d * Rules.c("aTileUnits")
		var st: float = 0.0
		if player.sneaking:
			var boots: Item = player.equip.get("boots", null)
			var bw: float = boots.weight() if boots != null else 0.0
			st = Rules.sneak_term(player.skill("sneak") + bw * Rules.c("fSneakBootMult"), player.attr("agi"),
				player.attr("luc"), player.fterm(), dist_units, 0.0, false)
		st += player.eff("chameleon")
		if player.has_eff("invisibility"):
			st += 100.0
		var to_p := Vector2i(signi(player.x - a.x), signi(player.y - a.y))
		var facing: bool = a.aware or (to_p.x * a.facing.x + to_p.y * a.facing.y) > 0
		var obs: float = Rules.observer_term(a.skill("sneak"), a.attr("agi"), a.attr("luc"), a.eff("blind"), a.fterm(), facing)
		if d <= 4:
			observers_near = true
		if rng.roll100() < int(st - obs):
			continue
		noticed = true
		a.mem["unseen"] = 0
		a.last_seen = Vector2i(player.x, player.y)
		if not a.aware:
			a.aware = true
			if a.side == "hostile" and map.is_visible(a.x, a.y):
				msg("%s notices you!" % The(a), "ff8060")
	player.detected = noticed
	if player.sneaking and observers_near and not noticed:
		Progression.use_skill(self, player, "sneak", "avoid")

# ---------------------------------------------------------------- player actions
func end_turn() -> void:
	run()

func act_wait() -> void:
	spend(player, Rules.TPS)
	run()

func act_move(dx: int, dy: int) -> void:
	var nx: int = player.x + dx
	var ny: int = player.y + dy
	player.facing = Vector2i(dx, dy)
	var other: Actor = map.actor_at(nx, ny)
	if other == null and player.weapon() != null and float(player.weapon().d.get("reach", 1.0)) >= 1.5 \
			and not player.weapon().d.get("ranged", false):
		var far: Actor = map.actor_at(nx + dx, ny + dy)
		if far != null and far.side == "hostile" and map.walkable(nx, ny):
			other = far
	if other != null:
		if other.side == "hostile":
			Combat.melee(self, player, other)
			run()
		elif other.side == "ally":
			other.x = player.x
			other.y = player.y
			_step_player(nx, ny)
			run()
		else:
			ui_request = {"type": "talk", "actor": other}
		return
	var t: int = map.get_t(nx, ny)
	if t == T.DOOR:
		_open_door(nx, ny)
		return
	if not map.walkable(nx, ny):
		return
	if player.enc_ratio() > 1.0:
		msg("You are overburdened and cannot move.", "ff8060")
		return
	_step_player(nx, ny)
	run()

func _step_player(nx: int, ny: int) -> void:
	var speed: float = player.move_speed()
	var ticks: int = int(Rules.move_ticks(speed) * map.cost_mult(nx, ny))
	var dt: float = float(ticks) / Rules.TPS
	player.x = nx
	player.y = ny
	var enc: float = player.enc_ratio()
	if player.sneaking:
		player.fp -= Rules.sneak_fatigue_per_sec(enc) * dt
	elif player.running:
		player.fp -= Rules.run_fatigue_per_sec(enc) * dt
		Progression.use_skill(self, player, "athletics", "run_second", dt)
		if player.fp <= 0.0:
			player.fp = 0.0
			player.running = false
			msg("You are too exhausted to run.", "ff8060")
	spend(player, ticks)
	var here: Array = map.items_at(nx, ny)
	if here.size() == 1:
		msg("You see %s here." % (here[0] as Item).label(), "909090")
	elif here.size() > 1:
		msg("You see several things here.", "909090")
	var f: Dictionary = map.feature_at(nx, ny)
	if not f.is_empty():
		match str(f["type"]):
			"stairs": msg("There is a %s here (%s)." % ["passage", f.get("name", "")], "909090")
			"chest": msg("There is a chest here.", "909090")
			"altar": msg("There is an altar here.", "909090")

func _open_door(x: int, y: int) -> void:
	var f: Dictionary = map.feature_at(x, y)
	if not f.is_empty() and (int(f.get("lock", 0)) > 0 or str(f.get("trap", "")) != ""):
		if not Thievery.open_secured(self, f, "door"):
			run()
			return
	map.set_t(x, y, T.DOOR_OPEN)
	map.features.erase(map.idx(x, y))
	msg("You open the door.")
	spend(player, Rules.secs(0.5))
	run()

func act_close_door() -> void:
	for dv: Vector2i in GameMap.DIRS:
		var x: int = player.x + dv.x
		var y: int = player.y + dv.y
		if map.get_t(x, y) == T.DOOR_OPEN and map.actor_at(x, y) == null and map.items_at(x, y).is_empty():
			map.set_t(x, y, T.DOOR)
			msg("You close the door.")
			spend(player, Rules.secs(0.5))
			run()
			return
	msg("There is no open door beside you.")

func act_toggle_run() -> void:
	player.running = not player.running
	if player.running:
		player.sneaking = false
	msg("You %s." % ("start running" if player.running else "slow to a walk"))

func act_toggle_sneak() -> void:
	player.sneaking = not player.sneaking
	if player.sneaking:
		player.running = false
	msg("You %s." % ("begin to sneak" if player.sneaking else "stop sneaking"))

func act_pickup(it: Item = null) -> void:
	var here: Array = map.items_at(player.x, player.y)
	if here.is_empty():
		var f: Dictionary = map.feature_at(player.x, player.y)
		if f.get("type", "") == "chest":
			act_interact()
			return
		msg("There is nothing here to pick up.")
		return
	if it == null:
		it = here[0]
	map.take_item(player.x, player.y, it)
	give(player, it)
	msg("You pick up %s." % it.label())
	spend(player, Rules.secs(Rules.c("aPickupSeconds")))
	run()

func act_drop(it: Item, n: int = -1) -> void:
	if n < 0:
		n = it.count
	var d: Item = player.remove_item(it, n)
	map.add_item(player.x, player.y, d)
	msg("You drop %s." % d.label())
	spend(player, Rules.secs(Rules.c("aPickupSeconds")))
	run()

func act_equip(it: Item) -> void:
	if player.is_equipped(it):
		for slot: String in player.equip.keys():
			if player.equip[slot] == it:
				if it.d.get("bound", false):
					msg("You cannot put that down.")
					return
				player.unequip(slot)
		msg("You remove %s." % it.name())
	else:
		if it.slot() == "":
			msg("You cannot equip that.")
			return
		player.equip_item(it)
		msg("You equip %s." % it.name())
	player.clamp_stats()
	spend(player, Rules.secs(Rules.c("aEquipSeconds")))
	run()

## Use / consume an item. Returns a UI request type if a sub-screen is needed.
func act_use(it: Item) -> void:
	match it.type():
		"potion":
			msg("You drink %s." % it.name(), "e0a0c0")
			var effs: Array = []
			for e: Dictionary in it.d["effects"]:
				var c: Dictionary = e.duplicate()
				c["range"] = "self"
				effs.append(c)
			Magic.apply_effects(self, player, player, effs, it.name())
			player.remove_item(it, 1)
			spend(player, Rules.secs(Rules.c("aUseItemSeconds")))
		"ingredient":
			Crafting.eat(self, it)
			spend(player, Rules.secs(Rules.c("aUseItemSeconds")))
		"scroll":
			ui_request = {"type": "cast_item", "item": it}
			return
		"book":
			Progression.read_book(self, it)
			spend(player, Rules.secs(5.0))
		"apparatus":
			ui_request = {"type": "alchemy"}
			return
		"tool":
			if it.d["tool"] == "hammer":
				ui_request = {"type": "repair", "item": it}
			else:
				msg("Walk into a lock or trap to use that.")
			return
		"soulgem":
			if it.soul > 0:
				ui_request = {"type": "recharge", "item": it}
			else:
				msg("The shard is empty. Bind a soul with a Soul Bind spell.")
			return
		_:
			if it.slot() != "":
				if not it.ench.is_empty() and it.ench.get("mode", "") == "use" and player.is_equipped(it):
					ui_request = {"type": "cast_item", "item": it}
					return
				act_equip(it)
				return
			msg("You can't think of a use for %s." % it.name())
			return
	run()

func act_interact() -> void:
	var f: Dictionary = map.feature_at(player.x, player.y)
	if f.is_empty():
		msg("There is nothing here to use.")
		return
	match str(f["type"]):
		"stairs":
			var from_id: String = map.id
			spend(player, Rules.secs(1.0))
			travel(str(f["to"]), from_id)
			run()
		"chest":
			if int(f.get("lock", 0)) > 0 or str(f.get("trap", "")) != "":
				if not Thievery.open_secured(self, f, "chest"):
					run()
					return
			var items: Array = f["items"]
			if items.is_empty():
				msg("The chest is empty.")
			else:
				for it: Item in items:
					map.add_item(player.x, player.y, it)
				msg("You open the chest and spill out its contents (%d things)." % items.size(), "ffff80")
			map.features.erase(map.idx(player.x, player.y))
			spend(player, Rules.secs(1.0))
			run()
		"altar":
			ui_request = {"type": "altar"}

func can_rest() -> String:
	for a: Actor in map.actors:
		if a.side == "hostile" and not a.dead and maxi(absi(a.x - player.x), absi(a.y - player.y)) < 12 \
				and (a.aware or map.is_visible(a.x, a.y)):
			return "You cannot rest with enemies nearby."
	if map.kind == "overworld" and WorldGen.in_town(map, player.x, player.y) and map.get_t(player.x, player.y) != T.PLANK:
		return ""
	return ""

## Rest (sleep) for whole hours. Returns hours actually rested.
func act_rest(hours: int, safe: bool = false) -> int:
	var why: String = can_rest()
	if why != "":
		msg(why, "ff8060")
		return 0
	var done: int = 0
	var per_hour_ticks: int = int(3600.0 / Rules.c("fTimeScale") * Rules.TPS)
	for h: int in hours:
		done += 1
		now += per_hour_ticks
		next_pulse = now + Rules.TPS
		player.hp = minf(player.max_hp(), player.hp + Rules.rest_health_per_hour(player.attr("end")))
		player.mp = minf(player.max_mp(), player.mp + Rules.rest_magicka_per_hour(player.attr("int")))
		player.fp = player.max_fp()
		for a: Actor in map.actors:
			Magic.expire_all_timed(self, a)
			if not a.is_player:
				a.hp = minf(a.max_hp(), a.hp + 0.1 * a.attr("end"))
				a.mp = a.max_mp()
		if not safe and map.dark and rng.chance(0.08):
			var table: Array = []
			for a: Actor in map.actors:
				if a.side == "hostile" and not a.dead:
					table.append(a)
			if not table.is_empty():
				var w: Actor = rng.pick(table)
				var p: Vector2i = map.free_near(player.x + rng.range_i(-4, 4), player.y + rng.range_i(-4, 4), 4)
				if p.x >= 0:
					w.x = p.x
					w.y = p.y
					w.aware = true
					msg("Your rest is interrupted!", "ff6060")
					break
	for a: Actor in map.actors:
		a.next_tick = now + (0 if a.is_player else rng.range_i(10, 150))
	msg("You rest for %d hour%s." % [done, "" if done == 1 else "s"], "a0d0ff")
	if player.pending_levels > 0:
		ui_request = {"type": "levelup"}
	update_fov()
	return done

# ---------------------------------------------------------------- damage / death
func hurt(target: Actor, amount: float, attacker: Actor, verb: String = "") -> void:
	if target.dead or amount <= 0.0:
		return
	target.hp -= amount
	if attacker != null and attacker != target:
		provoke(target, attacker)
	if target.hp <= 0.0:
		kill(target, attacker, verb)

func provoke(target: Actor, attacker: Actor) -> void:
	if target.is_player:
		return
	target.aware = true
	target.mem["unseen"] = 0
	if attacker.is_player or attacker.side == "ally":
		if target.side == "neutral":
			target.side = "hostile"
			if target.kind == "npc":
				Social.crime(self, int(Rules.c("iCrimeAttack")), target)
		elif target.side == "ally" and attacker.is_player:
			target.side = "hostile"

func kill(a: Actor, killer: Actor, _verb: String = "") -> void:
	if a.dead:
		return
	a.dead = true
	if a.is_player:
		game_over = true
		death_msg = "Slain by %s on %s, at level %d." % [killer.name if killer != null and killer != a else "misadventure", clock(), a.level]
		msg("You die...", "ff2020")
		return
	pmsg(a, "%s %s." % [The(a), "is destroyed" if a.d.get("undead", false) or a.d.get("construct", false) else "dies"], "ffd060")
	map.actors.erase(a)
	kills[a.def_id] = int(kills.get(a.def_id, 0)) + 1
	if a.summon_until >= 0:
		return
	var by_player: bool = killer != null and (killer.is_player or killer.side == "ally")
	if by_player and a.kind == "npc" and not a.d.get("hostile", false):
		Social.crime(self, int(Rules.c("iCrimeKilling")), a)
	if by_player and a.has_eff("soul_bind") and int(a.d.get("soul", 0)) > 0:
		Crafting.capture_soul(self, a)
	for it: Item in a.inv:
		if not it.d.get("bound", false):
			map.add_item(a.x, a.y, it)
	if a.gold > 0 and a.d.get("hostile", false):
		map.add_item(a.x, a.y, Item.make("gold", a.gold))
	if a.d.has("loot"):
		for it: Item in roll_table(DB.tables["loot"][a.d["loot"]]):
			map.add_item(a.x, a.y, it)
