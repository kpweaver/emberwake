class_name GameMap
extends RefCounted
## A single persistent level: terrain, features, items and actors.

enum T { VOID, FLOOR, WALL, DOOR, DOOR_OPEN, WATER, DEEP, GRASS, TREE, SWAMP, ROAD, SAND, ASH, ROCK,
	DOWN, UP, CAVE_FLOOR, CAVE_WALL, BRASS_FLOOR, BRASS_WALL, SHRINE_FLOOR, SHRINE_WALL, REEDS, BRIDGE, LAVA, WOOD_WALL, PLANK }

## glyph, colour, walkable, transparent, move cost multiplier
const INFO: Dictionary = {
	T.VOID: [" ", "000000", false, false, 1.0], T.FLOOR: [".", "8a8478", true, true, 1.0],
	T.WALL: ["#", "9a9488", false, false, 1.0], T.DOOR: ["+", "c08040", false, false, 1.0],
	T.DOOR_OPEN: ["'", "c08040", true, true, 1.0], T.WATER: ["~", "4a90d0", true, true, 2.0],
	T.DEEP: ["~", "2050a0", false, true, 1.0], T.GRASS: ["\"", "5a9a48", true, true, 1.0],
	T.TREE: ["T", "2f7a3a", false, false, 1.0], T.SWAMP: [",", "6a7a3a", true, true, 1.5],
	T.ROAD: [".", "c0a070", true, true, 1.0], T.SAND: [".", "d8c890", true, true, 1.0],
	T.ASH: [".", "787070", true, true, 1.0], T.ROCK: ["^", "807868", false, false, 1.0],
	T.DOWN: [">", "ffffff", true, true, 1.0], T.UP: ["<", "ffffff", true, true, 1.0],
	T.CAVE_FLOOR: [".", "7a6a58", true, true, 1.0], T.CAVE_WALL: ["#", "5a4a3a", false, false, 1.0],
	T.BRASS_FLOOR: [".", "a08040", true, true, 1.0], T.BRASS_WALL: ["#", "c8a040", false, false, 1.0],
	T.SHRINE_FLOOR: [".", "804060", true, true, 1.0], T.SHRINE_WALL: ["#", "a03050", false, false, 1.0],
	T.REEDS: ["|", "8aa850", true, false, 1.5], T.BRIDGE: ["=", "a07040", true, true, 1.0],
	T.LAVA: ["~", "ff5010", false, true, 1.0], T.WOOD_WALL: ["#", "a07848", false, false, 1.0],
	T.PLANK: [".", "b08858", true, true, 1.0]}

const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0),
	Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1)]

var id: String = ""
var name: String = ""
var kind: String = "overworld"
var depth: int = 0
var dark: bool = false
var w: int = 0
var h: int = 0
var tiles: PackedByteArray = PackedByteArray()
var explored: PackedByteArray = PackedByteArray()
var visible: PackedByteArray = PackedByteArray()
var actors: Array[Actor] = []
var items: Dictionary = {}      # cell index -> Array of Item
var features: Dictionary = {}   # cell index -> Dictionary
var labels: Array = []          # [{x,y,w,h,name}] named areas

func setup(width: int, height: int, fill: int) -> void:
	w = width
	h = height
	tiles.resize(w * h)
	tiles.fill(fill)
	explored.resize(w * h)
	explored.fill(0)
	visible.resize(w * h)
	visible.fill(0)

func idx(x: int, y: int) -> int:
	return y * w + x

