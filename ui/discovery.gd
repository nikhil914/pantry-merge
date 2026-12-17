class_name Discovery
extends RefCounted
## Which items the player has made, for the recipe book. Stored as "chain:tier" strings.

var _found: Dictionary = {}


static func key(chain: int, tier: int) -> String:
	return "%d:%d" % [chain, tier]


func from_array(a: Variant) -> void:
	_found.clear()
	if a is Array:
		for v: Variant in a:
			var parts: PackedStringArray = str(v).split(":")
			if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
				_found[key(int(parts[0]), int(parts[1]))] = true


func to_array() -> Array:
	var out: Array = _found.keys()
	out.sort()
	return out


func has(chain: int, tier: int) -> bool:
	return _found.has(key(chain, tier))


## Returns true when the item is new.
func add(chain: int, tier: int) -> bool:
	if chain < 0 or has(chain, tier):
		return false
	_found[key(chain, tier)] = true
	return true


## Adds every item on the board. Returns how many were new.
func seed_from_board(board: MergeBoard) -> int:
	var n: int = 0
	for i: int in board.chain.size():
		if board.chain[i] >= 0 and add(board.chain[i], board.tier[i]):
			n += 1
	return n


func count() -> int:
	return _found.size()


func count_in(chain: int) -> int:
	var n: int = 0
	for k: String in _found:
		if k.begins_with("%d:" % chain):
			n += 1
	return n
