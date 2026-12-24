class_name OrderCard
extends Button
## One order ticket. The whole card is the button: green with "Serve" when the board holds every item.
## A ring in the corner shows how long the fresh bonus lasts.

const ICON: float = 130.0

var game: MergeGame
var index: int = 0
var order: MergeGame.Order
var ready_to_serve: bool = false
var _fresh_left: float = 0.0
var _shown: Array = []
var _tween: Tween


func _init() -> void:
	custom_minimum_size = Vector2(0, 300)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_mode = Control.FOCUS_ALL
	clip_contents = false


func build() -> void:
	Ui.clear(self)
	var now: float = Time.get_unix_time_from_system()
	ready_to_serve = not game.cells_for(order).is_empty()
	_shown = _state()
	theme_type_variation = "SuccessButton" if ready_to_serve else "SecondaryButton"
	var col: VBoxContainer = Ui.vbox(10)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_top = 22
	col.offset_bottom = -18
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icons: HBoxContainer = Ui.hbox(4)
	icons.alignment = BoxContainer.ALIGNMENT_CENTER
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var used: Array[Vector2i] = []
	var side: float = ICON if order.items.size() < 3 else ICON * 0.8
	for it: Vector2i in order.items:
		var icon: ItemIcon = ItemIcon.new()
		icon.chain = game.bal.chains[it.x]
		icon.tier = it.y
		var found: Vector2i = game.board.find(it.x, it.y, used)
		icon.ready_mark = found.x >= 0
		if found.x >= 0:
			used.append(found)
		icon.custom_minimum_size = Vector2(side, side)
		icons.add_child(icon)
	col.add_child(icons)
	var reward: HBoxContainer = Ui.hbox(8)
	reward.alignment = BoxContainer.ALIGNMENT_CENTER
	reward.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink: Color = Ui.col("on_success") if ready_to_serve else Ui.col("ink")
	reward.add_child(UiIcons.Glyph.new("coin", Ui.col("gold"), 44))
	var coins: Label = Ui.label(str(order.coins), Ui.fs("label"), ink)
	coins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coins.autowrap_mode = TextServer.AUTOWRAP_OFF
	reward.add_child(coins)
	if game.is_fresh(order, now):
		var bonus: Label = Ui.label(Strings.FRESH % int(game.bal.fresh_bonus * 100.0), Ui.fs("caption"), ink)
		bonus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bonus.autowrap_mode = TextServer.AUTOWRAP_OFF
		reward.add_child(bonus)
	col.add_child(reward)
	var need: Vector2i = Describe.missing(game, order)
	var hint: String = Strings.SERVE if ready_to_serve else Strings.ORDER_NEEDS % Describe.item_name(game.bal, need.x, need.y)
	var action: Label = Ui.label(hint, Ui.fs("label") if ready_to_serve else Ui.fs("caption"), ink if ready_to_serve else Ui.col("muted"))
	action.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action.custom_minimum_size = Vector2(0, 40)
	col.add_child(action)
	add_child(col)
	accessibility_name = Describe.order_name(game, index, order)
	tick()


## Everything the ticket shows that can change.
func _state() -> Array:
	var have: Array[bool] = []
	var used: Array[Vector2i] = []
	for it: Vector2i in order.items:
		var cell: Vector2i = game.board.find(it.x, it.y, used)
		have.append(cell.x >= 0)
		if cell.x >= 0:
			used.append(cell)
	return [order, have, Describe.missing(game, order), game.is_fresh(order, Time.get_unix_time_from_system())]


func is_current() -> bool:
	return _shown == _state()


## A small hop when the order has just become ready.
func invite() -> void:
	if Tokens.reduce_motion:
		return
	if _tween != null:
		_tween.kill()
	pivot_offset = size * 0.5
	scale = Vector2(0.94, 0.94)
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2(1.04, 1.04), Tokens.dur("fast")).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, Tokens.dur("base")).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Updates the fresh ring. Returns true when the card should be rebuilt because the bonus just ran out.
func tick() -> bool:
	var now: float = Time.get_unix_time_from_system()
	var left: float = maxf(0.0, game.bal.fresh_seconds - (now - order.created))
	var expired: bool = _fresh_left > 0.0 and left <= 0.0
	_fresh_left = left
	queue_redraw()
	return expired


func _draw() -> void:
	if _fresh_left <= 0.0:
		return
	var c: Vector2 = Vector2(size.x - 32, 32)
	var k: float = _fresh_left / game.bal.fresh_seconds
	var ring: Color = Ui.col("on_success") if ready_to_serve else Ui.col("primary")
	draw_arc(c, 15, 0.0, TAU, 32, Color(ring, 0.2), 5.0, true)
	draw_arc(c, 15, -PI * 0.5, -PI * 0.5 + TAU * k, 32, ring, 5.0, true)
