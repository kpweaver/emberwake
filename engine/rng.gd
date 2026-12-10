class_name Rng
extends RefCounted
## Seeded deterministic random source shared by the whole simulation.

var _r := RandomNumberGenerator.new()

func _init(seed_value: int = 1) -> void:
	_r.seed = seed_value
	_r.state = seed_value * 2654435761 + 1

func roll100() -> int:
	return _r.randi_range(0, 99)

func range_i(a: int, b: int) -> int:
	if b < a:
		return a
	return _r.randi_range(a, b)

func range_f(a: float, b: float) -> float:
	return _r.randf_range(a, b)

func unit() -> float:
	return _r.randf()

func chance(p: float) -> bool:
	return _r.randf() < p

func pick(arr: Array) -> Variant:
	if arr.is_empty():
		return null
	return arr[_r.randi_range(0, arr.size() - 1)]

func get_state() -> int:
	return _r.state

func set_state(s: int) -> void:
	_r.state = s
