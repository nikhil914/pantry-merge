class_name Shell
extends Control
## Base main scene: home, level grid, settings, game host, results, sheets and back handling.
## Each app extends this and overrides the hooks in the first block.

## Clear space when the phone reports nothing: a status strip on top, and at the bottom the strip where
## Android takes swipes, which it does not report while the app is full screen.
const EDGE_TOP: int = Tokens.SPACE[4]
const EDGE_GESTURE: int = Tokens.SPACE[4]
const LEVEL_COLUMNS: int = 4
const LEVEL_TILE: int = 210
const LICENCES_H: int = 720

var _bg: ColorRect
var _root: MarginContainer
var _margins: Vector4i = Vector4i.ZERO
var _overlay: Control
var _screen: String = ""
var _level: int = 0
var _game: Control


func app_title() -> String:
	return ""


func tagline() -> String:
	return ""


func level_count() -> int:
	return 0


func level_name(level: int) -> String:
	return "Level %d" % (level + 1)


## Returns a Control with signal finished(won: bool, stars: int, text: String).
func make_game(_level_index: int) -> Control:
	return Control.new()


## Adds lines under the title, for example a best score.
func title_extras(_box: VBoxContainer) -> void:
	pass


## Drawing above the title on the home screen, or null.
func home_art() -> Control:
	return null


## Extra buttons on the home screen under Play.
func home_buttons(_box: VBoxContainer) -> void:
	pass


## Extra icon buttons at the right of the game's top bar.
func game_bar_extras(_bar: HBoxContainer) -> void:
	pass


## Title shown in the game's top bar when there are no levels.
func game_title() -> String:
	return app_title()


func play_label() -> String:
	return "Play"


## Extra rows at the end of the settings list.
func settings_extras(_box: VBoxContainer) -> void:
	pass


func _ready() -> void:
	Ui.load_settings()
	theme = Ui.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg = ColorRect.new()
	_bg.color = Ui.col("bg")
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_root = MarginContainer.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	fit_safe_area()
	resized.connect(fit_safe_area)
	show_title()


## Cutouts and bars on each side in canvas px, as left, top, right, bottom. window and safe are in
## window px; an empty safe area, as on desktop and headless, means none.
static func insets(window: Vector2, canvas: Vector2, safe: Rect2) -> Vector4:
	if window.x <= 0.0 or window.y <= 0.0 or not safe.has_area():
		return Vector4.ZERO
	var k: Vector2 = canvas / window
	var far: Vector2 = window - safe.end
	var most: Vector2 = canvas * 0.2
	return Vector4(clampf(safe.position.x * k.x, 0.0, most.x), clampf(safe.position.y * k.y, 0.0, most.y),
		clampf(far.x * k.x, 0.0, most.x), clampf(far.y * k.y, 0.0, most.y))


## Screen margins for those insets: never less than the page padding.
static func margins(inset: Vector4, touch: bool) -> Vector4i:
	var gap: float = float(Tokens.SPACE[0])
	return Vector4i(maxi(Ui.PAD, ceili(inset.x)), maxi(EDGE_TOP, ceili(inset.y + gap)),
		maxi(Ui.PAD, ceili(inset.z)), maxi(EDGE_GESTURE if touch else Ui.PAD, ceili(inset.w + gap)))


## Keeps every screen clear of the display cutout and the gesture bar.
func fit_safe_area() -> void:
	var touch: bool = OS.has_feature("mobile")
	var found: Vector4 = Vector4.ZERO
	if touch:
		found = insets(Vector2(DisplayServer.window_get_size()), get_viewport_rect().size, Rect2(DisplayServer.get_display_safe_area()))
	_margins = margins(found, touch)
	_root.add_theme_constant_override("margin_left", _margins.x)
	_root.add_theme_constant_override("margin_top", _margins.y)
	_root.add_theme_constant_override("margin_right", _margins.z)
	_root.add_theme_constant_override("margin_bottom", _margins.w)


## Re-reads settings and rebuilds the theme, for example after the theme setting changes.
func refresh_theme() -> void:
	Ui.load_settings()
	theme = Ui.theme()
	_bg.color = Ui.col("bg")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and _root != null:
		fit_safe_area()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
		get_viewport().set_input_as_handled()


func go_back() -> void:
	if _overlay != null:
		var was_results: bool = _overlay.has_meta("results")
		close_sheet()
		if was_results:
			_leave_game()
		return
	match _screen:
		"game":
			_leave_game()
		"levels", "settings":
			show_title()
		_:
			if _screen != "title":
				show_title()
			else:
				_ask_quit()


func has_sheet() -> bool:
	return _overlay != null


func show_title() -> void:
	_set_screen("title")
	var box: VBoxContainer = Ui.vbox(Ui.GAP * 2)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(Ui.spacer())
	var art: Control = home_art()
	if art != null:
		box.add_child(art)
	box.add_child(Ui.label(app_title(), Ui.fs("display") + 24, Ui.col("ink")))
	box.add_child(Ui.label(tagline(), Ui.fs("body"), Ui.col("muted")))
	title_extras(box)
	box.add_child(Ui.spacer())
	var play: Button = Ui.button(play_label(), func() -> void:
		if level_count() > 0:
			show_levels()
		else:
			start_game(0))
	box.add_child(play)
	home_buttons(box)
	box.add_child(Ui.button(Strings.SETTINGS, show_settings, 0.0, "SecondaryButton"))
	box.add_child(Ui.spacer())
	_root.add_child(box)
	play.grab_focus.call_deferred()


