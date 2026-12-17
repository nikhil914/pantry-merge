extends GutTest

var bal: MergeBalance


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)


func test_every_item_has_a_drawing() -> void:
	for ch: MergeChain in bal.chains:
		for t: int in ch.tiers.size():
			assert_true(ItemArt.has_art(ch.title, t), "%s %d" % [ch.title, t])


func test_family_shapes_are_distinct() -> void:
	var seen: Array[int] = []
	for ch: MergeChain in bal.chains:
		assert_false(seen.has(ch.shape), ch.title)
		seen.append(ch.shape)


func test_item_lines() -> void:
	var ch: MergeChain = bal.chains[0]
	assert_eq(Describe.item_line(bal, 0, 0), "%s · %s 1 of %d" % [ch.tiers[0], ch.title, ch.tiers.size()])
	assert_eq(Describe.next_line(bal, 0, 0), Strings.ITEM_NEXT % ch.tiers[1])
	assert_eq(Describe.next_line(bal, 0, ch.tiers.size() - 1), Strings.ITEM_TOP % ch.title)


func test_order_need_says_what_to_do() -> void:
	var g: MergeGame = MergeGame.new(bal)
	g.start(1000.0)
	for y: int in g.board.h:
		for x: int in g.board.w:
			if g.board.is_item(Vector2i(x, y)):
				g.board.clear(Vector2i(x, y))
	var o: MergeGame.Order = MergeGame.Order.new()
	o.items = [Vector2i(0, 1)] as Array[Vector2i]
	assert_eq(Describe.missing(g, o), Vector2i(0, 1))
	assert_eq(Describe.order_need(g, o), Strings.ORDER_NEEDS_MERGE % [bal.chains[0].tiers[1], bal.chains[0].tiers[0]])
	o.items = [Vector2i(0, 0)] as Array[Vector2i]
	assert_eq(Describe.order_need(g, o), Strings.ORDER_NEEDS_CRATE % bal.chains[0].tiers[0])
	g.board.put(Vector2i(0, 0), 0, 0)
	assert_eq(Describe.missing(g, o), Vector2i(-1, -1))
	assert_eq(Describe.order_need(g, o), "")
	assert_string_ends_with(Describe.order_name(g, 0, o), Strings.ORDER_READY)


func test_cell_description_names_position() -> void:
	var g: MergeGame = MergeGame.new(bal)
	g.start(1000.0)
	var c: Vector2i = bal.crate_cell
	assert_eq(Describe.cell(bal, g.board, c), Strings.CELL_POS % [Strings.CRATE_LINE, c.y + 1, c.x + 1])
