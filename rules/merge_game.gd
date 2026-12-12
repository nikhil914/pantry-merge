class_name MergeGame
extends RefCounted
## Energy, the crate, orders, coins and levels around a MergeBoard. Time comes in as unix seconds.


class Order:
	extends RefCounted
	## Each entry is Vector2i(chain, tier).
	var items: Array[Vector2i] = []
	var coins: int = 0
	var xp: int = 0
	var created: float = 0.0


var bal: MergeBalance
var board: MergeBoard
var energy: int = 0
var energy_stamp: float = 0.0
var coins: int = 0
var xp: int = 0
var level: int = 1
var orders: Array[Order] = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(balance: MergeBalance) -> void:
	bal = balance
	var tops: PackedInt32Array = PackedInt32Array()
	for c: MergeChain in bal.chains:
		tops.append(c.tiers.size() - 1)
	board = MergeBoard.new(bal.board_w, bal.board_h, tops)


func start(now: float) -> void:
	rng.seed = bal.seed
	board.put(bal.crate_cell, MergeBoard.CRATE, 0)
	energy = bal.energy_max
	energy_stamp = now
	for i: int in bal.start_items:
		var c: Vector2i = board.nearest_empty(bal.crate_cell)
		board.put(c, _random_chain(), 0)
	for i: int in bal.order_slots:
		orders.append(make_order(now))


func unlocked_chains() -> Array[int]:
	var out: Array[int] = []
	for i: int in bal.chains.size():
		if bal.chains[i].unlock_level <= level:
			out.append(i)
	return out


func _random_chain() -> int:
	var open: Array[int] = unlocked_chains()
	return open[rng.randi_range(0, open.size() - 1)]


func tick_energy(now: float) -> void:
	if energy >= bal.energy_max:
		energy_stamp = now
		return
	var steps: int = int(floor((now - energy_stamp) / bal.energy_regen_seconds))
	if steps <= 0:
		return
	energy = mini(bal.energy_max, energy + steps)
	energy_stamp = now if energy >= bal.energy_max else energy_stamp + steps * bal.energy_regen_seconds


func seconds_to_next_energy(now: float) -> float:
	if energy >= bal.energy_max:
		return 0.0
	return maxf(0.0, bal.energy_regen_seconds - (now - energy_stamp))


## Spawns a tier-0 item next to the crate. Returns its cell or (-1, -1).
func tap_crate(now: float) -> Vector2i:
	tick_energy(now)
	if energy <= 0:
		return Vector2i(-1, -1)
	var c: Vector2i = board.nearest_empty(bal.crate_cell)
	if c.x < 0:
		return c
	if energy >= bal.energy_max:
		energy_stamp = now
	energy -= 1
	board.put(c, _random_chain(), 0)
	return c


func order_tier_range() -> Vector2i:
	var hi: int = 1 + level / 2
	return Vector2i(maxi(0, hi - 2), hi)


func make_order(now: float) -> Order:
	var o: Order = Order.new()
	o.created = now
	var count: int = 2 if level >= bal.two_item_from_level and rng.randf() < bal.two_item_chance else 1
	var range_t: Vector2i = order_tier_range()
	for i: int in count:
		var ch: int = _random_chain()
		var t: int = mini(rng.randi_range(range_t.x, range_t.y), board.max_tier[ch])
		o.items.append(Vector2i(ch, t))
		o.coins += bal.coin_base * (1 << t)
		o.xp += bal.xp_base * (t + 1)
	return o


## Cells that would be used to serve an order, or an empty array if it cannot be served.
func cells_for(o: Order) -> Array[Vector2i]:
	var used: Array[Vector2i] = []
	for it: Vector2i in o.items:
		var c: Vector2i = board.find(it.x, it.y, used)
		if c.x < 0:
			return []
		used.append(c)
	return used


func is_fresh(o: Order, now: float) -> bool:
	return now - o.created <= bal.fresh_seconds


## Serves an order. Returns coins paid, or -1.
func serve(i: int, now: float) -> int:
	if i < 0 or i >= orders.size():
		return -1
	var o: Order = orders[i]
	var cells: Array[Vector2i] = cells_for(o)
	if cells.is_empty():
		return -1
	for c: Vector2i in cells:
		board.clear(c)
	var pay: int = o.coins
	if is_fresh(o, now):
		pay = int(round(pay * (1.0 + bal.fresh_bonus)))
	coins += pay
	xp += o.xp
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
	orders[i] = make_order(now)
	return pay


func xp_needed() -> int:
	return bal.xp_per_level * level


func buy_refill(now: float) -> bool:
	if coins < bal.refill_price or energy >= bal.energy_max:
		return false
	coins -= bal.refill_price
	energy = bal.energy_max
	energy_stamp = now
	return true


func to_dict() -> Dictionary:
	var os: Array = []
	for o: Order in orders:
		var items: Array = []
		for it: Vector2i in o.items:
			items.append([it.x, it.y])
		os.append({"items": items, "coins": o.coins, "xp": o.xp, "created": o.created})
	return {
		"chain": Array(board.chain), "tier": Array(board.tier),
		"energy": energy, "stamp": energy_stamp, "coins": coins, "xp": xp, "level": level,
		"orders": os, "rng": str(rng.state),
	}


func from_dict(d: Dictionary) -> bool:
	var ch: Array = d.get("chain", [])
	var ti: Array = d.get("tier", [])
	if ch.size() != board.chain.size() or ti.size() != board.tier.size():
		return false
	for i: int in ch.size():
		board.chain[i] = int(ch[i])
		board.tier[i] = int(ti[i])
	energy = int(d.get("energy", bal.energy_max))
	energy_stamp = float(d.get("stamp", 0.0))
	coins = int(d.get("coins", 0))
	xp = int(d.get("xp", 0))
	level = int(d.get("level", 1))
	rng.seed = bal.seed
	rng.state = int(str(d.get("rng", "0")))
	orders.clear()
	for od: Dictionary in d.get("orders", []):
		var o: Order = Order.new()
		for it: Array in od.get("items", []):
			o.items.append(Vector2i(int(it[0]), int(it[1])))
		o.coins = int(od.get("coins", 0))
		o.xp = int(od.get("xp", 0))
		o.created = float(od.get("created", 0.0))
		orders.append(o)
	return orders.size() == bal.order_slots