func inb(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h

func get_t(x: int, y: int) -> int:
	if not inb(x, y):
		return T.VOID
	return tiles[y * w + x]

func set_t(x: int, y: int, t: int) -> void:
	if inb(x, y):
		tiles[y * w + x] = t

func walkable(x: int, y: int) -> bool:
	return inb(x, y) and INFO[tiles[y * w + x]][2]

func transparent(x: int, y: int) -> bool:
	return inb(x, y) and INFO[tiles[y * w + x]][3]

func cost_mult(x: int, y: int) -> float:
	return INFO[get_t(x, y)][4]

func actor_at(x: int, y: int) -> Actor:
	for a: Actor in actors:
		if a.x == x and a.y == y and not a.dead:
			return a
	return null

func feature_at(x: int, y: int) -> Dictionary:
	return features.get(idx(x, y), {})

func items_at(x: int, y: int) -> Array:
	return items.get(idx(x, y), [])

func add_item(x: int, y: int, it: Item) -> void:
	var k: int = idx(x, y)
	if not items.has(k):
		items[k] = []
	for o: Item in items[k]:
		if o.can_stack_with(it):
			o.count += it.count
			return
	(items[k] as Array).append(it)

func take_item(x: int, y: int, it: Item) -> void:
	var k: int = idx(x, y)
	if items.has(k):
		(items[k] as Array).erase(it)
		if (items[k] as Array).is_empty():
			items.erase(k)

func area_name(x: int, y: int) -> String:
	for l: Dictionary in labels:
		if x >= int(l["x"]) and y >= int(l["y"]) and x < int(l["x"]) + int(l["w"]) and y < int(l["y"]) + int(l["h"]):
			return l["name"]
	return name

func free_near(x: int, y: int, radius: int = 3) -> Vector2i:
	for r: int in range(0, radius + 1):
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				if walkable(x + dx, y + dy) and actor_at(x + dx, y + dy) == null:
					return Vector2i(x + dx, y + dy)
	return Vector2i(-1, -1)

# ---------------------------------------------------------------- line of sight
func los(x0: int, y0: int, x1: int, y1: int) -> bool:
	var dx: int = absi(x1 - x0)
	var dy: int = absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx - dy
	var x: int = x0
	var y: int = y0
	while not (x == x1 and y == y1):
		if not (x == x0 and y == y0) and not transparent(x, y):
			return false
		var e2: int = 2 * err
		if e2 > -dy:
			err -= dy
			x += sx
		if e2 < dx:
			err += dx
			y += sy
	return true

func line(x0: int, y0: int, x1: int, y1: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var dx: int = absi(x1 - x0)
	var dy: int = absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx - dy
	var x: int = x0
	var y: int = y0
	while not (x == x1 and y == y1):
		var e2: int = 2 * err
		if e2 > -dy:
			err -= dy
			x += sx
		if e2 < dx:
			err += dx
			y += sy
		out.append(Vector2i(x, y))
	return out

# ---------------------------------------------------------------- field of view (recursive shadowcasting)
const _MULT: Array = [[1, 0, 0, -1, -1, 0, 0, 1], [0, 1, -1, 0, 0, -1, 1, 0],
	[0, 1, 1, 0, 0, -1, -1, 0], [1, 0, 0, 1, -1, 0, 0, -1]]

func compute_fov(px: int, py: int, radius: int) -> void:
	visible.fill(0)
	_see(px, py)
	for oct: int in 8:
		_cast(px, py, 1, 1.0, 0.0, radius, _MULT[0][oct], _MULT[1][oct], _MULT[2][oct], _MULT[3][oct])

func _see(x: int, y: int) -> void:
	if inb(x, y):
		visible[y * w + x] = 1
		explored[y * w + x] = 1

func _cast(cx: int, cy: int, row: int, start: float, end: float, radius: int, xx: int, xy: int, yx: int, yy: int) -> void:
	if start < end:
		return
	var r2: int = radius * radius
	var new_start: float = start
	for j: int in range(row, radius + 1):
		var dx: int = -j - 1
		var dy: int = -j
		var blocked: bool = false
		while dx <= 0:
			dx += 1
			var mx: int = cx + dx * xx + dy * xy
			var my: int = cy + dx * yx + dy * yy
			var l_slope: float = (dx - 0.5) / (dy + 0.5)
			var r_slope: float = (dx + 0.5) / (dy - 0.5)
			if start < r_slope:
				continue
			if end > l_slope:
				break
			if dx * dx + dy * dy <= r2:
				_see(mx, my)
			if blocked:
				if not transparent(mx, my):
					new_start = r_slope
					continue
				blocked = false
				start = new_start
			elif not transparent(mx, my) and j < radius:
				blocked = true
				_cast(cx, cy, j + 1, start, l_slope, radius, xx, xy, yx, yy)
				new_start = r_slope
		if blocked:
			break

func is_visible(x: int, y: int) -> bool:
	return inb(x, y) and visible[y * w + x] == 1

# ---------------------------------------------------------------- distance field (BFS, 8-way)
func distance_field(sx: int, sy: int, max_dist: int) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(w * h)
	dist.fill(9999)
	var queue: Array[int] = [idx(sx, sy)]
	dist[idx(sx, sy)] = 0
	var head: int = 0
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		var cd: int = dist[cur]
		if cd >= max_dist:
			continue
		var cx: int = cur % w
		var cy: int = cur / w
		for dv: Vector2i in DIRS:
			var nx: int = cx + dv.x
			var ny: int = cy + dv.y
			if not inb(nx, ny):
				continue
			var ni: int = ny * w + nx
			if dist[ni] != 9999:
				continue
			var t: int = tiles[ni]
			if INFO[t][2] or t == T.DOOR:
				dist[ni] = cd + 1
				queue.append(ni)
	return dist

# ---------------------------------------------------------------- persistence
func to_dict() -> Dictionary:
	var its: Dictionary = {}
	for k: int in items:
		var arr: Array = []
		for it: Item in items[k]:
			arr.append(it.to_dict())
		its[str(k)] = arr
	var feats: Dictionary = {}
	for k: int in features:
		var f: Dictionary = (features[k] as Dictionary).duplicate()
		if f.has("items"):
			var arr2: Array = []
			for it: Item in f["items"]:
				arr2.append(it.to_dict())
			f["items"] = arr2
		feats[str(k)] = f
	var acts: Array = []
	for a: Actor in actors:
		if not a.is_player and not a.dead:
			acts.append(a.to_dict())
	return {"id": id, "name": name, "kind": kind, "depth": depth, "dark": dark, "w": w, "h": h,
		"tiles": Marshalls.raw_to_base64(tiles), "explored": Marshalls.raw_to_base64(explored),
		"items": its, "features": feats, "actors": acts, "labels": labels}

static func from_dict(o: Dictionary) -> GameMap:
	var m := GameMap.new()
	m.id = o["id"]; m.name = o["name"]; m.kind = o["kind"]; m.depth = int(o["depth"]); m.dark = o["dark"]
	m.w = int(o["w"]); m.h = int(o["h"])
	m.tiles = Marshalls.base64_to_raw(o["tiles"])
	m.explored = Marshalls.base64_to_raw(o["explored"])
	m.visible.resize(m.w * m.h)
	m.visible.fill(0)
	for k: String in o["items"]:
		var arr: Array = []
		for io: Dictionary in o["items"][k]:
			arr.append(Item.from_dict(io))
		m.items[int(k)] = arr
	for k: String in o["features"]:
		var f: Dictionary = o["features"][k]
		if f.has("items"):
			var arr2: Array = []
			for io: Dictionary in f["items"]:
				arr2.append(Item.from_dict(io))
			f["items"] = arr2
		m.features[int(k)] = f
	for ao: Dictionary in o["actors"]:
		m.actors.append(Actor.from_dict(ao))
	m.labels = o["labels"]
	return m