func show_levels() -> void:
	_set_screen("levels")
	var box: VBoxContainer = Ui.vbox()
	box.add_child(_top_bar("Levels", show_title))
	box.add_child(Ui.label("%d stars" % Save.total_stars(), Ui.fs("body"), Ui.col("ink")))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid: GridContainer = GridContainer.new()
	grid.columns = LEVEL_COLUMNS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", Ui.GAP)
	grid.add_theme_constant_override("v_separation", Ui.GAP)
	var first_open: Button = null
	for i: int in level_count():
		var tile: Button = Button.new()
		tile.custom_minimum_size = Vector2(LEVEL_TILE, LEVEL_TILE)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var open: bool = Save.is_unlocked(i)
		tile.disabled = not open
		tile.accessibility_name = level_name(i)
		var inner: VBoxContainer = Ui.vbox(4)
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(Ui.label(str(i + 1) if open else "-", Ui.fs("title"), Ui.col("on_primary") if open else Ui.col("muted")))
		var stars: StarRow = Ui.stars(Save.stars(i), 40.0)
		stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inner.add_child(stars)
		for c: Node in inner.get_children():
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(inner)
		var idx: int = i
		tile.pressed.connect(func() -> void:
			Sfx.play("tap")
			start_game(idx))
		grid.add_child(tile)
		if open:
			first_open = tile
	scroll.add_child(grid)
	box.add_child(scroll)
	_root.add_child(box)
	if first_open != null:
		first_open.grab_focus.call_deferred()


