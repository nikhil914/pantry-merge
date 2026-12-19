extends Shell

var balance: MergeBalance = load("res://data/balance.tres")
var meta: PantryMeta
var _today_btn: IconButton


func _ready() -> void:
	meta = PantryMeta.new(balance)
	meta.from_save(Save.data)
	_open_day()
	super()
	# First launch opens straight on the board; home comes after.
	if not Save.get_value("pantry") is Dictionary:
		start_game.call_deferred(0)


func _open_day() -> void:
	meta.open_day(DayKey.today(), _saved_level(), _found_count())
	PantryView.store(meta)


func app_title() -> String:
	return Strings.APP


func tagline() -> String:
	return "" if meta.extras_open() else Strings.TAGLINE


func play_label() -> String:
	return Strings.PLAY_CONTINUE if Save.get_value("pantry") is Dictionary else Strings.PLAY_NEW


func game_title() -> String:
	return Strings.PANTRY


func home_art() -> Control:
	if Graphics.is_3d(Graphics.current()):
		var hero: HomeHero3D = HomeHero3D.new()
		hero.bal = balance
		hero.compact = meta.extras_open()
		hero.palette = Collection.palette(meta.looks.worn(meta.values()), Tokens.dark)
		return hero
	var art: HomeArt = HomeArt.new()
	art.bal = balance
	if meta.extras_open():
		art.custom_minimum_size = Vector2(0, 320)
	return art


func title_extras(box: VBoxContainer) -> void:
	var saved: Variant = Save.get_value("pantry")
	if saved is Dictionary:
		var d: Dictionary = saved
		box.add_child(Ui.label(Strings.HOME_STATS % [int(d.get("level", 1)), int(d.get("coins", 0))], Ui.fs("label"), Ui.col("muted")))
	if not meta.extras_open():
		return
	var used: int = meta.streak.take_note()
	if used > 0:
		PantryView.store(meta)
		box.add_child(Ui.label(Strings.FREEZE_USED if used == 1 else Strings.FREEZES_USED % used, Ui.fs("label"), Ui.col("ink")))
	elif meta.welcome_back:
		box.add_child(Ui.label(Strings.WELCOME_BACK, Ui.fs("label"), Ui.col("ink")))


func home_buttons(box: VBoxContainer) -> void:
	if not meta.extras_open():
		box.add_child(Ui.button(Strings.RECIPE_BOOK, show_book, 0.0, "SecondaryButton"))
		return
	if meta.specials.day != DayKey.today():
		_open_day()
	box.add_child(MetaUi.specials_card(meta, Callable()))
	var row: HBoxContainer = Ui.hbox(Ui.GAP)
	for b: Button in [Ui.button(Strings.RECIPES_SHORT, show_book, 0.0, "SecondaryButton"), Ui.button(Strings.TROPHIES_SHORT, show_trophies, 0.0, "SecondaryButton")]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	box.add_child(row)


func game_bar_extras(bar: HBoxContainer) -> void:
	_today_btn = Ui.icon_button("star", Strings.TODAY, func() -> void:
		var view: PantryView = _game as PantryView
		if view != null:
			view.show_today())
	_today_btn.visible = meta.extras_open()
	bar.add_child(_today_btn)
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


func _saved_game() -> MergeGame:
	var game: MergeGame = MergeGame.new(balance)
	var saved: Variant = Save.get_value("pantry")
	if saved is Dictionary and game.from_dict(saved):
		return game
	return null


func _saved_level() -> int:
	var game: MergeGame = _saved_game()
	return game.level if game != null else 1


func _discovery() -> Discovery:
	var found: Discovery = Discovery.new()
	found.from_array(Save.get_value("discovered", []))
	var game: MergeGame = _saved_game()
	if game != null:
		found.seed_from_board(game.board)
	return found


func _found_count() -> int:
	return _discovery().count()


func show_book() -> void:
	_set_screen("book")
	var level: int = _saved_level()
	var found: Discovery = _discovery()
	meta.level = level
	meta.found = found.count()
	var box: VBoxContainer = Ui.vbox()
	box.add_child(_top_bar(Strings.RECIPES_AND_LOOKS if meta.extras_open() else Strings.RECIPE_BOOK, show_title))
	box.add_child(Ui.label(Strings.BOOK_FOUND % [found.count(), meta.found_total], Ui.fs("label"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT))
	var book: RecipeBook = RecipeBook.new()
	var on_wear: Callable = func(id: String) -> void:
		if meta.looks.equip(id, meta.values()):
			Sfx.play("good")
			PantryView.store(meta)
			show_book()
	book.setup(balance, found, level, meta if meta.extras_open() else null, on_wear, Graphics.is_3d(Graphics.current()))
	box.add_child(book)
	_root.add_child(box)


func show_trophies() -> void:
	_set_screen("trophies")
	meta.level = _saved_level()
	meta.found = _found_count()
	var box: VBoxContainer = Ui.vbox()
	box.add_child(_top_bar(Strings.TROPHIES, show_title))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list: VBoxContainer = MetaUi.trophies(meta, DayKey.day_number(DayKey.today()))
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	box.add_child(scroll)
	_root.add_child(box)


func make_game(_level: int) -> Control:
	var view: PantryView = PantryView.new()
	view.setup(balance, meta)
	view.today_button = _today_btn
	return view


## Menus run at 30 fps to save battery; the board runs at 60.
func _set_screen(screen_name: String) -> void:
	super(screen_name)
	Engine.max_fps = 60 if screen_name == "game" else 30
