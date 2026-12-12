class_name PantryView
extends VBoxContainer
## HUD, order cards and the board. Saves after every change.

signal finished(won: bool, stars: int, text: String)

const SAVE_KEY: String = "pantry"
const ICON: float = 110.0

var game: MergeGame
var _board: BoardCanvas
var _level: Label
var _coins: Label
var _energy: Label
var _refill: Button
var _orders: HBoxContainer
var _info: Label
var _tick: float = 0.0


func setup(balance: MergeBalance) -> void:
	game = MergeGame.new(balance)
	var saved: Variant = Save.get_value(SAVE_KEY)
	if not (saved is Dictionary and game.from_dict(saved)):
		game = MergeGame.new(balance)
		game.start(Time.get_unix_time_from_system())


func _ready() -> void:
	add_theme_constant_override("separation", Ui.GAP)
	var hud: HBoxContainer = Ui.hbox()
	_level = Ui.label("", Ui.FONT_SMALL, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coins = Ui.label("", Ui.FONT_SMALL, Ui.GOLD)
	_coins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_energy = Ui.label("", Ui.FONT_SMALL, Ui.TEXT)
	_energy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.add_child(_level)
	hud.add_child(_coins)
	hud.add_child(_energy)
	add_child(hud)
	_orders = Ui.hbox()
	add_child(_orders)
	_board = BoardCanvas.new()
	_board.game = game
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.changed.connect(_on_changed)
	add_child(_board)
	var foot: HBoxContainer = Ui.hbox()
	_info = Ui.label("Tap the crate. Drag two matching items together.", Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_info)
	_refill = Ui.button("", _on_refill, 300)
	foot.add_child(_refill)
	add_child(foot)
	_refresh()


func _process(delta: float) -> void:
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		var before: int = game.energy
		game.tick_energy(Time.get_unix_time_from_system())
		if game.energy != before:
			_save()
			_board.queue_redraw()
		_refresh_hud()


func _on_changed(cell: Vector2i) -> void:
	var b: MergeBoard = game.board
	if b.is_item(cell):
		var ch: MergeChain = game.bal.chains[b.chain_at(cell)]
		var t: int = b.tier_at(cell)
		var next: String = ch.tiers[t + 1] if t + 1 < ch.tiers.size() else "top of the chain"
		_info.text = "%s (%s %d/%d). Next: %s" % [ch.tiers[t], ch.title, t + 1, ch.tiers.size(), next]
	elif b.chain_at(cell) == MergeBoard.CRATE:
		_info.text = "Crate: 1 energy per item."
	_save()
	_refresh()


func _on_refill() -> void:
	if game.buy_refill(Time.get_unix_time_from_system()):
		Sfx.play("coin")
		_save()
	_refresh()


func _serve(i: int) -> void:
	var paid: int = game.serve(i, Time.get_unix_time_from_system())
	if paid > 0:
		Sfx.play("coin")
		Sfx.buzz()
		_info.text = "Served for %d coins." % paid
		_save()
	_refresh()
	_board.queue_redraw()


func _save() -> void:
	Save.set_value(SAVE_KEY, game.to_dict())


func _refresh() -> void:
	_refresh_hud()
	Ui.clear(_orders)
	var now: float = Time.get_unix_time_from_system()
	for i: int in game.orders.size():
		var o: MergeGame.Order = game.orders[i]
		var can: bool = not game.cells_for(o).is_empty()
		var card: PanelContainer = Ui.panel(Ui.PANEL if not can else Ui.PANEL_HI)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col: VBoxContainer = Ui.vbox(8)
		var icons: HBoxContainer = Ui.hbox(8)
		icons.alignment = BoxContainer.ALIGNMENT_CENTER
		var have: Array[Vector2i] = []
		for it: Vector2i in o.items:
			var icon: ItemIcon = ItemIcon.new()
			icon.chain = game.bal.chains[it.x]
			icon.tier = it.y
			var found: Vector2i = game.board.find(it.x, it.y, have)
			icon.ready_mark = found.x >= 0
			if found.x >= 0:
				have.append(found)
			icon.custom_minimum_size = Vector2(ICON, ICON)
			icons.add_child(icon)
		col.add_child(icons)
		var fresh: String = " +%d%%" % int(game.bal.fresh_bonus * 100.0) if game.is_fresh(o, now) else ""
		col.add_child(Ui.label("%d coins%s" % [o.coins, fresh], Ui.FONT_SMALL - 6, Ui.GOLD))
		var idx: int = i
		var serve: Button = Ui.button("Serve", func() -> void: _serve(idx))
		serve.disabled = not can
		col.add_child(serve)
		card.add_child(col)
		_orders.add_child(card)
	_board.queue_redraw()


func _refresh_hud() -> void:
	var now: float = Time.get_unix_time_from_system()
	_level.text = "Level %d  %d/%d xp" % [game.level, game.xp, game.xp_needed()]
	_coins.text = "%d coins" % game.coins
	var wait: float = game.seconds_to_next_energy(now)
	_energy.text = "Energy %d/%d" % [game.energy, game.bal.energy_max] + (" (%d:%02d)" % [int(wait) / 60, int(wait) % 60] if wait > 0.0 else "")
	_refill.text = "Refill %d" % game.bal.refill_price
	_refill.disabled = game.coins < game.bal.refill_price or game.energy >= game.bal.energy_max
