class_name MergeBoard
extends RefCounted
## Grid of items. A cell holds an item (chain, tier), the crate, or nothing.

enum Move { NONE, MOVED, MERGED, SWAPPED }

const EMPTY: int = -1
const CRATE: int = -2

var w: int
var h: int
var chain: PackedInt32Array = PackedInt32Array()
var tier: PackedInt32Array = PackedInt32Array()
## Highest tier index per chain.
var max_tier: PackedInt32Array = PackedInt32Array()


func _init(width: int, height: int, top_tiers: PackedInt32Array) -> void:
	w = width
	h = height
	max_tier = top_tiers
	chain.resize(w * h)
	chain.fill(EMPTY)
	tier.resize(w * h)
	tier.fill(0)


func idx(c: Vector2i) -> int:
	return c.y * w + c.x


func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


func chain_at(c: Vector2i) -> int:
	return chain[idx(c)]


func tier_at(c: Vector2i) -> int:
	return tier[idx(c)]


func put(c: Vector2i, ch: int, t: int) -> void:
	chain[idx(c)] = ch
	tier[idx(c)] = t


func clear(c: Vector2i) -> void:
	put(c, EMPTY, 0)


func is_empty(c: Vector2i) -> bool:
	return chain_at(c) == EMPTY


func is_item(c: Vector2i) -> bool:
	return chain_at(c) >= 0


func can_merge(a: Vector2i, b: Vector2i) -> bool:
	return a != b and is_item(a) and is_item(b) and chain_at(a) == chain_at(b) and tier_at(a) == tier_at(b) and tier_at(a) < max_tier[chain_at(a)]


func move(a: Vector2i, b: Vector2i) -> Move:
	if a == b or not inside(a) or not inside(b) or is_empty(a):
		return Move.NONE
	if can_merge(a, b):
		put(b, chain_at(b), tier_at(b) + 1)
		clear(a)
		return Move.MERGED
	if is_empty(b):
		put(b, chain_at(a), tier_at(a))
		clear(a)
		return Move.MOVED
	var ch: int = chain_at(b)
	var t: int = tier_at(b)
	put(b, chain_at(a), tier_at(a))
	put(a, ch, t)
	return Move.SWAPPED


## Closest empty cell by grid distance, ties broken by reading order. (-1, -1) when full.
func nearest_empty(from: Vector2i) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_d: int = 1 << 30
	for y: int in h:
		for x: int in w:
			var c: Vector2i = Vector2i(x, y)
			if not is_empty(c):
				continue
			var d: int = absi(c.x - from.x) + absi(c.y - from.y)
			if d < best_d:
				best_d = d
				best = c
	return best


func find(ch: int, t: int, skip: Array[Vector2i] = []) -> Vector2i:
	for y: int in h:
		for x: int in w:
			var c: Vector2i = Vector2i(x, y)
			if chain_at(c) == ch and tier_at(c) == t and not skip.has(c):
				return c
	return Vector2i(-1, -1)


func count_items() -> int:
	var n: int = 0
	for v: int in chain:
		if v >= 0:
			n += 1
	return n
