extends GutTest


func _board() -> MergeBoard:
	return MergeBoard.new(3, 3, PackedInt32Array([2, 4]))


func test_merge_same_item_goes_up_a_tier() -> void:
	var b: MergeBoard = _board()
	b.put(Vector2i(0, 0), 0, 1)
	b.put(Vector2i(1, 0), 0, 1)
	assert_eq(b.move(Vector2i(0, 0), Vector2i(1, 0)), MergeBoard.Move.MERGED)
	assert_eq(b.tier_at(Vector2i(1, 0)), 2)
	assert_true(b.is_empty(Vector2i(0, 0)))


func test_no_merge_at_top_tier_swaps_instead() -> void:
	var b: MergeBoard = _board()
	b.put(Vector2i(0, 0), 0, 2)
	b.put(Vector2i(1, 0), 0, 2)
	assert_false(b.can_merge(Vector2i(0, 0), Vector2i(1, 0)))
	assert_eq(b.move(Vector2i(0, 0), Vector2i(1, 0)), MergeBoard.Move.SWAPPED)


func test_different_items_swap() -> void:
	var b: MergeBoard = _board()
	b.put(Vector2i(0, 0), 0, 1)
	b.put(Vector2i(1, 0), 1, 1)
	assert_eq(b.move(Vector2i(0, 0), Vector2i(1, 0)), MergeBoard.Move.SWAPPED)
	assert_eq(b.chain_at(Vector2i(0, 0)), 1)
	assert_eq(b.chain_at(Vector2i(1, 0)), 0)


func test_move_to_empty() -> void:
	var b: MergeBoard = _board()
	b.put(Vector2i(0, 0), 1, 3)
	assert_eq(b.move(Vector2i(0, 0), Vector2i(2, 2)), MergeBoard.Move.MOVED)
	assert_eq(b.tier_at(Vector2i(2, 2)), 3)


func test_moving_nothing_does_nothing() -> void:
	assert_eq(_board().move(Vector2i(0, 0), Vector2i(1, 1)), MergeBoard.Move.NONE)


func test_crate_never_merges() -> void:
	var b: MergeBoard = _board()
	b.put(Vector2i(0, 0), MergeBoard.CRATE, 0)
	b.put(Vector2i(1, 0), MergeBoard.CRATE, 0)
	assert_false(b.can_merge(Vector2i(0, 0), Vector2i(1, 0)))


func test_nearest_empty() -> void:
	var b: MergeBoard = _board()
	b.put(Vector2i(1, 1), MergeBoard.CRATE, 0)
	b.put(Vector2i(1, 0), 0, 0)
	assert_eq(b.nearest_empty(Vector2i(1, 1)), Vector2i(0, 1))


func test_nearest_empty_when_full() -> void:
	var b: MergeBoard = _board()
	for y: int in 3:
		for x: int in 3:
			b.put(Vector2i(x, y), 0, 0)
	assert_eq(b.nearest_empty(Vector2i(1, 1)), Vector2i(-1, -1))
