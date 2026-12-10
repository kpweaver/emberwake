class_name Scheduler
extends RefCounted
## Deterministic integer-tick action scheduler.
## Every entry has an absolute tick at which it next acts. The entry with the
## lowest tick acts next; ties break on insertion order. No floats are used.

var now: int = 0
var _ticks: Dictionary = {}   # key -> next tick
var _order: Dictionary = {}   # key -> insertion sequence
var _seq: int = 0

func add(key: Variant, at_tick: int) -> void:
	_ticks[key] = at_tick
	if not _order.has(key):
		_order[key] = _seq
		_seq += 1

func remove(key: Variant) -> void:
	_ticks.erase(key)
	_order.erase(key)

func has(key: Variant) -> bool:
	return _ticks.has(key)

func tick_of(key: Variant) -> int:
	return _ticks[key]

func size() -> int:
	return _ticks.size()

## Returns the key that acts next (without removing it) and advances `now`.
func next() -> Variant:
	var best: Variant = null
	var best_t: int = 0
	var best_o: int = 0
	for k: Variant in _ticks:
		var t: int = _ticks[k]
		var o: int = _order[k]
		if best == null or t < best_t or (t == best_t and o < best_o):
			best = k
			best_t = t
			best_o = o
	if best != null and best_t > now:
		now = best_t
	return best

## Charge `cost` ticks to the entry: it next acts at now + cost.
func spend(key: Variant, cost: int) -> void:
	_ticks[key] = now + maxi(cost, 1)
