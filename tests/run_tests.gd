extends SceneTree
## Headless test runner:  godot --headless --path . --script tests/run_tests.gd

var passed: int = 0
var failed: int = 0

func check(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  FAIL: ", what)

func near(a: float, b: float, what: String, eps: float = 0.01) -> void:
	check(absf(a - b) <= eps, "%s (got %s, want %s)" % [what, a, b])

func _init() -> void:
	DB.load_pack()
	for t: String in ["formulas", "scheduler", "progression", "chargen", "combat_stats", "magic", "world", "playthrough",
			"economy", "crafting", "save_load", "determinism"]:
		print("== ", t)
		call("test_" + t)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func build(cls: String = "reaver", race: String = "dalesman") -> Dictionary:
	return {"name": "Tester", "race": race, "omen": "gull", "cls": cls}

func test_formulas() -> void:
	near(Rules.fatigue_term(100, 100), 1.25, "fatigue term full")
	near(Rules.fatigue_term(0, 100), 0.75, "fatigue term empty")
	near(Rules.fatigue_term(50, 100), 1.0, "fatigue term half")
	near(Rules.start_health(45, 50), 47.0, "start health floors")
	near(Rules.health_per_level(50), 5.0, "health per level")
	near(Rules.max_magicka(40, 1.0, 5), 60.0, "magicka with +0.5 mult")
	near(Rules.max_fatigue(40, 40, 40, 40), 160.0, "max fatigue")
	near(Rules.capacity(50), 250.0, "capacity")
	near(Rules.hit_chance(30, 40, 40, 1.25, 0, 0), 52.5, "hit chance")
	near(Rules.evasion(40, 40, 1.25, 0), 15.0, "evasion")
	near(Rules.strength_mult(50), 1.0, "strength 50 is x1")
	near(Rules.strength_mult(100), 1.5, "strength 100 is x1.5")
	near(Rules.weapon_damage(2, 12, 0.5), 7.0, "weapon damage by charge")
	near(Rules.armor_reduce(20, 20), 10.0, "armor halves at AR == damage")
	near(Rules.armor_reduce(10, 1000), 2.5, "armor min mult 0.25")
	near(Rules.armor_piece_rating(10, 30), 10.0, "armor rating at base skill")
	near(Rules.armor_piece_rating(10, 60), 20.0, "armor rating doubles at 60")
	near(Rules.unarmored_rating(100), 65.0, "unarmored 100")
	check(Rules.block_chance(5, 40, 40, 1.0, 90, 50, 50, 1.0) == 10, "block min 10")
	check(Rules.block_chance(100, 100, 50, 1.25, 10, 30, 30, 1.0) == 50, "block max 50")
	near(Rules.hand_damage(50, 1.0), 25.0, "hand to hand max")
	near(Rules.hand_damage(50, 0.0), 5.0, "hand to hand min")
	near(Rules.walk_speed(50, 0), 150.0, "walk speed")
	near(Rules.walk_speed(50, 1.0), 105.0, "walk speed encumbered")
	near(Rules.run_speed(50, 30, 0), 150.0 * 2.05, "run speed")
	near(Rules.sneak_speed(50, 0), 112.5, "sneak speed")
	near(Rules.skill_requirement(30, "major", false), 23.25, "major req")
	near(Rules.skill_requirement(30, "minor", false), 31.0, "minor req")
	near(Rules.skill_requirement(30, "misc", true), 31.0, "misc + spec req")
	check(Rules.attribute_multiplier(0) == 1 and Rules.attribute_multiplier(1) == 2 and Rules.attribute_multiplier(4) == 2, "mult 0-4")
	check(Rules.attribute_multiplier(5) == 3 and Rules.attribute_multiplier(7) == 3, "mult 5-7")
	check(Rules.attribute_multiplier(8) == 4 and Rules.attribute_multiplier(9) == 4 and Rules.attribute_multiplier(14) == 5, "mult 8+")
	# effect cost: ((min+max)*dur + area) * base / 40
	near(Rules.effect_cost(5, 10, 10, 1, 0, false), (20.0 * 1 + 1) * 5.0 / 40.0, "effect cost self", 0.001)
	near(Rules.effect_cost(5, 2, 20, 1, 0, true), ((22.0 + 1) * 5.0 / 40.0) * 1.5, "effect cost target x1.5", 0.001)
	near(Rules.spell_chance(30, 40, 40, 5, 0, 1.25), (60 + 8 + 4 - 5) * 1.25, "spell chance")
	near(Rules.fatigue_regen_per_sec(50, 0), 3.5, "fatigue regen")
	near(Rules.run_fatigue_per_sec(0.5), 6.0, "run fatigue")
	near(Rules.attack_fatigue(0, 20, 1.0), 7.0, "attack fatigue")
	check(Rules.barter_price(100, true, 0, 0) == 100 and Rules.barter_price(100, false, 0, 0) == 50, "barter neutral")
	check(Rules.barter_price(100, true, 40, 0) == 80, "barter buy with advantage")
	check(Rules.armor_weight_class("cuirass", 18) == "light_armor", "cuirass 18 light")
	check(Rules.armor_weight_class("cuirass", 27) == "medium_armor", "cuirass 27 medium")
	check(Rules.armor_weight_class("cuirass", 30) == "heavy_armor", "cuirass 30 heavy")
	check(Rules.armor_weight_class("helm", 3) == "light_armor" and Rules.armor_weight_class("helm", 5) == "heavy_armor", "helm classes")
	near(Rules.lockpick_chance(30, 40, 40, 1.0, 1.25, 20), (8 + 4 + 30) * 1.25 - 20, "lockpick")
	check(Rules.visible_ingredient_effects(14) == 0 and Rules.visible_ingredient_effects(45) == 3 and Rules.visible_ingredient_effects(99) == 4, "visible effects")
	check(Rules.SKILL_IDS.size() == 27, "27 skills")
	check(Rules.move_ticks(256) == 50 and Rules.move_ticks(128) == 100, "move ticks")
	check(Rules.attack_ticks(1.0, 1.0) == 100 and Rules.attack_ticks(2.0, 1.0) == 50 and Rules.attack_ticks(1.0, 0.0) == 50, "attack ticks")

func test_scheduler() -> void:
	var s := Scheduler.new()
	s.add("fast", 0)
	s.add("slow", 0)
	var counts: Dictionary = {"fast": 0, "slow": 0}
	var order: Array = []
	for i: int in 1000:
		var k: String = s.next()
		if s.now >= 10000:
			break
		counts[k] += 1
		if order.size() < 4:
			order.append(k)
		s.spend(k, 40 if k == "fast" else 100)
	check(counts["fast"] == 250 and counts["slow"] == 100, "fast acts 2.5x as often (%s)" % [counts])
	check(order[0] == "fast" and order[1] == "slow", "ties break by insertion order")
	s.add("late", 5)
	check(s.next() != "late" or s.now >= 5, "time never goes backwards")
	var before: int = s.now
	s.next()
	check(s.now >= before, "monotonic")

func test_progression() -> void:
	var g: Game = Game.new_game(7, build())
	var p: Actor = g.player
	check(int(p.skills["long_blade"]) == 30 + 5 + 10, "major + spec + race bonus = 45 (got %d)" % int(p.skills["long_blade"]))
	check(int(p.skills["alchemy"]) == 5, "misc skill starts at 5")
	check(int(p.skills["marksman"]) == 15, "minor non-spec = 15")
	check(int(p.attrs["str"]) == 50, "favoured attribute +10")
	var req: float = Progression.requirement(p, "long_blade")
	near(req, 46 * 0.75 * 0.8, "long blade requirement")
	var uses: int = 0
	while int(p.skills["long_blade"]) == 45 and uses < 1000:
		Progression.use_skill(g, p, "long_blade", "hit")
		uses += 1
	check(uses == int(ceil(req)), "skill rises after ceil(req) hits (%d vs %f)" % [uses, req])
	check(p.level_progress == 1 and int(p.attr_ups["str"]) == 1, "major increase counts toward level + attribute")
	var lp: int = p.level_progress
	Progression.skill_up(g, p, "alchemy")
	check(p.level_progress == lp and int(p.attr_ups["int"]) == 1, "misc increase counts for attribute only")
	Progression.use_skill(g, p, "acrobatics", "jump", 1000.0)
	check(int(p.skills["acrobatics"]) == 5 and float(p.progress.get("acrobatics", 0.0)) == 0.0, "acrobatics does not advance")
	for i: int in 9:
		Progression.skill_up(g, p, "long_blade")
	check(p.pending_levels == 1 and p.level_progress == 0, "10 major/minor increases grant a level")
	var m: Dictionary = Progression.multipliers(p)
	check(int(m["str"]) == 5 and int(m["int"]) == 2 and int(m["agi"]) == 1 and int(m["luc"]) == 1, "attribute multipliers %s" % [m])
	var hp0: float = p.base_hp
	var end0: int = int(p.attrs["end"])
	check(Progression.level_up(g, p, ["str", "end", "luc"]), "level up applies")
	check(p.level == 2 and int(p.attrs["str"]) == 55 and int(p.attrs["end"]) == end0 + 1, "attributes raised by multipliers")
	near(p.base_hp, hp0 + 0.1 * (end0 + 1), "health +10% endurance")
	check(p.attr_ups.is_empty(), "attribute counters reset")
	# no xp from kills
	var lvl: int = p.level
	var rat: Actor = g.spawn("mud_rat", g.map, p.x + 1, p.y)
	g.kill(rat, p)
	check(p.level == lvl and p.pending_levels == 0, "kills grant no experience")

func test_chargen() -> void:
	for rid: String in DB.race_ids:
		for cid: String in DB.class_ids:
			var g: Game = Game.new_game(3, {"name": "T", "race": rid, "omen": DB.omen_ids[0], "cls": cid})
			var p: Actor = g.player
			check(p.hp > 0 and p.max_fp() > 0 and p.skills.size() == 27, "build %s/%s valid" % [rid, cid])
			if rid != DB.race_ids[0]:
				break
	var g2: Game = Game.new_game(3, {"name": "T", "race": "varnic", "omen": "lantern", "cls": "kilnmage"})
	near(g2.player.max_mp(), g2.player.attr("int") * 2.0, "varnic + lantern = 2.0x Int magicka")
	check(g2.player.spells.has("ember_touch") and g2.player.spells.has("cinder_dart"), "starting spells")
	var sum: int = 0
	for rid: String in DB.race_ids:
		sum = 0
		for at: String in Rules.ATTRS:
			sum += int(DB.races[rid]["attrs"][at])
		check(sum == 310, "race %s attributes total 310 (got %d)" % [rid, sum])

func test_combat_stats() -> void:
	var g: Game = Game.new_game(11, build())
	var p: Actor = g.player
	var hits: int = 0
	var n: int = 4000
	var dummy: Actor = g.spawn("shore_crab", g.map, p.x + 1, p.y)
	dummy.aware = true
	var prof: Dictionary = Combat.profile(p)
	var expect: int = 0
	for i: int in n:
		p.fp = p.max_fp()
		dummy.hp = 99999.0
		dummy.fp = 200.0
		dummy.knocked_until = 0
		expect = Combat.to_hit(g, p, dummy, prof)
		var before: float = dummy.hp
		Combat._resolve(g, p, dummy, prof, 1.0, 0.0)
		if dummy.hp < before:
			hits += 1
		p.weapon().condition = float(p.weapon().d["health"])
	var rate: float = 100.0 * hits / n
	check(absf(rate - clampf(expect, 0, 100)) < 3.0, "hit rate %.1f%% matches formula %d%%" % [rate, expect])
	check(int(p.skills["long_blade"]) > 45, "weapon skill grew from use (%d)" % int(p.skills["long_blade"]))
	# time: dagger attacks more often than a warhammer
	check(Rules.attack_ticks(2.5, 1.0) * 2 < Rules.attack_ticks(1.0, 1.0), "fast weapons swing more than twice as often")
	# armor
	var ar0: float = p.armor_rating()
	p.unequip("cuirass")
	check(p.armor_rating() < ar0, "removing cuirass lowers AR")
	check(p.armor_skill_for("cuirass") == "unarmored", "empty slot uses Unarmored")

func test_magic() -> void:
	var g: Game = Game.new_game(5, build("kilnmage", "varnic"))
	var p: Actor = g.player
	var sp: Dictionary = DB.spells["cinder_dart"]
	check(sp["school"] == "destruction", "school derived from effects")
	check(int(sp["cost"]) == roundi(((3 + 12) * 1 + 1) * 5.0 / 40.0 * 1.5), "spell cost auto-calculated (%d)" % int(sp["cost"]))
	var foe: Actor = g.spawn("bone_thrall", g.map, p.x + 3, p.y)
	for x: int in range(p.x, p.x + 4):
		g.map.set_t(x, p.y, GameMap.T.ROAD)
	foe.hp = 5000.0
	foe.base_hp = 5000.0
	var mp0: float = p.mp
	var d0: int = int(p.skills["destruction"])
	var casts: int = 0
	for i: int in 60:
		p.mp = p.max_mp()
		p.fp = p.max_fp()
		if Magic.cast(g, p, "cinder_dart", foe.x, foe.y):
			casts += 1
	check(casts == 60 and foe.hp < 5000.0, "spells land and deal damage")
	check(int(p.skills["destruction"]) > d0, "destruction grows by casting")
	check(mp0 > 0.0, "has magicka")
	# resistance / weakness (bone thrall: weakness to fire 25)
	check(Rules.resisted(10, 0, 25) == 12.5 and Rules.resisted(10, 100, 0) == 0.0, "resist/weakness scaling")
	# duration effects expire in simulated seconds, not actions
	Magic.apply_effects(g, p, p, [{"eff": "shield", "min": 10, "max": 10, "dur": 5}], "test")
	var ar: float = p.armor_rating()
	for i: int in 5:
		Magic.tick_effects(g, p)
	check(p.armor_rating() < ar, "timed effect expires after its duration")
	# summon
	var n0: int = g.map.actors.size()
	Magic.apply_effects(g, p, p, [{"eff": "summon", "arg": "bone_thrall", "dur": 10}], "test")
	check(g.map.actors.size() == n0 + 1 and g.map.actors[g.map.actors.size() - 1].side == "ally", "summon creates an ally")

func test_world() -> void:
	var g: Game = Game.new_game(21, build())
	var m: GameMap = g.map
	var df: PackedInt32Array = m.distance_field(g.player.x, g.player.y, 9999)
	for did: String in DB.dungeons:
		var dd: Dictionary = DB.dungeons[did]
		check(df[m.idx(int(dd["x"]), int(dd["y"]))] < 9999, "dungeon %s reachable overland" % did)
		for depth: int in range(1, int(dd["levels"]) + 1):
			var dm: GameMap = g.get_map("%s:%d" % [did, depth])
			var up := Vector2i(-1, -1)
			var down := Vector2i(-1, -1)
			for k: int in dm.features:
				if dm.features[k].get("type", "") == "stairs":
					if dm.tiles[k] == GameMap.T.UP:
						up = Vector2i(k % dm.w, k / dm.w)
					else:
						down = Vector2i(k % dm.w, k / dm.w)
			check(up.x >= 0, "%s:%d has a way up" % [did, depth])
			var ddf: PackedInt32Array = dm.distance_field(up.x, up.y, 9999)
			if depth < int(dd["levels"]):
				check(down.x >= 0 and ddf[dm.idx(down.x, down.y)] < 9999, "%s:%d way down reachable" % [did, depth])
			else:
				var boss: Actor = null
				for a: Actor in dm.actors:
					if a.boss:
						boss = a
				check(boss != null and ddf[dm.idx(boss.x, boss.y)] < 9999, "%s boss reachable" % did)
	var npcs: int = 0
	for a: Actor in m.actors:
		if a.kind == "npc":
			npcs += 1
			check(m.walkable(a.x, a.y), "npc %s stands on walkable ground" % a.name)
	check(npcs >= 20, "settlements are populated (%d)" % npcs)

## A simple bot plays: walks to the first dungeon and fights through it.
func test_playthrough() -> void:
	var g: Game = Game.new_game(42, build())
	var p: Actor = g.player
	p.running = true
	var dd: Dictionary = DB.dungeons["wreckers_grotto"]
	var steps: int = 0
	var t0: int = g.now
	while not g.game_over and steps < 3000 and g.map.id == "overworld":
		steps += 1
		if not _bot_step(g, Vector2i(int(dd["x"]), int(dd["y"]))):
			break
		if p.x == int(dd["x"]) and p.y == int(dd["y"]):
			g.act_interact()
	check(g.map.id == "wreckers_grotto:1" or g.game_over, "bot reached the grotto (%s after %d steps)" % [g.map.id, steps])
	check(g.now > t0, "time advanced (%s)" % g.clock())
	check(int(p.skills["athletics"]) >= 35 or float(p.progress.get("athletics", 0)) > 0.0, "athletics trained by running")
	var kills0: int = 0
	for k: String in g.kills:
		kills0 += int(g.kills[k])
	steps = 0
	p.running = false
	while not g.game_over and steps < 1500:
		steps += 1
		p.hp = maxf(p.hp, 40.0)  # keep the bot alive: we are testing the loop, not balance
		var foe: Actor = null
		var bd: int = 999
		for a: Actor in g.map.actors:
			if a.side == "hostile" and not a.dead:
				var d: int = maxi(absi(a.x - p.x), absi(a.y - p.y))
				if d < bd:
					bd = d
					foe = a
		if foe == null:
			break
		if not _bot_step(g, Vector2i(foe.x, foe.y)):
			g.act_wait()
	var kills1: int = 0
	for k: String in g.kills:
		kills1 += int(g.kills[k])
	check(kills1 > kills0, "bot fought and killed in the dungeon (%d kills, %d turns)" % [kills1 - kills0, steps])
	print("  log tail: ", g.log[g.log.size() - 1][0])

func _bot_step(g: Game, goal: Vector2i) -> bool:
	var p: Actor = g.player
	var df: PackedInt32Array = g.map.distance_field(goal.x, goal.y, 9999)
	var best := Vector2i(0, 0)
	var bv: int = df[g.map.idx(p.x, p.y)]
	if bv == 9999:
		# goal tile itself may be blocked by an actor: fall back to greedy
		best = Vector2i(signi(goal.x - p.x), signi(goal.y - p.y))
	else:
		for dv: Vector2i in GameMap.DIRS:
			var v: int = df[g.map.idx(p.x + dv.x, p.y + dv.y)]
			if v < bv:
				bv = v
				best = dv
	if best == Vector2i(0, 0):
		return false
	var before := Vector3i(p.x, p.y, g.now)
	g.act_move(best.x, best.y)
	g.ui_request = {}
	if Vector3i(p.x, p.y, g.now) == before:
		g.act_wait()
	return true

func test_economy() -> void:
	var g: Game = Game.new_game(9, build("factor"))
	var p: Actor = g.player
	var merchant: Actor = null
	for a: Actor in g.map.actors:
		if a.def_id == "trader_mirelle":
			merchant = a
	check(merchant != null, "merchant exists")
	Social.restock(g, merchant)
	check(merchant.stock.size() > 5, "merchant has stock")
	var it: Item = merchant.stock[0]
	var buy: int = Social.price(g, merchant, 100, true)
	var sell: int = Social.price(g, merchant, 100, false)
	check(buy > sell, "buy price above sell price (%d / %d)" % [buy, sell])
	p.gold = 1000
	check(Social.buy(g, merchant, it, 1), "can buy")
	var d0: int = Social.disposition(g, merchant)
	for i: int in 30:
		Social.persuade(g, merchant, "admire")
	check(Social.disposition(g, merchant) != d0, "persuasion moves disposition")
	var trainer: Actor = null
	for a: Actor in g.map.actors:
		if a.def_id == "old_brann":
			trainer = a
	var s0: int = int(p.skills["block"])
	p.gold = 5000
	check(Social.train(g, trainer, "block") and int(p.skills["block"]) == s0 + 1, "training raises a skill")
	# quests + factions
	var hesk: Actor = null
	for a: Actor in g.map.actors:
		if a.def_id == "warden_hesk":
			hesk = a
	Social.join_or_advance(g, "reach_wardens")
	Social.quest_talk(g, hesk)
	check(g.quests.get("q_wreckers", "") == "active", "quest accepted")
	g.kills["wrecker_chief"] = 1
	Social.quest_talk(g, hesk)
	check(g.quests["q_wreckers"] == "done" and int(p.faction_rep["reach_wardens"]) == 10, "quest completed and rewarded")

func test_crafting() -> void:
	var g: Game = Game.new_game(13, build("wayfarer", "fenwalker"))
	var p: Actor = g.player
	p.skills["alchemy"] = 80
	var a: Item = Item.make("marsh_lily", 5)
	var b: Item = Item.make("sedge_root", 5)
	p.inv.append(a)
	p.inv.append(b)
	check(Crafting.shared_effects([a, b]).has("restore_health|"), "shared effect detected")
	var pot: Item = Crafting.brew(g, [a, b])
	check(pot != null and pot.type() == "potion", "potion brewed")
	check(a.count == 4, "ingredients consumed")
	# security
	p.add_item(Item.make("lockpick_master"))
	p.skills["security"] = 90
	var f: Dictionary = {"type": "chest", "lock": 30, "trap": "", "items": []}
	var tries: int = 0
	while int(f["lock"]) > 0 and tries < 50:
		Thievery.open_secured(g, f, "chest")
		tries += 1
	check(int(f["lock"]) == 0, "lock picked")
	check(int(p.skills["security"]) >= 90, "security intact")
	# enchanting
	var gem: Item = Item.make("soulgem_common")
	gem.soul = 100
	gem.soul_name = "test"
	p.inv.append(gem)
	var ring: Item = Item.make("ring_silver")
	p.inv.append(ring)
	p.skills["enchant"] = 100
	var ok: bool = false
	for i: int in 5:
		if not p.inv.has(gem):
			gem = Item.make("soulgem_common")
			gem.soul = 100
			p.inv.append(gem)
		ok = Crafting.enchant(g, ring, gem, "use", [{"eff": "restore_health", "min": 5, "max": 5, "dur": 1}])
		if ok:
			break
	check(ok and not ring.ench.is_empty(), "item enchanted")
	# repair
	var sw: Item = Item.make("iron_longsword")
	sw.condition = 100.0
	p.inv.append(sw)
	p.skills["armorer"] = 90
	var h: Item = Item.make("hammer_master")
	p.inv.append(h)
	for i: int in 5:
		Crafting.repair(g, h, sw)
	check(sw.condition > 100.0, "repair restores condition")

func test_save_load() -> void:
	var g: Game = Game.new_game(77, build())
	for i: int in 20:
		g.act_move(1, 0)
		g.ui_request = {}
	g.get_map("wreckers_grotto:1")
	var path: String = "user://test_save.json"
	check(SaveGame.save(g, path), "save written")
	var g2: Game = SaveGame.load_game(path)
	check(g2 != null, "save loads")
	if g2 != null:
		check(g2.player.x == g.player.x and g2.player.y == g.player.y and g2.now == g.now, "position and time restored")
		check(g2.maps.size() == g.maps.size() and g2.map.actors.size() == g.map.actors.size(), "maps and actors restored")
		check(g2.player.inv.size() == g.player.inv.size() and g2.player.equip.size() == g.player.equip.size(), "inventory restored")
		g2.act_wait()
		check(g2.now > g.now, "loaded game keeps running")
	SaveGame.delete(path)

func test_determinism() -> void:
	var sig: Array = []
	for run_i: int in 2:
		var g: Game = Game.new_game(1234, build())
		for i: int in 150:
			g.act_move([1, 0, -1, 1][i % 4], [0, 1, 0, -1][(i / 3) % 4])
			g.ui_request = {}
		var s: String = "%d|%d|%d|%d|%d" % [g.now, g.player.x, g.player.y, int(g.player.hp * 100), g.rng.roll100()]
		sig.append(s)
	check(sig[0] == sig[1], "same seed and inputs give identical results (%s vs %s)" % [sig[0], sig[1]])