func show_settings() -> void:
	_set_screen("settings")
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(_top_bar(Strings.SETTINGS, show_title))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list: VBoxContainer = Ui.vbox(Ui.GAP)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(_setting_row(Strings.SET_SOUND, "sound", [Strings.OFF, Strings.ON], 1, false))
	list.add_child(_setting_row(Strings.SET_HAPTICS, "haptics", [Strings.OFF, Strings.ON], 1, false))
	list.add_child(_setting_row(Strings.SET_THEME, "theme", Strings.THEMES, 0, true))
	list.add_child(_setting_row(Strings.SET_TEXT, "text_scale", Strings.TEXT_SIZES, 0, true))
	list.add_child(_setting_row(Strings.SET_MOTION, "reduce_motion", [Strings.OFF, Strings.ON], 1 if Tokens.reduce_motion else 0, true))
	settings_extras(list)
	list.add_child(_row(Strings.SET_CREDITS, Ui.button(Strings.SET_CREDITS, func() -> void:
		var body: VBoxContainer = Ui.vbox()
		body.add_child(Ui.label(Strings.CREDITS_BODY, Ui.fs("label"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT))
		body.add_child(_licences())
		show_sheet(body, Strings.SET_CREDITS), 360.0, "SecondaryButton")))
	var privacy: Button = Ui.button(Strings.SET_PRIVACY_OPEN, func() -> void: OS.shell_open(Strings.PRIVACY_URL), 360.0, "SecondaryButton")
	privacy.accessibility_name = "%s: %s" % [Strings.SET_PRIVACY, Strings.SET_PRIVACY_OPEN]
	list.add_child(_row(Strings.SET_PRIVACY, privacy))
	scroll.add_child(list)
	box.add_child(scroll)
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	var ver: Label = Ui.label("%s %s" % [app_title(), version], Ui.fs("caption"), Ui.col("muted"))
	box.add_child(ver)
	if OS.is_debug_build():
		# Debug builds: five taps on the version toggle the performance overlay on the board.
		ver.mouse_filter = Control.MOUSE_FILTER_STOP
		var taps: Array[int] = [0]
		ver.gui_input.connect(func(ev: InputEvent) -> void:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb == null or not mb.pressed:
				return
			taps[0] += 1
			if taps[0] >= 5:
				taps[0] = 0
				var on: bool = not bool(Save.get_value("perf_overlay", false))
				Save.set_value("perf_overlay", on)
				ver.text = Strings.PERF_ON if on else Strings.PERF_OFF)
	_root.add_child(box)


## Full licence texts for the font and the engine, in a scroll area so they fit at any text size.
func _licences() -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, LICENCES_H)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var text: String = "%s\n\n%s\n\n%s" % [Strings.LICENCE_ENGINE, Engine.get_license_text().strip_edges(), FileAccess.get_file_as_string("res://kit/Fredoka-OFL.txt").strip_edges()]
	var l: Label = Ui.label(text, Ui.fs("caption"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(l)
	return scroll


## A labelled row with a button that cycles through values. Booleans are stored as bool, others as int.
func _setting_row(text: String, key: String, values: Array[String], fallback: int, rebuild: bool) -> Control:
	var b: Button = Ui.button("", func() -> void: pass, 360.0, "SecondaryButton")
	var is_bool: bool = values.size() == 2 and values[0] == Strings.OFF
	var read: Callable = func() -> int:
		var v: Variant = Save.get_value(key)
		if v == null:
			return fallback
		return (1 if bool(v) else 0) if is_bool else int(v)
	var paint: Callable = func() -> void:
		b.text = values[int(read.call()) % values.size()]
		b.accessibility_name = "%s: %s" % [text, b.text]
	paint.call()
	b.pressed.connect(func() -> void:
		var next: int = (int(read.call()) + 1) % values.size()
		Save.set_value(key, next == 1 if is_bool else next)
		if rebuild:
			refresh_theme()
			show_settings()
		else:
			paint.call())
	return _row(text, b)


func _row(text: String, control: Control) -> PanelContainer:
	var p: PanelContainer = Ui.panel(Ui.col("surface"), Tokens.RADIUS_CARD)
	var h: HBoxContainer = Ui.hbox()
	var l: Label = Ui.label(text, Ui.fs("body"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(control)
	p.add_child(h)
	return p


func start_game(level: int) -> void:
	_set_screen("game")
	_level = level
	var box: VBoxContainer = Ui.vbox()
	var title: String = level_name(level) if level_count() > 0 else game_title()
	var bar: HBoxContainer = _top_bar(title, _leave_game)
	game_bar_extras(bar)
	box.add_child(bar)
	_game = make_game(level)
	_game.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game.connect("finished", _on_finished)
	box.add_child(_game)
	_root.add_child(box)


func _leave_game() -> void:
	if level_count() > 0:
		show_levels()
	else:
		show_title()


func _on_finished(won: bool, stars: int, text: String) -> void:
	if won and level_count() > 0:
		Save.set_stars(_level, stars)
	Sfx.play("win" if won else "lose")
	Sfx.buzz(60)
	var box: VBoxContainer = Ui.vbox(Ui.GAP * 2)
	if won and stars > 0:
		var row: StarRow = Ui.stars(stars, 110.0)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(row)
	if text != "":
		box.add_child(Ui.label(text, Ui.fs("body"), Ui.col("ink")))
	var has_next: bool = won and level_count() > 0 and _level + 1 < level_count()
	var focus: Button = null
	if has_next:
		focus = Ui.button("Next", func() -> void:
			close_sheet()
			start_game(_level + 1))
		box.add_child(focus)
	var again: Button = Ui.button("Play again" if level_count() == 0 else "Retry", func() -> void:
		close_sheet()
		start_game(_level), 0.0, "SecondaryButton" if has_next else "")
	box.add_child(again)
	show_sheet(box, "Well played!" if won else "Out of luck").set_meta("results", true)
	(focus if focus != null else again).grab_focus.call_deferred()


func _ask_quit() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	var stay: Button = Ui.button(Strings.QUIT_STAY, close_sheet)
	box.add_child(stay)
	box.add_child(Ui.button(Strings.QUIT_GO, func() -> void: get_tree().quit(), 0.0, "SecondaryButton"))
	show_sheet(box, Strings.QUIT % app_title())
	stay.grab_focus.call_deferred()


## Bottom sheet over a scrim. Tap the scrim or press back to close. Returns the scrim node.
func show_sheet(content: Control, title: String = "") -> Control:
	close_sheet()
	Sfx.play("sheet")
	var shade: ColorRect = ColorRect.new()
	shade.color = Ui.col("scrim")
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(ev: InputEvent) -> void:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not shade.has_meta("results"):
			close_sheet())
	var panel: PanelContainer = Ui.panel(Ui.col("surface"), Tokens.RADIUS_SHEET)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var col: VBoxContainer = Ui.vbox(Ui.GAP)
	var head: HBoxContainer = Ui.hbox()
	if title != "":
		var t: Label = Ui.label(title, Ui.fs("title"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(t)
	else:
		head.add_child(Ui.spacer())
	head.add_child(Ui.icon_button("close", Strings.CLOSE, close_sheet))
	col.add_child(head)
	col.add_child(content)
	var m: MarginContainer = Ui.margin(col, Ui.PAD)
	m.add_theme_constant_override("margin_bottom", maxi(Ui.PAD * 2, _margins.w + Ui.PAD / 2))
	panel.add_child(m)
	shade.add_child(panel)
	add_child(shade)
	_overlay = shade
	shade.modulate.a = 0.0
	shade.create_tween().tween_property(shade, "modulate:a", 1.0, Tokens.fade("base")).set_ease(Tween.EASE_OUT)
	return shade


func close_sheet() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null


func _set_screen(screen_name: String) -> void:
	close_sheet()
	_screen = screen_name
	_game = null
	Ui.clear(_root)


func _top_bar(title: String, on_back: Callable) -> HBoxContainer:
	var bar: HBoxContainer = Ui.hbox()
	bar.add_child(Ui.icon_button("back", Strings.BACK, on_back))
	var l: Label = Ui.label(title, Ui.fs("title"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(l)
	return bar
