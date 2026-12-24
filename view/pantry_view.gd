class_name PantryView
extends VBoxContainer
## HUD, order tickets, the board and the item line. Saves after every change.

signal finished(won: bool, stars: int, text: String)

const SAVE_KEY: String = "pantry"

var game: MergeGame
var meta: PantryMeta
## The Today button in the top bar; shown once the first order is served.
var today_button: Control
var tips: Tips = Tips.new()
var book: Discovery = Discovery.new()
var _hud: PantryHud
var _orders: HBoxContainer
var _cards: Array[OrderCard] = []
var _board: BoardCanvas
var _line: Label
var _line_sub: Label
var _line_box: PanelContainer
var _tip: String = ""
var _tick: float = 0.0
var _watch: QualityWatch
var _perf: Label
var _perf_tick: float = 0.0


func setup(balance: MergeBalance, p_meta: PantryMeta = null) -> void:
	meta = p_meta if p_meta != null else PantryMeta.new(balance)
	game = MergeGame.new(balance)
	var saved: Variant = Save.get_value(SAVE_KEY)
	if not (saved is Dictionary and game.from_dict(saved)):
		game = MergeGame.new(balance)
		game.start(Time.get_unix_time_from_system())
	tips.from_array(Save.get_value("tips", []))
	book.from_array(Save.get_value("discovered", []))
	if book.seed_from_board(game.board) > 0:
		Save.set_value("discovered", book.to_array())
	meta.level = game.level
	meta.found = book.count()


## Writes the specials, streak, stats, achievements and looks into the save.
static func store(m: PantryMeta) -> void:
	var d: Dictionary = m.to_save()
	for k: String in d:
		Save.data[k] = d[k]
	Save.flush()


func looks_palette() -> Dictionary:
	return Collection.palette(meta.looks.worn(meta.values()), Tokens.dark)


func _ready() -> void:
	add_theme_constant_override("separation", Tokens.space(1))
	game.tick_energy(Time.get_unix_time_from_system())
	_hud = PantryHud.new()
	_hud.game = game
	_hud.energy_pressed.connect(show_energy)
	add_child(_hud)
	_orders = Ui.hbox(Tokens.space(1))
	add_child(_orders)
	_board = BoardCanvas.new()
	_board.game = game
	_board.quality = Graphics.current()
	_board.palette = looks_palette()
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.acted.connect(_on_acted)
	add_child(_board)
	_line_box = Ui.panel(Ui.col("surface"), Tokens.RADIUS_CARD)
	# Room for two lines from the start, so a longer message never moves the board.
	_line_box.custom_minimum_size = Vector2(0, ceilf(Ui.line_h("body") * 2.0) + Ui.PAD * 0.8 + 6.0)
	var lv: VBoxContainer = Ui.vbox(2)
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	_line = Ui.label("", Ui.fs("body"), Ui.col("ink"))
	_line.accessibility_live = DisplayServer.LIVE_POLITE
	_line_sub = Ui.label("", Ui.fs("label"), Ui.col("muted"))
	_line.max_lines_visible = 2
	_line_sub.max_lines_visible = 1
	lv.add_child(_line)
	lv.add_child(_line_sub)
	_line_box.add_child(lv)
	add_child(_line_box)
	_rebuild_orders()
	_update_tip()
	_board.grab_focus.call_deferred()
	if int(Save.get_value("graphics", Graphics.AUTO)) == Graphics.AUTO and Graphics.is_3d(_board.quality):
		_watch = QualityWatch.new(_board.quality, bool(Save.get_value("simple_offered", false)))
	if OS.is_debug_build() and bool(Save.get_value("perf_overlay", false)):
		_perf = Ui.label("", Ui.fs("caption"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT)
		_perf.top_level = true
		_perf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_perf.position = Vector2(24, 24)
		add_child(_perf)


func _process(delta: float) -> void:
	if _watch != null:
		match _watch.push(delta * 1000.0, delta):
			"step_down":
				Save.set_value("auto_level", _watch.level)
				_board.set_quality(_watch.level, looks_palette())
			"offer_simple":
				Save.set_value("simple_offered", true)
				_offer_simple()
	if _perf != null:
		_perf_tick += delta
		if _perf_tick >= 0.5:
			_perf_tick = 0.0
			_perf.text = Strings.PERF_LINE % [Engine.get_frames_per_second(), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))]
	_tick += delta
	if _tick < 1.0:
		return
	_tick = 0.0
	var before: int = game.energy
	game.tick_energy(Time.get_unix_time_from_system())
	if game.energy != before:
		_save()
		if game.energy > before:
			_board.energy_ticked()
		_board.redraw()
	_hud.refresh()
	for card: OrderCard in _cards:
		if card.tick():
			card.build()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _shell_has_sheet():
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3:
			serve(int(key.keycode - KEY_1))
			get_viewport().set_input_as_handled()
		KEY_H:
			show_help()
			get_viewport().set_input_as_handled()


