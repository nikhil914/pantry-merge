extends GutTest

const NONE: Vector2i = Vector2i(-1, -1)


func _board() -> MergeBoard:
	var b: MergeBoard = MergeBoard.new(4, 3, PackedInt32Array([3, 3]))
	b.chain[b.idx(Vector2i(3, 2))] = MergeBoard.CRATE
	b.put(Vector2i(0, 0), 0, 1)
	b.put(Vector2i(1, 0), 0, 1)
	b.put(Vector2i(2, 0), 1, 0)
	b.put(Vector2i(3, 0), 0, 3)
	b.put(Vector2i(0, 1), 0, 3)
	return b


func test_first_tap_picks_an_item() -> void:
	assert_eq(TapInput.action(_board(), NONE, Vector2i(0, 0)), TapInput.Act.PICK)


func test_tap_on_empty_without_item_does_nothing() -> void:
	assert_eq(TapInput.action(_board(), NONE, Vector2i(1, 1)), TapInput.Act.NONE)


func test_crate_always_spawns() -> void:
	assert_eq(TapInput.action(_board(), NONE, Vector2i(3, 2)), TapInput.Act.CRATE)
	assert_eq(TapInput.action(_board(), Vector2i(0, 0), Vector2i(3, 2)), TapInput.Act.CRATE)


func test_second_tap_merges_matching() -> void:
	assert_eq(TapInput.action(_board(), Vector2i(0, 0), Vector2i(1, 0)), TapInput.Act.MERGE)


func test_second_tap_moves_to_empty() -> void:
	assert_eq(TapInput.action(_board(), Vector2i(0, 0), Vector2i(2, 2)), TapInput.Act.MOVE)


func test_tap_play_never_swaps() -> void:
	var b: MergeBoard = _board()
	assert_eq(TapInput.action(b, Vector2i(0, 0), Vector2i(2, 0)), TapInput.Act.REPICK)
	assert_eq(TapInput.action(b, Vector2i(3, 0), Vector2i(0, 1)), TapInput.Act.REPICK, "top tier pair does not merge")


func test_same_cell_or_outside_drops() -> void:
	assert_eq(TapInput.action(_board(), Vector2i(0, 0), Vector2i(0, 0)), TapInput.Act.DROP)
	assert_eq(TapInput.action(_board(), Vector2i(0, 0), NONE), TapInput.Act.DROP)


func test_find_pair_and_targets() -> void:
	var b: MergeBoard = _board()
	var pair: Array[Vector2i] = TapInput.find_pair(b)
	assert_eq(pair.size(), 2)
	assert_true(b.can_merge(pair[0], pair[1]))
	assert_eq(TapInput.merge_targets(b, Vector2i(0, 0)), [Vector2i(1, 0)] as Array[Vector2i])
	assert_eq(TapInput.merge_targets(b, Vector2i(3, 0)).size(), 0)


func test_no_pair_on_board_without_matches() -> void:
	var b: MergeBoard = MergeBoard.new(2, 2, PackedInt32Array([3]))
	b.put(Vector2i(0, 0), 0, 0)
	b.put(Vector2i(1, 0), 0, 1)
	assert_eq(TapInput.find_pair(b).size(), 0)
