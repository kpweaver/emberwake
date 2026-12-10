class_name Item
extends RefCounted
## One stack of items. `d` is the (shared) definition dictionary.

var d: Dictionary = {}
var count: int = 1
var condition: float = -1.0   # weapon/armor health, or remaining tool uses
var charge: float = -1.0
var ench: Dictionary = {}     # {mode:"strike"|"use"|"constant", effects:[...], cost, max_charge}
var custom: bool = false      # definition is unique to this stack (crafted)
var soul: int = 0
var soul_name: String = ""
var stolen: bool = false

static func make(id: String, n: int = 1) -> Item:
	var it := Item.new()
	if not DB.items.has(id):
		push_error("Unknown item " + id)
		id = "gold_trinket"
	it.d = DB.items[id]
	it.count = n
	it._init_state()
	return it

static func make_custom(def: Dictionary, n: int = 1) -> Item:
	var it := Item.new()
	it.d = def
	it.custom = true
	it.count = n
	it._init_state()
	return it

func _init_state() -> void:
	if d.has("health"):
		condition = float(d["health"])
	elif d.has("uses"):
		condition = float(d["uses"])
	if d.has("ench"):
		ench = (d["ench"] as Dictionary).duplicate(true)
		charge = float(ench.get("max_charge", 0))

func id() -> String:
	return d["id"]

func type() -> String:
	return d["type"]

func name() -> String:
	var n: String = d["name"]
	if soul > 0:
		n += " (%s)" % soul_name
	return n

func label() -> String:
	var n: String = name()
	if count > 1:
		n = "%d %s" % [count, n]
	return n

func weight() -> float:
	return float(d.get("weight", 0.0))

func cond_ratio() -> float:
	if not d.has("health") or float(d["health"]) <= 0.0:
		return 1.0
	return clampf(condition / float(d["health"]), 0.0, 1.0)

func value() -> int:
	var v: float = float(d.get("value", 1))
	if d.has("health"):
		v *= cond_ratio()
	if soul > 0:
		v += soul * 2
	if not ench.is_empty() and not d.has("ench"):
		v += float(ench.get("points", 0)) * 20.0
	return maxi(1, int(v))

func stackable() -> bool:
	return not custom and not d.has("health") and not d.has("uses") and ench.is_empty() and soul == 0

func can_stack_with(o: Item) -> bool:
	return stackable() and o.stackable() and o.d == d and o.stolen == stolen

func slot() -> String:
	var t: String = type()
	if t == "weapon":
		return "weapon"
	if t == "ammo":
		return "ammo"
	if t == "light":
		return "light"
	return d.get("slot", "")

func glyph() -> String:
	if d.has("glyph"):
		return d["glyph"]
	return {"weapon": ")", "ammo": "/", "armor": "[", "clothing": "\"", "potion": "!", "scroll": "?",
		"ingredient": "%", "tool": "(", "apparatus": "(", "book": "+", "soulgem": "*", "light": "~",
		"misc": "*", "key": "-"}.get(type(), "*")

func color() -> String:
	if d.has("color"):
		return d["color"]
	return {"weapon": "c8c8d0", "ammo": "c8b080", "armor": "a0a8c0", "clothing": "c080c0", "potion": "e06090",
		"scroll": "f0f0c0", "ingredient": "80c060", "tool": "b0a070", "apparatus": "b0a070", "book": "c09050",
		"soulgem": "a0e0ff", "light": "ffb040", "misc": "d0d060", "key": "e0c040"}.get(type(), "ffffff")

func split(n: int) -> Item:
	var o := Item.new()
	o.d = d
	o.custom = custom
	o.count = n
	o.condition = condition
	o.charge = charge
	o.ench = ench.duplicate(true)
	o.soul = soul
	o.soul_name = soul_name
	o.stolen = stolen
	count -= n
	return o

func to_dict() -> Dictionary:
	var o: Dictionary = {"n": count, "c": condition, "ch": charge, "s": soul, "sn": soul_name, "st": stolen}
	if custom:
		o["def"] = d
	else:
		o["id"] = d["id"]
	if not ench.is_empty():
		o["e"] = ench
	return o

static func from_dict(o: Dictionary) -> Item:
	var it := Item.new()
	if o.has("def"):
		it.d = o["def"]
		it.custom = true
	else:
		it.d = DB.items.get(o["id"], DB.items["gold_trinket"])
	it.count = int(o["n"])
	it.condition = float(o["c"])
	it.charge = float(o["ch"])
	it.soul = int(o["s"])
	it.soul_name = o["sn"]
	it.stolen = o.get("st", false)
	it.ench = o.get("e", {})
	return it
