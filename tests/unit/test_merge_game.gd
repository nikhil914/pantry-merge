extends GutTest

var bal: MergeBalance


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)


func _game() -> MergeGame:
	var g: MergeGame = MergeGame.new(bal)
	g.start(1000.0)
	return g


func test_start_places_crate_items_and_orders() -> void:
	var g: MergeGame = _game()
	assert_eq(g.board.chain_at(bal.crate_cell), MergeBoard.CRATE)
	assert_eq(g.board.count_items(), bal.start_items)
	assert_eq(g.orders.size(), bal.order_slots)
	assert_eq(g.energy, bal.energy_max)


func test_crate_spends_energy_and_spawns_tier_zero() -> void:
	var g: MergeGame = _game()
	var c: Vector2i = g.tap_crate(1000.0)
	assert_true(c.x >= 0)
	assert_eq(g.board.tier_at(c), 0)
	assert_eq(g.energy, bal.energy_max - 1)


func test_crate_needs_energy() -> void:
	var g: MergeGame = _game()
	g.energy = 0
	assert_eq(g.tap_crate(1000.0), Vector2i(-1, -1))


func test_full_board_spends_nothing() -> void:
	var g: MergeGame = _game()
	for i: int in g.board.chain.size():
		if g.board.chain[i] == MergeBoard.EMPTY:
			g.board.chain[i] = 0
	assert_eq(g.tap_crate(1000.0), Vector2i(-1, -1))
	assert_eq(g.energy, bal.energy_max)


func test_energy_regenerates_over_time_and_caps() -> void:
	var g: MergeGame = _game()
	g.energy = 0
	g.energy_stamp = 0.0
	g.tick_energy(bal.energy_regen_seconds * 2.5)
	assert_eq(g.energy, 2)
	assert_almost_eq(g.energy_stamp, bal.energy_regen_seconds * 2.0, 0.001)
	g.tick_energy(bal.energy_regen_seconds * 1000.0)
	assert_eq(g.energy, bal.energy_max)


func test_level_one_orders_use_open_chains_and_low_tiers() -> void:
	var g: MergeGame = _game()
	for i: int in 50:
		var o: MergeGame.Order = g.make_order(0.0)
		for it: Vector2i in o.items:
			assert_eq(bal.chains[it.x].unlock_level, 1)
			assert_lte(it.y, g.order_tier_range().y)
		assert_eq(o.items.size(), 1)


func test_serving_removes_exactly_the_items_and_pays() -> void:
	var g: MergeGame = _game()
	var o: MergeGame.Order = MergeGame.Order.new()
	o.items = [Vector2i(0, 1)] as Array[Vector2i]
	o.coins = 10
	o.xp = 2
	o.created = 0.0
	g.orders[0] = o
	assert_eq(g.serve(0, 1000.0), -1)
	g.board.put(Vector2i(0, 0), 0, 1)
	g.board.put(Vector2i(1, 0), 0, 1)
	var items_before: int = g.board.count_items()
	assert_eq(g.serve(0, 1000.0), 10)
	assert_eq(g.board.count_items(), items_before - 1)
	assert_eq(g.coins, 10)
	assert_eq(g.xp, 2)


func test_fresh_order_pays_bonus() -> void:
	var g: MergeGame = _game()
	var o: MergeGame.Order = MergeGame.Order.new()
	o.items = [Vector2i(0, 0)] as Array[Vector2i]
	o.coins = 10
	o.created = 1000.0
	g.orders[0] = o
	g.board.put(Vector2i(0, 0), 0, 0)
	assert_eq(g.serve(0, 1001.0), int(round(10 * (1.0 + bal.fresh_bonus))))


func test_xp_levels_up_and_unlocks_chain() -> void:
	var g: MergeGame = _game()
	var before: int = g.unlocked_chains().size()
	var o: MergeGame.Order = MergeGame.Order.new()
	o.items = [Vector2i(0, 0)] as Array[Vector2i]
	o.xp = g.xp_needed()
	g.orders[0] = o
	g.board.put(Vector2i(0, 0), 0, 0)
	g.serve(0, 5000.0)
	assert_eq(g.level, 2)
	assert_gt(g.unlocked_chains().size(), before)


func test_refill_costs_coins() -> void:
	var g: MergeGame = _game()
	g.energy = 0
	assert_false(g.buy_refill(0.0))
	g.coins = bal.refill_price
	assert_true(g.buy_refill(0.0))
	assert_eq(g.energy, bal.energy_max)
	assert_eq(g.coins, 0)


func test_save_round_trip() -> void:
	var g: MergeGame = _game()
	g.tap_crate(1000.0)
	g.coins = 77
	g.level = 3
	var d: Dictionary = JSON.parse_string(JSON.stringify(g.to_dict()))
	var h: MergeGame = MergeGame.new(bal)
	assert_true(h.from_dict(d))
	assert_eq(h.board.chain, g.board.chain)
	assert_eq(h.board.tier, g.board.tier)
	assert_eq(h.coins, 77)
	assert_eq(h.level, 3)
	assert_eq(h.orders.size(), g.orders.size())
	assert_eq(h.orders[0].items, g.orders[0].items)
	assert_eq(h.rng.state, g.rng.state)
