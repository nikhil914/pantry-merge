class_name Describe
extends RefCounted
## Words for items, cells and orders, shared by the item strip, the tickets and screen readers.


static func item_name(bal: MergeBalance, chain: int, tier: int) -> String:
	if chain < 0 or chain >= bal.chains.size():
		return ""
	var ch: MergeChain = bal.chains[chain]
	return ch.tiers[clampi(tier, 0, ch.tiers.size() - 1)]


## "Dough · Grain 3 of 6"
static func item_line(bal: MergeBalance, chain: int, tier: int) -> String:
	var ch: MergeChain = bal.chains[chain]
	return Strings.ITEM_LINE % [ch.tiers[tier], ch.title, tier + 1, ch.tiers.size()]


## "Makes Bun" or "Top of the Grain family"
static func next_line(bal: MergeBalance, chain: int, tier: int) -> String:
	var ch: MergeChain = bal.chains[chain]
	if tier + 1 < ch.tiers.size():
		return Strings.ITEM_NEXT % ch.tiers[tier + 1]
	return Strings.ITEM_TOP % ch.title


static func cell(bal: MergeBalance, board: MergeBoard, c: Vector2i) -> String:
	var what: String = Strings.CELL_EMPTY
	if board.chain_at(c) == MergeBoard.CRATE:
		what = Strings.CRATE_LINE
	elif board.is_item(c):
		what = item_line(bal, board.chain_at(c), board.tier_at(c)).replace(" · ", ", ")
	return Strings.CELL_POS % [what, c.y + 1, c.x + 1]


## First item of the order the board is missing, as Vector2i(chain, tier), or (-1, -1) when ready.
static func missing(game: MergeGame, o: MergeGame.Order) -> Vector2i:
	var used: Array[Vector2i] = []
	for it: Vector2i in o.items:
		var c: Vector2i = game.board.find(it.x, it.y, used)
		if c.x < 0:
			return it
		used.append(c)
	return Vector2i(-1, -1)


## "Needs Bun: merge two Dough." or "Needs Wheat: tap the crate."
static func order_need(game: MergeGame, o: MergeGame.Order) -> String:
	var m: Vector2i = missing(game, o)
	if m.x < 0:
		return ""
	var name: String = item_name(game.bal, m.x, m.y)
	if m.y == 0:
		return Strings.ORDER_NEEDS_CRATE % name
	return Strings.ORDER_NEEDS_MERGE % [name, item_name(game.bal, m.x, m.y - 1)]


static func order_items(game: MergeGame, o: MergeGame.Order) -> String:
	var names: PackedStringArray = PackedStringArray()
	for it: Vector2i in o.items:
		names.append(item_name(game.bal, it.x, it.y))
	return " and ".join(names)


static func order_name(game: MergeGame, index: int, o: MergeGame.Order) -> String:
	var s: String = Strings.ORDER_NAME % [index + 1, order_items(game, o), o.coins]
	var m: Vector2i = missing(game, o)
	if m.x < 0:
		return s + ", " + Strings.ORDER_READY
	return s + ", " + (Strings.ORDER_NEEDS % item_name(game.bal, m.x, m.y)).to_lower()