func _on_acted(kind: String, cell: Vector2i) -> void:
	var b: MergeBoard = game.board
	match kind:
		"spawn":
			_say(Strings.SPAWNED % Describe.item_name(game.bal, b.chain_at(cell), b.tier_at(cell)), Describe.next_line(game.bal, b.chain_at(cell), b.tier_at(cell)))
			if book.add(b.chain_at(cell), b.tier_at(cell)):
				_board.celebrate(cell)
			_mark_tip(Tips.CRATE)
			_notes(meta.on_spawn(DayKey.today(), game.level, book.count()))
		"merge":
			var ch: int = b.chain_at(cell)
			var t: int = b.tier_at(cell)
			var made: String = Describe.item_name(game.bal, ch, t)
			_say(Strings.MERGED % made, Describe.item_line(game.bal, ch, t).split(" · ")[1] + " · " + Describe.next_line(game.bal, ch, t))
			if book.add(ch, t):
				_board.celebrate(cell)
			_mark_tip(Tips.MERGE)
			_notes(meta.on_merge(DayKey.today(), ch, t, game.level, book.count()))
		"move", "swap":
			_say(Strings.MOVED % Describe.item_name(game.bal, b.chain_at(cell), b.tier_at(cell)), "")
		"pick":
			var n: String = Describe.item_name(game.bal, b.chain_at(cell), b.tier_at(cell))
			_say(Strings.HOLDING % n, Describe.next_line(game.bal, b.chain_at(cell), b.tier_at(cell)))
			return
		"drop":
			_say_cell(cell)
			return
		"cursor":
			_say_cell(cell)
			return
		"crate_empty":
			show_energy()
			return
		"board_full":
			_say(Strings.BOARD_FULL, "")
			return
	Save.set_value("discovered", book.to_array())
	_save()
	_refresh()


func _say_cell(cell: Vector2i) -> void:
	var b: MergeBoard = game.board
	if b.is_item(cell):
		_say(Describe.item_line(game.bal, b.chain_at(cell), b.tier_at(cell)), Describe.next_line(game.bal, b.chain_at(cell), b.tier_at(cell)))
	elif b.chain_at(cell) == MergeBoard.CRATE:
		_say(Strings.CRATE_LINE, Strings.ENERGY_NAME % [game.energy, game.bal.energy_max])
	else:
		_say(Strings.CELL_EMPTY, "")


func _say(text: String, sub: String) -> void:
	_line.text = text
	_line.add_theme_color_override("font_color", Ui.col("ink"))
	_line_sub.text = sub
	# The box holds two lines: a long message takes both.
	var room: float = size.x - Ui.PAD * 1.5
	var wide: float = _line.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.fs("body")).x
	_line_sub.visible = sub != "" and (room <= 0.0 or wide <= room)


## Serves order i when the board holds its items; otherwise says what is missing.
func serve(i: int) -> void:
	if i < 0 or i >= game.orders.size():
		return
	var o: MergeGame.Order = game.orders[i]
	var cells: Array[Vector2i] = game.cells_for(o)
	if cells.is_empty():
		Sfx.play("bonk")
		_say(Describe.order_need(game, o), "")
		return
	var level_before: int = game.level
	var chains_before: Array[int] = game.unlocked_chains()
	var now: float = Time.get_unix_time_from_system()
	var fresh: bool = game.is_fresh(o, now)
	var waited: float = now - o.created
	var items: int = o.items.size()
	var first: bool = meta.stats.served == 0
	if first and today_button != null:
		today_button.visible = true
	_board.play_serve(cells, i)
	var paid: int = game.serve(i, Time.get_unix_time_from_system())
	if paid <= 0:
		return
	Sfx.play("serve")
	Sfx.feel("success")
	get_tree().create_timer(0.15).timeout.connect(Sfx.play.bind("coin"))
	_say((Strings.SERVED_FRESH if fresh else Strings.SERVED) % paid, "")
	_mark_tip(Tips.SERVE)
	_float_coins(i, paid)
	_hud.bump_coins()
	var notes: Array[Dictionary] = meta.on_serve(DayKey.today(), items, fresh, waited, paid, game.level, book.count())
	_save()
	_refresh()
	_stamp(i)
	if game.level > level_before:
		_level_up(chains_before)
	elif first:
		_first_win()
	if not first:
		_notes(notes)
	else:
		store(meta)


