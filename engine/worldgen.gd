class_name WorldGen
extends RefCounted
## Seeded procedural generation: the overworld (with handcrafted settlements
## stamped from data) and dungeon interiors.

const T := GameMap.T
const OW_W: int = 144
const OW_H: int = 90
const NATURAL: Array = [T.GRASS, T.TREE, T.SWAMP, T.REEDS, T.ASH, T.ROCK, T.SAND]

static func make_overworld(g: Game) -> GameMap:
	var m := GameMap.new()
	m.id = "overworld"
	m.name = DB.meta["region"]
	m.kind = "overworld"
	m.setup(OW_W, OW_H, T.GRASS)
	var noise := FastNoiseLite.new()
	noise.seed = g.seed_value & 0x7fffffff
	noise.frequency = 0.07
	var noise2 := FastNoiseLite.new()
	noise2.seed = (g.seed_value + 977) & 0x7fffffff
	noise2.frequency = 0.15
	for y: int in OW_H:
		for x: int in OW_W:
			var n: float = noise.get_noise_2d(x, y)
			var n2: float = noise2.get_noise_2d(x, y)
			var coast: float = minf(x - 6.0 - n * 5.0, (OW_H - 5.0 - n * 4.0) - y)
			var t: int = T.GRASS
			if coast < 0.0:
				t = T.DEEP
			elif coast < 2.0:
				t = T.WATER
			elif coast < 5.0:
				t = T.SAND
			elif y < 3 + int(n2 * 2.0) or x > OW_W - 4:
				t = T.ROCK
			else:
				var swampy: float = (y - 46.0) / 20.0 - (x - 66.0) / 30.0 + n
				var ashy: float = (x - 96.0) / 24.0 + (y - 36.0) / 22.0 + n
				if swampy > 0.6 and x < 96:
					t = T.SWAMP
					if n2 > 0.35:
						t = T.WATER
					elif n2 < -0.4:
						t = T.REEDS
					elif n2 > 0.2 and n > 0.1:
						t = T.TREE
				elif ashy > 1.5:
					t = T.ASH
					if n2 > 0.4:
						t = T.ROCK
					elif n2 < -0.55:
						t = T.LAVA
				else:
					if n2 > 0.3 or (n > 0.35 and n2 > 0.0):
						t = T.TREE
					elif n2 < -0.6:
						t = T.ROCK
			m.set_t(x, y, t)
	var anchors: Dictionary = {}
	for tid: String in DB.towns:
		anchors[tid] = _stamp_town(g, m, DB.towns[tid])
	var town_ids: Array = DB.towns.keys()
	for i: int in range(1, town_ids.size()):
		_road(m, anchors[town_ids[i - 1]], anchors[town_ids[i]])
	for did: String in DB.dungeons:
		var dd: Dictionary = DB.dungeons[did]
		var p := Vector2i(int(dd["x"]), int(dd["y"]))
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				m.set_t(p.x + dx, p.y + dy, T.ROAD)
		m.set_t(p.x, p.y, T.DOWN)
		m.features[m.idx(p.x, p.y)] = {"type": "stairs", "to": did + ":1", "name": dd["name"]}
		var best: Vector2i = anchors[town_ids[0]]
		for tid: String in anchors:
			var a: Vector2i = anchors[tid]
			if (a - p).length_squared() < (best - p).length_squared():
				best = a
		_road(m, p + Vector2i(0, 1), best)
	_populate_wild(g, m)
	return m

