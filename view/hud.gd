class_name PantryHud
extends HBoxContainer
## Level with XP bar, coins, and energy with its countdown. Tapping energy opens the refill sheet.

signal energy_pressed

var game: MergeGame
var _level: Label
var _level_chip: PanelContainer
var _xp: ProgressBar
var _coins: Label
var _coin_chip: PanelContainer
var _energy: Button
var _energy_count: Label
var _energy_next: Label
var _coin_tween: Tween
var _xp_tween: Tween


## One height for every chip: a full touch target, taller only when large text needs it for two lines.
static func chip_height() -> float:
	return maxf(float(Tokens.TARGET), Ui.line_h("title") + Ui.line_h("caption") + float(Ui.LIP) + 8.0)


func _ready() -> void:
	add_theme_constant_override("separation", Tokens.space(1))
	var lvl: PanelContainer = _chip()
	_level_chip = lvl
	lvl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvl.size_flags_stretch_ratio = 1.15
	var lv: VBoxContainer = Ui.vbox(6)
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	_level = Ui.label("", Ui.fs("label"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT)
	_level.theme_type_variation = "StrongLabel"
	lv.add_child(_level)
	_xp = ProgressBar.new()
	_xp.show_percentage = false
	_xp.step = 0.01
	_xp.custom_minimum_size = Vector2(0, 22)
	_xp.add_theme_stylebox_override("background", Ui.box(Ui.col("surface_alt"), 11))
	var fill: StyleBoxFlat = Ui.box(Ui.col("primary"), 11)
	fill.content_margin_left = 0
	fill.content_margin_right = 0
	_xp.add_theme_stylebox_override("fill", fill)
	_xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv.add_child(_xp)
	lvl.add_child(lv)
	add_child(lvl)

	_coin_chip = _chip()
	_coin_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ch: HBoxContainer = Ui.hbox(12)
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	ch.add_child(UiIcons.Glyph.new("coin", Ui.col("gold"), 60))
	_coins = Ui.label("", Ui.fs("title"), Ui.col("ink"))
	_coins.theme_type_variation = "StrongLabel"
	_coins.autowrap_mode = TextServer.AUTOWRAP_OFF
	ch.add_child(_coins)
	_coin_chip.add_child(ch)
	add_child(_coin_chip)

	_energy = Button.new()
	_energy.theme_type_variation = "PlayButton"
	_energy.custom_minimum_size = Vector2(0, chip_height())
	_energy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_energy.size_flags_stretch_ratio = 1.35
	_energy.pressed.connect(func() -> void:
		Sfx.play("tap")
		energy_pressed.emit())
	var eh: HBoxContainer = Ui.hbox(10)
	eh.alignment = BoxContainer.ALIGNMENT_CENTER
	eh.set_anchors_preset(Control.PRESET_FULL_RECT)
	eh.offset_bottom = -Ui.LIP
	_energy.button_down.connect(func() -> void: eh.position.y = Ui.SINK)
	_energy.button_up.connect(func() -> void: eh.position.y = 0.0)
	eh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eh.add_child(UiIcons.Glyph.new("bolt", Ui.col("gold"), 56))
	var ev: VBoxContainer = Ui.vbox(0)
	ev.alignment = BoxContainer.ALIGNMENT_CENTER
	ev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_energy_count = Ui.label("", Ui.fs("title"), Ui.col("ink"))
	_energy_count.theme_type_variation = "StrongLabel"
	_energy_next = Ui.label("", Ui.fs("caption"), Ui.col("muted"))
	for l: Label in [_energy_count, _energy_next]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		ev.add_child(l)
	eh.add_child(ev)
	_energy.add_child(eh)
	add_child(_energy)
	refresh()


func _chip() -> PanelContainer:
	var p: PanelContainer = Ui.panel(Ui.col("surface"), Tokens.RADIUS_CARD)
	p.custom_minimum_size = Vector2(0, chip_height())
	return p


func refresh() -> void:
	var now: float = Time.get_unix_time_from_system()
	_level.text = Strings.LEVEL % game.level
	_fill_xp()
	_level_chip.accessibility_name = "%s, %s" % [_level.text, Strings.XP % [game.xp, game.xp_needed()]]
	_coins.text = Strings.COINS % game.coins
	_coin_chip.accessibility_name = Strings.COINS_NAME % game.coins
	_energy_count.text = Strings.ENERGY % [game.energy, game.bal.energy_max]
	var wait: float = game.seconds_to_next_energy(now)
	var full: bool = game.energy >= game.bal.energy_max
	_energy_next.text = "" if full else Strings.ENERGY_NEXT % [int(wait) / 60, int(wait) % 60]
	_energy_next.visible = not full
	_energy_count.add_theme_color_override("font_color", Ui.col("danger") if game.energy == 0 else Ui.col("ink"))
	_energy.accessibility_name = Strings.ENERGY_NAME % [game.energy, game.bal.energy_max] + ("" if full else ", " + _energy_next.text)


## Slides the bar up to the new XP. A new level or reduce motion sets it at once.
func _fill_xp() -> void:
	var need: float = float(game.xp_needed())
	var at_once: bool = Tokens.reduce_motion or not is_equal_approx(_xp.max_value, need) or float(game.xp) < _xp.value
	if at_once:
		if _xp_tween != null:
			_xp_tween.kill()
		_xp.max_value = need
		_xp.value = game.xp
	elif float(game.xp) > _xp.value and (_xp_tween == null or not _xp_tween.is_running()):
		_xp_tween = create_tween()
		_xp_tween.tween_property(_xp, "value", float(game.xp), Tokens.dur("slow")).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## Small bounce on the coin chip, timed for when the coins fly in.
func bump_coins() -> void:
	if Tokens.reduce_motion:
		return
	if _coin_tween != null:
		_coin_tween.kill()
	_coin_chip.scale = Vector2.ONE
	_coin_chip.pivot_offset = _coin_chip.size * 0.5
	_coin_tween = create_tween()
	_coin_tween.tween_interval(Tokens.dur("slow"))
	_coin_tween.tween_property(_coin_chip, "scale", Vector2(1.1, 1.1), Tokens.dur("fast")).set_ease(Tween.EASE_OUT)
	_coin_tween.tween_property(_coin_chip, "scale", Vector2.ONE, Tokens.dur("base")).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func coins_center() -> Vector2:
	return _coin_chip.get_global_rect().get_center()