func _float_coins(i: int, paid: int) -> void:
	if Tokens.reduce_motion or i >= _cards.size():
		return
	var l: Label = Ui.label("+%d" % paid, Ui.fs("title"), Ui.col("ink"))
	l.top_level = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var start: Vector2 = _cards[i].get_global_rect().get_center() - Vector2(60, 150)
	l.global_position = start
	l.size = Vector2(120, 80)
	var tw: Tween = create_tween().set_parallel()
	tw.tween_property(l, "global_position", _hud.coins_center() - Vector2(60, 40), Tokens.dur("slow") * 1.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, Tokens.dur("slow") * 1.5).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(l.queue_free)


## "Served" lands on the ticket that was just filled, then fades.
func _stamp(i: int) -> void:
	if i >= _cards.size():
		return
	var l: Label = Ui.label(Strings.SERVED_STAMP, Ui.fs("title"), Ui.col("success"))
	l.top_level = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_outline_color", Ui.col("surface"))
	l.add_theme_constant_override("outline_size", 12)
	add_child(l)
	var r: Rect2 = _cards[i].get_global_rect()
	l.size = Vector2(r.size.x, 90)
	l.global_position = r.get_center() - l.size * 0.5
	l.pivot_offset = l.size * 0.5
	l.rotation = -0.14
	var tw: Tween = create_tween()
	if Tokens.reduce_motion:
		tw.tween_interval(0.5)
	else:
		l.scale = Vector2(1.5, 1.5)
		tw.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.45)
	tw.tween_property(l, "modulate:a", 0.0, Tokens.fade("base"))
	tw.tween_callback(l.queue_free)


func _level_up(chains_before: Array[int]) -> void:
	Sfx.play("level")
	Sfx.feel("level")
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(Ui.label(Strings.LEVEL_UP_BODY, Ui.fs("body"), Ui.col("ink")))
	for ci: int in game.unlocked_chains():
		if chains_before.has(ci):
			continue
		var ch: MergeChain = game.bal.chains[ci]
		box.add_child(Ui.label(Strings.NEW_FAMILY % ch.title, Ui.fs("label"), Ui.col("muted")))
		var row: HBoxContainer = Ui.hbox(8)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		for t: int in mini(ch.tiers.size(), 4):
			var icon: ItemIcon = ItemIcon.new()
			icon.chain = ch
			icon.tier = t
			icon.custom_minimum_size = Vector2(150, 150)
			row.add_child(icon)
		box.add_child(row)
	var ok: Button = Ui.button(Strings.KEEP, _close_sheet)
	box.add_child(ok)
	_show_sheet(box, Strings.LEVEL_UP % game.level)
	ok.grab_focus.call_deferred()


func show_energy() -> void:
	var now: float = Time.get_unix_time_from_system()
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	var full: bool = game.energy >= game.bal.energy_max
	var wait: float = game.seconds_to_next_energy(now)
	var body: String = Strings.OUT_FULL if full else Strings.OUT_BODY % [int(game.bal.energy_regen_seconds), int(wait) / 60, int(wait) % 60]
	box.add_child(Ui.label(body, Ui.fs("label"), Ui.col("muted")))
	var can_buy: bool = game.coins >= game.bal.refill_price and not full
	var buy_text: String = Strings.REFILL % game.bal.refill_price if game.coins >= game.bal.refill_price else Strings.REFILL_SHORT % game.bal.refill_price
	var buy: Button = Ui.button(buy_text, func() -> void:
		if game.buy_refill(Time.get_unix_time_from_system()):
			Sfx.play("coin")
			_save()
			_refresh()
			_close_sheet())
	buy.disabled = not can_buy
	box.add_child(buy)
	var keep: Button = Ui.button(Strings.KEEP, _close_sheet, 0.0, "SecondaryButton")
	box.add_child(keep)
	_show_sheet(box, Strings.OUT_TITLE if game.energy <= 0 else Strings.ENERGY_NAME % [game.energy, game.bal.energy_max])
	(buy if can_buy else keep).grab_focus.call_deferred()