static func _stamp_town(g: Game, m: GameMap, td: Dictionary) -> Vector2i:
	var ox: int = int(td["x"])
	var oy: int = int(td["y"])
	var tw: int = int(td["w"])
	var th: int = int(td["h"])
	for y: int in th:
		for x: int in tw:
			var edge: bool = x == 0 or y == 0 or x == tw - 1 or y == th - 1
			if td.get("walled", false) and edge:
				m.set_t(ox + x, oy + y, T.WALL)
			else:
				m.set_t(ox + x, oy + y, T.ROAD if ((x * 7 + y * 13) % 5 != 0) else T.GRASS)
	m.labels.append({"x": ox, "y": oy, "w": tw, "h": th, "name": td["name"], "town": td["id"]})
	for b: Dictionary in td["buildings"]:
		var bx: int = ox + int(b["x"])
		var by: int = oy + int(b["y"])
		var bw: int = int(b["w"])
		var bh: int = int(b["h"])
		for y: int in bh:
			for x: int in bw:
				var edge: bool = x == 0 or y == 0 or x == bw - 1 or y == bh - 1
				m.set_t(bx + x, by + y, T.WOOD_WALL if edge else T.PLANK)
		var door := Vector2i(bx + bw / 2, by + bh - 1)
		match str(b["door"]):
			"n": door = Vector2i(bx + bw / 2, by)
			"e": door = Vector2i(bx + bw - 1, by + bh / 2)
			"w": door = Vector2i(bx, by + bh / 2)
		m.set_t(door.x, door.y, T.DOOR)
		m.labels.insert(0, {"x": bx, "y": by, "w": bw, "h": bh, "name": b["name"], "town": td["id"]})
		if b.get("altar", false):
			m.features[m.idx(bx + 2, by + 2)] = {"type": "altar", "name": "altar"}
		var k: int = 0
		for nid: String in b["npcs"]:
			var pos := Vector2i(bx + 2 + (k * 3) % maxi(1, bw - 4), by + 2 + k % maxi(1, bh - 4))
			if m.features.has(m.idx(pos.x, pos.y)):
				pos.x += 1
			var a: Actor = g.spawn("npc:" + nid, m, pos.x, pos.y)
			a.home = pos
			k += 1
	for nid: String in td.get("outdoor", []):
		for attempt: int in 40:
			var px: int = ox + g.rng.range_i(2, tw - 3)
			var py: int = oy + g.rng.range_i(2, th - 3)
			if m.get_t(px, py) in [T.ROAD, T.GRASS] and m.actor_at(px, py) == null:
				var a2: Actor = g.spawn("npc:" + nid, m, px, py)
				a2.home = Vector2i(px, py)
				break
	return Vector2i(ox + tw / 2, oy + th / 2 - (0 if th % 2 == 0 else 0))

static func _road(m: GameMap, a: Vector2i, b: Vector2i) -> void:
	var x: int = a.x
	var y: int = a.y
	var guard: int = 0
	while (x != b.x or y != b.y) and guard < 1000:
		guard += 1
		var dx: int = signi(b.x - x)
		var dy: int = signi(b.y - y)
		if dx != 0 and (dy == 0 or absi(b.x - x) * 2 >= absi(b.y - y) or (x + y) % 3 == 0):
			x += dx
		else:
			y += dy
		_pave(m, x, y)
		_pave(m, x + 1, y)

static func _pave(m: GameMap, x: int, y: int) -> void:
	var t: int = m.get_t(x, y)
	if t in NATURAL or t == T.LAVA:
		m.set_t(x, y, T.ROAD)
	elif t == T.WATER or t == T.DEEP:
		m.set_t(x, y, T.BRIDGE)
	elif t == T.WALL:
		m.set_t(x, y, T.DOOR_OPEN)

static func in_town(m: GameMap, x: int, y: int, margin: int = 0) -> bool:
	for l: Dictionary in m.labels:
		if x >= int(l["x"]) - margin and y >= int(l["y"]) - margin and x < int(l["x"]) + int(l["w"]) + margin \
				and y < int(l["y"]) + int(l["h"]) + margin:
			return true
	return false

static func biome_at(m: GameMap, x: int, y: int) -> String:
	match m.get_t(x, y):
		T.SAND: return "sand"
		T.SWAMP, T.REEDS, T.WATER: return "swamp"
		T.ASH: return "ash"
		T.GRASS, T.ROAD: return "grass"
	return ""

