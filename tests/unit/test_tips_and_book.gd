extends GutTest


func test_tips_run_in_order() -> void:
	var t: Tips = Tips.new()
	assert_eq(t.current(true, true), Tips.CRATE)
	assert_true(t.mark(Tips.CRATE))
	assert_false(t.mark(Tips.CRATE), "only new once")
	assert_eq(t.current(false, false), "", "merge tip waits for a pair")
	assert_eq(t.current(true, true), Tips.MERGE)
	t.mark(Tips.MERGE)
	assert_eq(t.current(true, false), "")
	assert_eq(t.current(true, true), Tips.SERVE)
	t.mark(Tips.SERVE)
	assert_true(t.all_done())
	assert_eq(t.current(true, true), "")


func test_tips_round_trip_ignores_junk() -> void:
	var t: Tips = Tips.new()
	t.from_array(["merge", "nonsense", 4, "merge"])
	assert_eq(t.to_array(), ["merge"])
	t.from_array(null)
	assert_eq(t.to_array().size(), 0)


func test_discovery_round_trip() -> void:
	var d: Discovery = Discovery.new()
	assert_true(d.add(1, 2))
	assert_false(d.add(1, 2))
	assert_false(d.add(-2, 0), "the crate is not an item")
	d.add(0, 0)
	var e: Discovery = Discovery.new()
	e.from_array(d.to_array() + ["bad", "1:x"])
	assert_eq(e.count(), 2)
	assert_true(e.has(1, 2))
	assert_eq(e.count_in(1), 1)
	assert_eq(e.count_in(0), 1)


func test_discovery_seeds_from_board() -> void:
	var b: MergeBoard = MergeBoard.new(3, 1, PackedInt32Array([3, 3]))
	b.put(Vector2i(0, 0), 0, 1)
	b.put(Vector2i(1, 0), 0, 1)
	b.put(Vector2i(2, 0), 1, 0)
	var d: Discovery = Discovery.new()
	assert_eq(d.seed_from_board(b), 2)
	assert_eq(d.seed_from_board(b), 0)
