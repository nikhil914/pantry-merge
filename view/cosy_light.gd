class_name CosyLight
extends RefCounted
## The kitchen light of the 3D board and the home scene: a morning sun by day, a warm lamp with a
## cool slate fill in the dark theme. A flat pale surface comes out at about its own colour, so the
## looks and the foods keep the colours they were given.

## A light with shadows is drawn in its own pass by the Compatibility renderer and added after the
## colours were encoded for the screen, where the same energy looks far brighter.
const SHADOW_ENERGY: float = 0.13
const KEY_FROM: Vector3 = Vector3(-4.5, 8.0, 5.5)
const FILL_FROM: Vector3 = Vector3(6.0, 3.0, 4.0)
const DAY: Dictionary = {
	"key": Color("#fff4e3"), "key_energy": 0.7, "fill": Color("#ffe3cf"), "fill_energy": 0.2,
	"ambient": Color("#fff8f0"), "ambient_energy": 0.45,
}
const NIGHT: Dictionary = {
	"key": Color("#ffdfba"), "key_energy": 0.8, "fill": Color("#9fb4dd"), "fill_energy": 0.26,
	"ambient": Color("#e0dcec"), "ambient_energy": 0.42,
}


static func rig(dark: bool) -> Dictionary:
	return NIGHT if dark else DAY


## Adds the key and, when asked for, the fill to world. Without the fill, the ambient light makes up for it.
static func add_lights(world: Node3D, dark: bool, shadows: bool, with_fill: bool) -> DirectionalLight3D:
	var r: Dictionary = rig(dark)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	world.add_child(key)
	key.look_at_from_position(KEY_FROM, Vector3.ZERO, Vector3.UP)
	key.light_color = r["key"]
	key.light_energy = float(r["key_energy"]) * (SHADOW_ENERGY if shadows else 1.0)
	key.shadow_enabled = shadows
	if with_fill:
		var fill: DirectionalLight3D = DirectionalLight3D.new()
		world.add_child(fill)
		fill.look_at_from_position(FILL_FROM, Vector3.ZERO, Vector3.UP)
		fill.light_color = r["fill"]
		fill.light_energy = float(r["fill_energy"])
		fill.light_specular = 0.0
	return key


static func set_ambient(env: Environment, dark: bool, with_fill: bool) -> void:
	var r: Dictionary = rig(dark)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = r["ambient"]
	env.ambient_light_energy = float(r["ambient_energy"]) + (0.0 if with_fill else float(r["fill_energy"]) * 0.4)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