static func _populate_wild(g: Game, m: GameMap) -> void:
	var placed: int = 0
	var tries: int = 0
	while placed < 60 and tries < 4000:
		tries += 1
		var x: int = g.rng.range_i(2, m.w - 3)
		var y: int = g.rng.range_i(2, m.h - 3)
		if not m.walkable(x, y) or in_town(m, x, y, 10) or m.actor_at(x, y) != null:
			continue
		var b: String = biome_at(m, x, y)
		if b == "" or not DB.tables["wild"].has(b):
			continue
		var cid: String = g.rng.pick(DB.tables["wild"][b])
		# keep the dangerous things away from the landing
		var start: Dictionary = DB.towns[DB.meta["start_town"]]
		var dist: float = Vector2(x - float(start["x"]), y - float(start["y"])).length()
		if float(DB.creatures[cid]["level"]) > 2.0 + dist / 14.0:
			continue
		g.spawn(cid, m, x, y)
		placed += 1
	placed = 0
	tries = 0
	while placed < 160 and tries < 6000:
		tries += 1
		var x2: int = g.rng.range_i(2, m.w - 3)
		var y2: int = g.rng.range_i(2, m.h - 3)
		if not m.walkable(x2, y2) or in_town(m, x2, y2, 0):
			continue
		var b2: String = biome_at(m, x2, y2)
		if b2 == "" or not DB.tables["flora"].has(b2) or m.get_t(x2, y2) == T.ROAD:
			continue
		m.add_item(x2, y2, Item.make(g.rng.pick(DB.tables["flora"][b2])))
		placed += 1

# ---------------------------------------------------------------- dungeons
static func make_dungeon(g: Game, dd: Dictionary, depth: int) -> GameMap:
	var m := GameMap.new()
	m.id = "%s:%d" % [dd["id"], depth]
	m.name = "%s, level %d" % [dd["name"], depth]
	m.kind = dd["type"]
	m.depth = depth
	m.dark = true
	var levels: int = int(dd["levels"])
	var floor_t: int = T.FLOOR
	var wall_t: int = T.WALL
	match str(dd["type"]):
		"cave":
			floor_t = T.CAVE_FLOOR; wall_t = T.CAVE_WALL
		"ruin":
			floor_t = T.BRASS_FLOOR; wall_t = T.BRASS_WALL
		"shrine":
			floor_t = T.SHRINE_FLOOR; wall_t = T.SHRINE_WALL
	m.setup(64, 40, wall_t)
	var spots: Array[Vector2i] = []
	if dd["type"] == "cave":
		spots = _carve_cave(g, m, floor_t, wall_t)
	else:
		spots = _carve_rooms(g, m, floor_t, wall_t, depth)
	var start: Vector2i = spots[0]
	# farthest spot from the start becomes the exit / lair
	var df: PackedInt32Array = m.distance_field(start.x, start.y, 999)
	var far: Vector2i = spots[spots.size() - 1]
	var far_d: int = -1
	for s: Vector2i in spots:
		var dv: int = df[m.idx(s.x, s.y)]
		if dv != 9999 and dv > far_d:
			far_d = dv
			far = s
	m.set_t(start.x, start.y, T.UP)
	var up_to: String = "overworld" if depth == 1 else "%s:%d" % [dd["id"], depth - 1]
	m.features[m.idx(start.x, start.y)] = {"type": "stairs", "to": up_to, "name": "way up"}
	if depth < levels:
		m.set_t(far.x, far.y, T.DOWN)
		m.features[m.idx(far.x, far.y)] = {"type": "stairs", "to": "%s:%d" % [dd["id"], depth + 1], "name": "way down"}
	else:
		var bp: Vector2i = m.free_near(far.x, far.y, 4)
		var boss: Actor = g.spawn(str(dd["boss"]), m, bp.x, bp.y)
		boss.boss = true
		var cp: Vector2i = _free_spot_near(m, far, 3)
		var chest: Dictionary = _make_chest(g, dd, depth + 2)
		(chest["items"] as Array).append(Item.make(str(dd["relic"])))
		chest["lock"] = 20 + 15 * levels
		m.features[m.idx(cp.x, cp.y)] = chest
	# chests
	for i: int in g.rng.range_i(2, 4):
		var s2: Vector2i = g.rng.pick(spots)
		var cp2: Vector2i = _free_spot_near(m, s2, 3)
		if cp2.x >= 0 and not m.features.has(m.idx(cp2.x, cp2.y)) and cp2 != start:
			m.features[m.idx(cp2.x, cp2.y)] = _make_chest(g, dd, depth)
	# inhabitants
	var table: Array = DB.tables["spawn"][dd["table"]]
	var count: int = 5 + depth * 2 + g.rng.range_i(0, 3)
	var tries: int = 0
	while count > 0 and tries < 400:
		tries += 1
		var e: Array = g.rng.pick(table)
		if int(e[1]) > depth - 1 and not (levels == 1):
			continue
		var s3: Vector2i = g.rng.pick(spots)
		if (s3 - start).length() < 8.0:
			continue
		var p: Vector2i = m.free_near(s3.x + g.rng.range_i(-2, 2), s3.y + g.rng.range_i(-2, 2), 3)
		if p.x < 0:
			continue
		g.spawn(str(e[0]), m, p.x, p.y)
		count -= 1
	if dd["type"] == "cave":
		for i: int in 8:
			var s4: Vector2i = g.rng.pick(spots)
			var p2: Vector2i = _free_spot_near(m, s4, 4)
			if p2.x >= 0:
				m.add_item(p2.x, p2.y, Item.make(g.rng.pick(DB.tables["flora"]["cave"])))
	return m

