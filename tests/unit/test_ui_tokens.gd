extends GutTest

const TEXT_ROLES: Array[String] = ["ink", "muted"]
const STATUS_ROLES: Array[String] = ["primary", "success", "danger", "gold"]


func after_each() -> void:
	Tokens.dark = false
	Tokens.text_scale = 1.0
	Tokens.reduce_motion = false


func _check(palette: Dictionary, label: String) -> void:
	for bg: String in ["bg", "surface"]:
		for role: String in TEXT_ROLES:
			var c: float = Tokens.contrast(palette[role], palette[bg])
			assert_gte(c, 4.5, "%s %s on %s: %.2f" % [label, role, bg, c])
		for role: String in STATUS_ROLES:
			var c: float = Tokens.contrast(palette[role], palette[bg])
			assert_gte(c, 3.0 if role != "gold" else 1.6, "%s %s on %s: %.2f" % [label, role, bg, c])
	assert_gte(Tokens.contrast(palette["on_primary"], palette["primary"]), 4.5, label + " on_primary")
	assert_gte(Tokens.contrast(palette["on_success"], palette["success"]), 4.5, label + " on_success")
	assert_gte(Tokens.contrast(palette["ink"], palette["surface_alt"]), 4.5, label + " ink on surface_alt")


func test_status_colours_read_on_buttons_too() -> void:
	for palette: Dictionary in [Tokens.LIGHT, Tokens.DARK]:
		for bg: String in ["bg", "surface", "surface_alt"]:
			for role: String in ["danger", "warn"]:
				var c: float = Tokens.contrast(palette[role], palette[bg])
				assert_gte(c, 4.5, "%s text on %s: %.2f" % [role, bg, c])
			for role: String in ["success", "gold", "primary"]:
				var c2: float = Tokens.contrast(palette[role], palette[bg])
				assert_gte(c2, 3.0, "%s shape on %s: %.2f" % [role, bg, c2])


func test_light_palette_contrast() -> void:
	_check(Tokens.LIGHT, "light")


func test_dark_palette_contrast() -> void:
	_check(Tokens.DARK, "dark")


func test_palettes_share_roles() -> void:
	assert_eq(Tokens.LIGHT.keys().size(), Tokens.DARK.keys().size())
	for k: Variant in Tokens.LIGHT:
		assert_true(Tokens.DARK.has(k), str(k))


func test_theme_setting_resolves() -> void:
	assert_true(Tokens.resolve_dark(0, true))
	assert_false(Tokens.resolve_dark(0, false))
	assert_false(Tokens.resolve_dark(1, true))
	assert_true(Tokens.resolve_dark(2, false))


func test_text_scale_grows_fonts() -> void:
	var base: int = Tokens.font("body")
	Tokens.text_scale = Tokens.TEXT_SCALES[2]
	assert_gt(Tokens.font("body"), base)


func test_reduce_motion_fades_and_never_speeds_up() -> void:
	var base: float = Tokens.dur("base")
	assert_eq(Tokens.fade("base"), base)
	Tokens.reduce_motion = true
	assert_eq(Tokens.dur("base"), base, "movement is skipped, not made faster")
	assert_eq(Tokens.fade("slow"), Tokens.FADE)


func test_touch_target_is_48dp() -> void:
	assert_eq(Tokens.TARGET, int(48 * Tokens.PX_PER_DP))
