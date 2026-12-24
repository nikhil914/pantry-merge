class_name Ui
extends RefCounted
## Theme and widget helpers shared by every screen. Colours and sizes come from Tokens.

const BUTTON_H: int = Tokens.TARGET
const RADIUS: int = Tokens.RADIUS_CARD
const GAP: int = 24
const PAD: int = 40
## Depth of the lip under a play-screen button, and how far it sinks when pressed.
const LIP: int = 12
const SINK: int = 8


static func col(role: String) -> Color:
	return Tokens.col(role)


static func fs(role: String) -> int:
	return Tokens.font(role)


## Reads theme, text size and reduce motion from the save into Tokens.
static func load_settings() -> void:
	Tokens.dark = Tokens.resolve_dark(int(Save.get_value("theme", 0)), DisplayServer.is_dark_mode())
	Tokens.text_scale = Tokens.TEXT_SCALES[clampi(int(Save.get_value("text_scale", 0)), 0, Tokens.TEXT_SCALES.size() - 1)]
	var rm: Variant = Save.get_value("reduce_motion")
	Tokens.reduce_motion = bool(rm) if rm != null else DisplayServer.accessibility_should_reduce_animation()


static func theme() -> Theme:
	var t: Theme = Theme.new()
	t.default_font = load("res://kit/Fredoka.ttf")
	t.default_font_size = fs("body")
	t.set_color("font_color", "Label", col("ink"))
	_button_styles(t, "Button", col("primary"), col("on_primary"))
	t.set_type_variation("SecondaryButton", "Button")
	_button_styles(t, "SecondaryButton", col("surface_alt"), col("ink"))
	t.set_type_variation("SuccessButton", "Button")
	_button_styles(t, "SuccessButton", col("success"), col("on_success"))
	# Buttons of the play screen have a lip along the bottom that goes down when pressed.
	t.set_type_variation("PlayButton", "Button")
	_button_styles(t, "PlayButton", col("surface_alt"), col("ink"), LIP)
	t.set_type_variation("ServeButton", "Button")
	_button_styles(t, "ServeButton", col("success"), col("on_success"), LIP)
	var strong: FontVariation = FontVariation.new()
	strong.base_font = t.default_font
	strong.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 560}
	t.set_type_variation("StrongLabel", "Label")
	t.set_font("font", "StrongLabel", strong)
	t.set_stylebox("panel", "PanelContainer", box(col("surface")))
	t.set_stylebox("grabber", "VScrollBar", box(col("primary"), 12))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(col("primary"), 12))
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0), 12))
	return t


static func _button_styles(t: Theme, type: String, bg: Color, fg: Color, lip: int = 0) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb: StyleBoxFlat = box(bg, Tokens.RADIUS_CARD)
		if lip > 0 and state != "focus":
			sb.border_color = bg.darkened(0.24)
			sb.border_width_bottom = lip
		match state:
			"pressed":
				sb.bg_color = bg.darkened(0.15 if lip == 0 else 0.06)
				if lip > 0:
					sb.border_width_bottom = lip - SINK
					sb.expand_margin_top = -float(SINK)
			"hover":
				sb.bg_color = bg.lightened(0.06)
			"disabled":
				sb.bg_color = col("surface_alt").lerp(col("bg"), 0.4)
			"focus":
				sb.bg_color = Color(0, 0, 0, 0)
				sb.border_color = col("ink")
				sb.set_border_width_all(6)
				sb.set_expand_margin_all(6)
		t.set_stylebox(state, type, sb)
	for key: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(key, type, fg)
	t.set_color("font_disabled_color", type, col("muted"))
	t.set_font_size("font_size", type, fs("body"))


static func box(color: Color, radius: int = RADIUS) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = PAD * 0.75
	sb.content_margin_right = PAD * 0.75
	sb.content_margin_top = PAD * 0.4
	sb.content_margin_bottom = PAD * 0.4
	sb.anti_aliasing = true
	return sb


## Height of one line of text in a type role, in canvas px.
static func line_h(role: String) -> float:
	return (load("res://kit/Fredoka.ttf") as Font).get_height(fs(role))


## kind: "" for primary, "SecondaryButton" or "SuccessButton".
static func button(text: String, on_press: Callable, min_w: float = 0.0, kind: String = "") -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, BUTTON_H)
	b.theme_type_variation = kind
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		on_press.call())
	return b


static func icon_button(icon: String, name: String, on_press: Callable) -> IconButton:
	var b: IconButton = IconButton.new()
	b.icon_name = icon
	b.accessibility_name = name
	b.tooltip_text = name
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		on_press.call())
	return b


static func label(text: String, size: int = -1, color: Color = Color.TRANSPARENT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size if size > 0 else fs("body"))
	l.add_theme_color_override("font_color", color if color.a > 0.0 else col("ink"))
	return l


static func panel(color: Color = Color.TRANSPARENT, radius: int = RADIUS) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color if color.a > 0.0 else col("surface"), radius))
	return p


static func vbox(gap: int = GAP) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func hbox(gap: int = GAP) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func margin(child: Control, pad: int = PAD) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, pad)
	m.add_child(child)
	return m


static func spacer() -> Control:
	var c: Control = Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func stars(n: int, size: float = 56.0, of: int = 3) -> StarRow:
	var row: StarRow = StarRow.new()
	row.filled = n
	row.total = of
	row.star_size = size
	row.custom_minimum_size = Vector2(size * of * 1.15, size)
	return row


static func clear(node: Node) -> void:
	for c: Node in node.get_children():
		node.remove_child(c)
		c.queue_free()