static func _free_spot_near(m: GameMap, c: Vector2i, r: int) -> Vector2i:
	for rr: int in range(1, r + 3):
		for dy: int in range(-rr, rr + 1):
			for dx: int in range(-rr, rr + 1):
				var x: int = c.x + dx
				var y: int = c.y + dy
				var t: int = m.get_t(x, y)
				if m.walkable(x, y) and t != T.UP and t != T.DOWN and t != T.DOOR_OPEN \
						and not m.features.has(m.idx(x, y)) and m.actor_at(x, y) == null:
					return Vector2i(x, y)
	return Vector2i(-1, -1)

static func _make_chest(g: Game, dd: Dictionary, depth: int) -> Dictionary:
	var items: Array = g.roll_table(DB.tables["chest"][dd["type"]], 2 + depth / 2)
	var chest: Dictionary = {"type": "chest", "name": "chest", "items": items, "lock": 0, "trap": ""}
	var lvl: int = int(dd["min_level"])
	if g.rng.chance(0.55):
		chest["lock"] = clampi(g.rng.range_i(5, 20) + lvl * 6 + depth * 8, 5, 95)
	if g.rng.chance(0.25):
		chest["trap"] = g.rng.pick(["trap_fire", "trap_frost", "trap_poison", "trap_drain"])
	return chest

