class_name Term
extends RefCounted
## A character-cell buffer: the whole interface is drawn into this, then the
## Control paints it with a monospaced system font. No image assets are used.

var cols: int
var rows: int
var ch: PackedStringArray
var fg: PackedColorArray
var bg: PackedColorArray
static var _cache: Dictionary = {}

func _init(c: int, r: int) -> void:
	cols = c
	rows = r
	ch.resize(c * r)
	fg.resize(c * r)
	bg.resize(c * r)
	clear()

static func col(hex: String) -> Color:
	if not _cache.has(hex):
		_cache[hex] = Color.html(hex)
	return _cache[hex]

func clear() -> void:
	for i: int in cols * rows:
		ch[i] = " "
		fg[i] = Color.WHITE
		bg[i] = Color.BLACK

func put(x: int, y: int, c: String, color: Color, back: Color = Color.BLACK) -> void:
	if x < 0 or y < 0 or x >= cols or y >= rows:
		return
	var i: int = y * cols + x
	ch[i] = c
	fg[i] = color
	bg[i] = back

func text(x: int, y: int, s: String, hex: String = "c8c8c8", max_w: int = -1) -> void:
	var color: Color = col(hex)
	var n: int = s.length() if max_w < 0 else mini(s.length(), max_w)
	for i: int in n:
		put(x + i, y, s[i], color)

func fill(x: int, y: int, w: int, h: int, back: Color = Color.BLACK) -> void:
	for yy: int in range(y, y + h):
		for xx: int in range(x, x + w):
			put(xx, yy, " ", Color.WHITE, back)

func bar(x: int, y: int, w: int, frac: float, hex: String, label: String) -> void:
	var filled: int = int(round(clampf(frac, 0.0, 1.0) * w))
	var c: Color = col(hex)
	for i: int in w:
		var chr: String = label[i] if i < label.length() else " "
		put(x + i, y, chr, Color.WHITE if i < filled else c.lightened(0.3), c.darkened(0.25) if i < filled else c.darkened(0.8))

static func wrap(s: String, width: int) -> PackedStringArray:
	var out: PackedStringArray = []
	for para: String in s.split("\n"):
		var line: String = ""
		for word: String in para.split(" "):
			if line.length() + word.length() + 1 > width and line != "":
				out.append(line)
				line = word
			else:
				line = word if line == "" else line + " " + word
		out.append(line)
	return out
