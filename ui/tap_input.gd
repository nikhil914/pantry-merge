class_name TapInput
extends RefCounted
## What a tap (or Enter on the keyboard cursor) does, given the held item. Tap play never swaps.

enum Act { NONE, PICK, DROP, MOVE, MERGE, REPICK, CRATE }

const NO_CELL: Vector2i = Vector2i(-1, -1)


static func action(board: MergeBoard, held: Vector2i, target: Vector2i) -> Act:
	if target.x < 0 or not board.inside(target):
		return Act.DROP if held.x >= 0 else Act.NONE
	if board.chain_at(target) == MergeBoard.CRATE:
		return Act.CRATE
	if held.x < 0 or not board.is_item(held):
		return Act.PICK if board.is_item(target) else Act.NONE
	if target == held:
		return Act.DROP
	if board.is_empty(target):
		return Act.MOVE
	if board.can_merge(held, target):
		return Act.MERGE
	return Act.REPICK


## Two cells that can merge, or an empty array.
static func find_pair(board: MergeBoard) -> Array[Vector2i]:
	for y: int in board.h:
		for x: int in board.w:
			var a: Vector2i = Vector2i(x, y)
			if not board.is_item(a):
				continue
			var b: Vector2i = board.find(board.chain_at(a), board.tier_at(a), [a] as Array[Vector2i])
			if b.x >= 0 and board.can_merge(a, b):
				return [a, b] as Array[Vector2i]
	return []


## Cells holding an item the given cell can merge with.
static func merge_targets(board: MergeBoard, from: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not board.inside(from) or not board.is_item(from):
		return out
	for y: int in board.h:
		for x: int in board.w:
			var c: Vector2i = Vector2i(x, y)
			if board.can_merge(from, c):
				out.append(c)
	return out
