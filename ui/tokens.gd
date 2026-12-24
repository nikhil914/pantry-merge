class_name Tokens
extends RefCounted
## Design tokens: colour roles for light and dark, sizes in canvas px (3 px per dp), type scale and motion.

const PX_PER_DP: float = 3.0
const TARGET: int = 144
const SPACE: Array[int] = [12, 24, 36, 48, 72]
const RADIUS_CHIP: int = 24
const RADIUS_CARD: int = 48
const RADIUS_SHEET: int = 72
const TEXT_SCALES: Array[float] = [1.0, 1.15, 1.3]
## Sizes in sp, drawn at 3 px per sp.
const TYPE: Dictionary = {
	"display": 34,
	"title": 22,
	"body": 16,
	"label": 14,
	"caption": 12,
}
## Seconds.
const MOTION: Dictionary = {
	"fast": 0.12,
	"base": 0.22,
	"slow": 0.4,
}
## Seconds of the plain fade that stands in for movement with reduce motion on.
const FADE: float = 0.12
const INK: Color = Color("#3b2a1e")

const LIGHT: Dictionary = {
	"bg": Color("#fbf3e6"),
	"surface": Color("#fffaf2"),
	"surface_alt": Color("#f1e2cb"),
	"board": Color("#c99a66"),
	"cell": Color("#f6e7cf"),
	"cell_alt": Color("#eed9ba"),
	"outline": Color("#d6bb98"),
	"ink": Color("#3b2a1e"),
	"muted": Color("#6c5646"),
	"primary": Color("#b95a14"),
	"on_primary": Color("#ffffff"),
	"success": Color("#2f7d3e"),
	"on_success": Color("#ffffff"),
	"warn": Color("#8a5a08"),
	"danger": Color("#b5352d"),
	"gold": Color("#a8760a"),
	"scrim": Color(0.12, 0.08, 0.05, 0.55),
}
const DARK: Dictionary = {
	"bg": Color("#1e1814"),
	"surface": Color("#2b231d"),
	"surface_alt": Color("#3a2f27"),
	"board": Color("#5a4030"),
	"cell": Color("#7a6250"),
	"cell_alt": Color("#6e5747"),
	"outline": Color("#57473b"),
	"ink": Color("#f6ece1"),
	"muted": Color("#c6b3a2"),
	"primary": Color("#f0904a"),
	"on_primary": Color("#241710"),
	"success": Color("#6cc77c"),
	"on_success": Color("#10240f"),
	"warn": Color("#f0b550"),
	"danger": Color("#f07468"),
	"gold": Color("#f2c14e"),
	"scrim": Color(0.0, 0.0, 0.0, 0.62),
}

static var dark: bool = false
static var text_scale: float = 1.0
static var reduce_motion: bool = false


static func col(role: String) -> Color:
	var pal: Dictionary = DARK if dark else LIGHT
	return pal.get(role, Color.MAGENTA)


## Font size in canvas px for a type role, with the text size setting applied.
static func font(role: String) -> int:
	return int(round(float(TYPE.get(role, 16)) * PX_PER_DP * text_scale))


static func space(step: int) -> int:
	return SPACE[clampi(step, 0, SPACE.size() - 1)]


## Seconds for a motion role. Movement is skipped with reduce motion on, never sped up, so the length
## stays the same; what replaces it is a fade, see fade().
static func dur(role: String) -> float:
	return float(MOTION.get(role, 0.22))


## Seconds for a change of opacity: the role's own length, or the short plain fade of reduce motion.
static func fade(role: String) -> float:
	return FADE if reduce_motion else dur(role)


## Theme setting: 0 system, 1 light, 2 dark.
static func resolve_dark(setting: int, system_dark: bool) -> bool:
	match setting:
		1:
			return false
		2:
			return true
	return system_dark


static func luminance(c: Color) -> float:
	var ch: Array[float] = [c.r, c.g, c.b]
	var lin: Array[float] = []
	for v: float in ch:
		lin.append(v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4))
	return 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]


static func contrast(a: Color, b: Color) -> float:
	var la: float = luminance(a)
	var lb: float = luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