static func _carve_rooms(g: Game, m: GameMap, floor_t: int, _wall_t: int, depth: int) -> Array[Vector2i]:
	var rooms: Array[Rect2i] = []
	for attempt: int in 120:
		if rooms.size() >= 11:
			break
		var rw: int = g.rng.range_i(4, 10)
		var rh: int = g.rng.range_i(3, 6)
		var rx: int = g.rng.range_i(2, m.w - rw - 3)
		var ry: int = g.rng.range_i(2, m.h - rh - 3)
		var r := Rect2i(rx, ry, rw, rh)
		var ok: bool = true
		for o: Rect2i in rooms:
			if r.grow(2).intersects(o):
				ok = false
				break
		if ok:
			rooms.append(r)
	var centers: Array[Vector2i] = []
	for r: Rect2i in rooms:
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				m.set_t(x, y, floor_t)
		centers.append(r.position + r.size / 2)
	for i: int in range(1, centers.size()):
		_corridor(g, m, centers[i - 1], centers[i], floor_t)
	if centers.size() > 3:
		_corridor(g, m, centers[0], centers[centers.size() / 2], floor_t)
	# doors where a corridor pierces a room's wall ring
	for r: Rect2i in rooms:
		var ring: Rect2i = r.grow(1)
		for y: int in range(ring.position.y, ring.end.y):
			for x: int in range(ring.position.x, ring.end.x):
				var on_ring: bool = x == ring.position.x or y == ring.position.y or x == ring.end.x - 1 or y == ring.end.y - 1
				if not on_ring or m.get_t(x, y) != floor_t:
					continue
				var horiz: bool = not m.walkable(x - 1, y) and not m.walkable(x + 1, y)
				var vert: bool = not m.walkable(x, y - 1) and not m.walkable(x, y + 1)
				if (horiz or vert) and g.rng.chance(0.6):
					m.set_t(x, y, T.DOOR)
					if g.rng.chance(0.12 + 0.04 * depth):
						var f: Dictionary = {"type": "door", "name": "door", "lock": clampi(g.rng.range_i(10, 30) + depth * 10, 5, 90), "trap": ""}
						if g.rng.chance(0.2):
							f["trap"] = g.rng.pick(["trap_fire", "trap_frost", "trap_drain"])
						m.features[m.idx(x, y)] = f
	return centers

static func _corridor(g: Game, m: GameMap, a: Vector2i, b: Vector2i, floor_t: int) -> void:
	var x: int = a.x
	var y: int = a.y
	var horiz_first: bool = g.rng.chance(0.5)
	for pass_i: int in 2:
		var do_h: bool = (pass_i == 0) == horiz_first
		if do_h:
			while x != b.x:
				x += signi(b.x - x)
				if not m.walkable(x, y):
					m.set_t(x, y, floor_t)
		else:
			while y != b.y:
				y += signi(b.y - y)
				if not m.walkable(x, y):
					m.set_t(x, y, floor_t)

static func _carve_cave(g: Game, m: GameMap, floor_t: int, wall_t: int) -> Array[Vector2i]:
	var best_spots: Array[Vector2i] = []
	for attempt: int in 6:
		var grid: PackedByteArray = PackedByteArray()
		grid.resize(m.w * m.h)
		for y: int in m.h:
			for x: int in m.w:
				var edge: bool = x < 2 or y < 2 or x >= m.w - 2 or y >= m.h - 2
				grid[y * m.w + x] = 1 if (edge or g.rng.chance(0.44)) else 0
		for it: int in 5:
			var ng: PackedByteArray = grid.duplicate()
			for y: int in range(1, m.h - 1):
				for x: int in range(1, m.w - 1):
					var n: int = 0
					for dy: int in range(-1, 2):
						for dx: int in range(-1, 2):
							n += grid[(y + dy) * m.w + x + dx]
					ng[y * m.w + x] = 1 if n >= 5 else 0
			grid = ng
		# largest connected open region
		var seen: PackedInt32Array = PackedInt32Array()
		seen.resize(m.w * m.h)
		seen.fill(0)
		var best_region: Array[int] = []
		var label: int = 0
		for i: int in grid.size():
			if grid[i] == 1 or seen[i] != 0:
				continue
			label += 1
			var region: Array[int] = [i]
			seen[i] = label
			var head: int = 0
			while head < region.size():
				var cur: int = region[head]
				head += 1
				for off: int in [-1, 1, -m.w, m.w]:
					var ni: int = cur + off
					if ni >= 0 and ni < grid.size() and grid[ni] == 0 and seen[ni] == 0:
						seen[ni] = label
						region.append(ni)
			if region.size() > best_region.size():
				best_region = region
		if best_region.size() < 500 and attempt < 5:
			continue
		for i: int in m.tiles.size():
			m.tiles[i] = wall_t
		for i: int in best_region:
			m.tiles[i] = floor_t
		for k: int in 14:
			var c: int = best_region[g.rng.range_i(0, best_region.size() - 1)]
			best_spots.append(Vector2i(c % m.w, c / m.w))
		break
	return best_spots
