class_name Graphics
extends RefCounted
## Graphics setting: Auto, High, Balanced, Saver or Simple board, and what each level turns on.

enum Level { HIGH, BALANCED, SAVER, SIMPLE }

## Values of the saved "graphics" setting, in the order Settings shows them.
const AUTO: int = 0
const SET_HIGH: int = 1
const SET_BALANCED: int = 2
const SET_SAVER: int = 3
const SET_SIMPLE: int = 4

## Compatibility renderer note: Viewport.scaling_3d_scale is honoured by the SubViewport in 4.6.3
## (bilinear), so render scale is set there rather than by shrinking the viewport.
## particles scales every burst, hop is the height of the crate's throw, squash scales every stretch and
## bounce, stop turns on the short freeze of a big merge.
const PARAMS: Array[Dictionary] = [
	{"shadows": true, "msaa": Viewport.MSAA_2X, "scale": 1.0, "particles": 1.0, "idle": true, "fill": true, "hop": 1.0, "squash": 1.0, "stop": true},
	{"shadows": false, "msaa": Viewport.MSAA_2X, "scale": 0.85, "particles": 0.5, "idle": true, "fill": true, "hop": 0.8, "squash": 0.7, "stop": false},
	{"shadows": false, "msaa": Viewport.MSAA_DISABLED, "scale": 0.7, "particles": 0.25, "idle": false, "fill": false, "hop": 0.0, "squash": 0.0, "stop": false},
	{"shadows": false, "msaa": Viewport.MSAA_DISABLED, "scale": 1.0, "particles": 0.7, "idle": true, "fill": false, "hop": 0.6, "squash": 0.6, "stop": false},
]
## Below this share of particles only merges and serves throw any.
const DUST_FROM: float = 0.4


## The level to draw, from the setting and the level Auto settled on.
static func level_for(setting: int, auto_level: int) -> int:
	match setting:
		SET_HIGH:
			return Level.HIGH
		SET_BALANCED:
			return Level.BALANCED
		SET_SAVER:
			return Level.SAVER
		SET_SIMPLE:
			return Level.SIMPLE
	return clampi(auto_level, Level.HIGH, Level.SAVER)


static func params(level: int) -> Dictionary:
	return PARAMS[clampi(level, 0, PARAMS.size() - 1)]


static func is_3d(level: int) -> bool:
	return level != Level.SIMPLE


## Reads the saved setting.
static func current() -> int:
	return level_for(int(Save.get_value("graphics", AUTO)), int(Save.get_value("auto_level", Level.HIGH)))