func show_help() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	var icons: Array[String] = ["bolt", "plus", "coin"]
	for i: int in Strings.HELP_CARDS.size():
		var card: Array = Strings.HELP_CARDS[i]
		var p: PanelContainer = Ui.panel(Ui.col("surface_alt"), Tokens.RADIUS_CARD)
		var h: HBoxContainer = Ui.hbox()
		h.add_child(UiIcons.Glyph.new(icons[i], Ui.col("primary") if i != 2 else Ui.col("gold"), 80))
		var v: VBoxContainer = Ui.vbox(4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Ui.label(str(card[0]), Ui.fs("body"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT))
		v.add_child(Ui.label(str(card[1]), Ui.fs("label"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT))
		h.add_child(v)
		p.add_child(h)
		box.add_child(p)
	box.add_child(Ui.label(Strings.HELP_ACCESS, Ui.fs("caption"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT))
	box.add_child(Ui.label(Strings.HELP_KEYS, Ui.fs("caption"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT))
	_show_sheet(box, Strings.HELP)


func _mark_tip(id: String) -> void:
	if tips.mark(id):
		Save.set_value("tips", tips.to_array())


func _update_tip() -> void:
	var pair: Array[Vector2i] = TapInput.find_pair(game.board)
	var any_ready: bool = false
	for o: MergeGame.Order in game.orders:
		if not game.cells_for(o).is_empty():
			any_ready = true
	_tip = tips.current(not pair.is_empty(), any_ready)
	_board.tip_kind = _tip if _tip != Tips.SERVE else ""
	_board.tip_cells.clear()
	if _tip == Tips.CRATE:
		_board.tip_cells.append(game.bal.crate_cell)
	elif _tip == Tips.MERGE:
		_board.tip_cells.append_array(pair)
	if _tip != "":
		_line.text = Tips.text(_tip)
		_line.add_theme_color_override("font_color", Ui.col("ink"))
		_line_sub.visible = false
	elif _line.text == "" or _line.text == Tips.text(Tips.SERVE) or _line.text == Tips.text(Tips.MERGE) or _line.text == Tips.text(Tips.CRATE):
		_say(Strings.TIP_MERGE if TapInput.find_pair(game.board).size() > 0 else Strings.TIP_CRATE, "")
		_line.add_theme_color_override("font_color", Ui.col("muted"))
	_board.redraw()


func _refresh() -> void:
	_hud.refresh()
	_rebuild_orders()
	_update_tip()
	_board.redraw()


## Fills the tickets. Cards stay and are only drawn again when what they show has changed.
func _rebuild_orders() -> void:
	var first: bool = _cards.is_empty()
	for i: int in game.orders.size():
		if i >= _cards.size():
			var fresh_card: OrderCard = OrderCard.new()
			fresh_card.game = game
			fresh_card.index = i
			fresh_card.pressed.connect(serve.bind(i))
			_orders.add_child(fresh_card)
			_cards.append(fresh_card)
		var card: OrderCard = _cards[i]
		var was_ready: bool = card.ready_to_serve and card.order == game.orders[i]
		card.order = game.orders[i]
		if not card.is_current():
			card.build()
			if card.ready_to_serve and not was_ready and not first:
				card.invite()


func _save() -> void:
	var d: Dictionary = meta.to_save()
	for k: String in d:
		Save.data[k] = d[k]
	Save.set_value(SAVE_KEY, game.to_dict())


## Tells the player about the most important thing that just happened around the board.
func _notes(notes: Array[Dictionary]) -> void:
	if notes.is_empty():
		return
	store(meta)
	var looks: Array[String] = []
	for n: Dictionary in notes:
		if str(n["kind"]) == "look":
			looks.append(str(n["id"]))
	for n: Dictionary in notes:
		if str(n["kind"]) == "specials_done":
			Sfx.play("level")
			Sfx.feel("success")
			_board.stage.burst(Vector2(game.board.w * 0.5, game.board.h * 0.5), -1, 24)
			show_today(true, looks)
			return
	var line: String = ""
	var sub: String = ""
	for kind: String in ["look", "achievement", "goal", "best_day", "fastest"]:
		for n: Dictionary in notes:
			if str(n["kind"]) != kind:
				continue
			match kind:
				"look":
					line = Strings.NEW_LOOK % MetaUi.look_name(str(n["id"]))
				"achievement":
					line = Strings.NEW_ACHIEVEMENT % str(Strings.ACH_NAMES.get(str(n["id"]), ""))
				"goal":
					line = Strings.GOAL_DONE % MetaUi.goal_text(meta.specials.goals[int(n["index"])], game.bal)
					sub = Strings.GOALS_LEFT % meta.specials.done_count()
				"best_day":
					line = Strings.NEW_BEST_DAY % meta.stats.best_day
				"fastest":
					line = Strings.NEW_FASTEST % MetaUi.clock_text(meta.stats.fastest_fresh)
			break
		if line != "":
			break
	if line != "":
		Sfx.play("good")
		_say(line, sub)


## Asked once, when even the lightest 3D level is slow on this phone.
func _offer_simple() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(Ui.label(Strings.SIMPLE_BODY, Ui.fs("body"), Ui.col("ink")))
	var yes: Button = Ui.button(Strings.SIMPLE_YES, func() -> void:
		Save.set_value("graphics", Graphics.SET_SIMPLE)
		_watch = null
		_board.set_quality(Graphics.Level.SIMPLE)
		_close_sheet())
	box.add_child(yes)
	box.add_child(Ui.button(Strings.SIMPLE_NO, _close_sheet, 0.0, "SecondaryButton"))
	_show_sheet(box, Strings.SIMPLE_TITLE)
	yes.grab_focus.call_deferred()


func _first_win() -> void:
	_board.stage.burst(Vector2(game.board.w * 0.5, game.board.h * 0.5), -1, 24)
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(Ui.label(Strings.FIRST_BODY, Ui.fs("body"), Ui.col("ink")))
	box.add_child(MetaUi.specials_card(meta, Callable()))
	var ok: Button = Ui.button(Strings.KEEP, _close_sheet)
	box.add_child(ok)
	_show_sheet(box, Strings.FIRST_TITLE)
	ok.grab_focus.call_deferred()


## Today's specials, bests and the next look. done shows it as the end of the day's specials.
func show_today(done: bool = false, new_looks: Array[String] = []) -> void:
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	if done:
		box.add_child(Ui.label(Strings.DONE_BODY, Ui.fs("body"), Ui.col("ink")))
	for id: String in new_looks:
		box.add_child(Ui.label(Strings.NEW_LOOK % MetaUi.look_name(id), Ui.fs("label"), Ui.col("success")))
	box.add_child(MetaUi.specials_card(meta, Callable() if done else func(i: int) -> void:
		if meta.swap(i):
			store(meta)
			show_today()))
	var key: String = DayKey.today()
	box.add_child(Ui.label(Strings.DAY_SERVED % [meta.stats.today_served(key), meta.stats.best_day], Ui.fs("label"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT))
	var fastest: String = MetaUi.clock_text(meta.stats.fastest_fresh) if meta.stats.fastest_fresh > 0.0 else Strings.NONE_YET
	box.add_child(Ui.label(Strings.DAY_FASTEST % fastest, Ui.fs("label"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT))
	box.add_child(MetaUi.next_look_row(meta))
	var keep: Button = Ui.button(Strings.KEEP, _close_sheet)
	box.add_child(keep)
	box.add_child(Ui.button(Strings.HOME, func() -> void:
		var s: Shell = _shell()
		if s != null:
			s.close_sheet()
			s.show_title(), 0.0, "SecondaryButton"))
	_show_sheet(box, Strings.DONE_TITLE if done else Strings.TODAY)
	keep.grab_focus.call_deferred()


func _shell() -> Shell:
	var n: Node = get_parent()
	while n != null and not n is Shell:
		n = n.get_parent()
	return n as Shell


func _shell_has_sheet() -> bool:
	var s: Shell = _shell()
	return s != null and s.has_sheet()


func _show_sheet(content: Control, title: String) -> void:
	var s: Shell = _shell()
	if s != null:
		s.show_sheet(content, title)


func _close_sheet() -> void:
	var s: Shell = _shell()
	if s != null:
		s.close_sheet()
	_board.grab_focus.call_deferred()
