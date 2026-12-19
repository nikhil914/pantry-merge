extends Shell

var balance: MergeBalance = load("res://data/balance.tres")


func app_title() -> String:
	return Strings.APP


func tagline() -> String:
	return Strings.TAGLINE


func play_label() -> String:
	return Strings.PLAY_CONTINUE if Save.get_value("pantry") is Dictionary else Strings.PLAY_NEW


func game_title() -> String:
	return Strings.PANTRY


func home_art() -> Control:
	var art: HomeArt = HomeArt.new()
	art.bal = balance
	return art


func title_extras(box: VBoxContainer) -> void:
	var saved: Variant = Save.get_value("pantry")
	if saved is Dictionary:
		var d: Dictionary = saved
		box.add_child(Ui.label(Strings.HOME_STATS % [int(d.get("level", 1)), int(d.get("coins", 0))], Ui.fs("label"), Ui.col("muted")))


func home_buttons(box: VBoxContainer) -> void:
	box.add_child(Ui.button(Strings.RECIPE_BOOK, show_book, 0.0, "SecondaryButton"))


func game_bar_extras(bar: HBoxContainer) -> void:
	bar.add_child(Ui.icon_button("help", Strings.HELP, func() -> void:
		var view: PantryView = _game as PantryView
		if view != null:
			view.show_help()))


func settings_extras(box: VBoxContainer) -> void:
	box.add_child(_setting_row(Strings.SET_GRAPHICS, "graphics", Strings.GRAPHICS, Graphics.AUTO, false))
	box.add_child(_setting_row(Strings.SET_SHAKE, "shake", Strings.SHAKES, 2, false))
	var b: Button = Ui.button(Strings.SET_TIPS_AGAIN, func() -> void: pass, 360.0, "SecondaryButton")
	b.pressed.connect(func() -> void:
		Save.set_value("tips", [])
		b.text = Strings.SET_TIPS_DONE
		b.disabled = true)
	box.add_child(_row(Strings.SET_TIPS, b))


func show_book() -> void:
	_set_screen("book")
	var game: MergeGame = MergeGame.new(balance)
	var saved: Variant = Save.get_value("pantry")
	var level: int = 1
	if saved is Dictionary and game.from_dict(saved):
		level = game.level
	var found: Discovery = Discovery.new()
	found.from_array(Save.get_value("discovered", []))
	if saved is Dictionary:
		found.seed_from_board(game.board)
	var box: VBoxContainer = Ui.vbox()
	box.add_child(_top_bar(Strings.RECIPE_BOOK, show_title))
	var total: int = 0
	for ch: MergeChain in balance.chains:
		total += ch.tiers.size()
	box.add_child(Ui.label(Strings.BOOK_FOUND % [found.count(), total], Ui.fs("label"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT))
	var book: RecipeBook = RecipeBook.new()
	book.setup(balance, found, level)
	box.add_child(book)
	_root.add_child(box)


func make_game(_level: int) -> Control:
	var view: PantryView = PantryView.new()
	view.setup(balance)
	return view
