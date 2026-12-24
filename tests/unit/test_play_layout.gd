extends GutTest

var bal: MergeBalance


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)


func after_each() -> void:
	Tokens.text_scale = 1.0


func test_insets_scale_to_the_canvas() -> void:
	# A 1440x3200 phone with a 140 px cutout and a 60 px bar, drawn on a 1080 wide canvas.
	var inset: Vector4 = Shell.insets(Vector2(1440, 3200), Vector2(1080, 2400), Rect2(0, 140, 1440, 3000))
	assert_eq(inset, Vector4(0, 105, 0, 45))
	var m: Vector4i = Shell.margins(inset, true)
	assert_gt(m.y, 105, "clear of the cutout")
	assert_eq(m.w, Shell.EDGE_GESTURE, "clear of the gesture strip")
	assert_eq(m.x, Ui.PAD)


func test_no_safe_area_falls_back() -> void:
	assert_eq(Shell.insets(Vector2(540, 960), Vector2(1080, 1920), Rect2()), Vector4.ZERO)
	assert_eq(Shell.insets(Vector2.ZERO, Vector2(1080, 1920), Rect2(0, 0, 10, 10)), Vector4.ZERO)
	assert_eq(Shell.margins(Vector4.ZERO, false), Vector4i(Ui.PAD, Shell.EDGE_TOP, Ui.PAD, Ui.PAD))
	var odd: Vector4 = Shell.insets(Vector2(1080, 1920), Vector2(1080, 1920), Rect2(0, 1900, 10, 10))
	assert_true(odd.y <= 1920 * 0.2 and odd.z <= 1080 * 0.2, "a wrong report cannot swallow the screen")


func _view(text_scale: float) -> PantryView:
	Tokens.text_scale = text_scale
	var host: Control = Control.new()
	host.theme = Ui.theme()
	host.size = Vector2(1000, 1640)
	add_child_autofree(host)
	var game: MergeGame = MergeGame.new(bal)
	game.start(Time.get_unix_time_from_system())
	Save.data["pantry"] = game.to_dict()
	var view: PantryView = PantryView.new()
	view.setup(bal)
	host.add_child(view)
	view.size = host.size
	return view


func test_board_stays_put_whatever_the_text() -> void:
	var before: Variant = Save.data.get("pantry")
	for text_scale: float in Tokens.TEXT_SCALES:
		var view: PantryView = _view(text_scale)
		await wait_physics_frames(2)
		var board: Control = view.get("_board")
		var at: Rect2 = board.get_rect()
		assert_gt(at.size.y, 850.0, "room for the board at %.2f" % text_scale)
		var long_order: Array[Vector2i] = [Vector2i(3, 4), Vector2i(1, 5)]
		view.game.orders[0].items = long_order
		view.game.energy = 0
		view.game.energy_stamp = Time.get_unix_time_from_system()
		view.call("_refresh")
		for line: Array in [[Strings.BOARD_FULL, ""], ["Merged into Garden platter.", "Leaf 5 of 5 \u00b7 Top of the Leaf family"], ["", ""]]:
			view.call("_say", line[0], line[1])
			await wait_physics_frames(2)
			assert_eq(board.get_rect(), at, "text size %.2f: %s" % [text_scale, line[0]])
		var energy: Button = view.get("_hud").get("_energy")
		assert_gte(energy.size.y, float(Tokens.TARGET), "energy button is a full touch target")
		for card: OrderCard in view.get("_cards"):
			for l: Label in card.find_children("*", "Label", true, false):
				assert_true(l.get_global_rect().end.y <= card.get_global_rect().end.y, "%s fits its ticket at %.2f" % [l.text, text_scale])
	if before == null:
		Save.data.erase("pantry")
	else:
		Save.data["pantry"] = before


func test_tickets_are_kept_between_moves() -> void:
	var before: Variant = Save.data.get("pantry")
	var view: PantryView = _view(1.0)
	await wait_physics_frames(1)
	var cards: Array = (view.get("_cards") as Array).duplicate()
	var inner: Node = (cards[0] as Node).get_child(0)
	view.call("_refresh")
	assert_eq(view.get("_cards"), cards)
	assert_eq((cards[0] as Node).get_child(0), inner, "an unchanged ticket is not rebuilt")
	if before == null:
		Save.data.erase("pantry")
	else:
		Save.data["pantry"] = before
