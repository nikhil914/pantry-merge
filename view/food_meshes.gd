class_name FoodMeshes
extends RefCounted
## Chunky clay foods for the 3D shelf, one mesh per family step, built from MeshKit shapes and cached.
## Each keeps the look of its 1.1.0 drawing: the sheaf, the sack, the jar, the cup. Origin is the
## middle of the cubby floor; every food fits a 0.8 wide footprint and stays under MAX_HEIGHT.

const MAX_HEIGHT: float = 0.5
const PLATE: Color = Color("#fbf6ee", 0.5)
const CRUST: Color = Color("#e6b878")
const JAM: Color = Color("#cc4568", 0.38)
const GREEN: Color = Color("#62b15b")
const DARK_GREEN: Color = Color("#45924c")
const COFFEE: Color = Color("#5b3a22", 0.5)
const WOOD: Color = Color("#cfa774")
const CREAM: Color = Color("#fff5e2")
const RED: Color = Color("#d8404f", 0.4)
const INK: Color = Color("#3b2a1e")
const BADGE: Color = Color("#fffaf2")

const DISH: Color = Color("#8fb8d6", 0.48)
const TERRACOTTA: Color = Color("#d98458", 0.5)
const SPONGE: Color = Color("#f3c877")
## Curve detail per graphics level.
const DETAIL: Array[float] = [1.0, 0.8, 0.6]
## Slices missing from the cakes and the cheese open toward the front left, away from the family tag.
const CUT_FROM: float = 2.75
const CUT_SPAN: float = 5.05

## Where the lid hinges on the body.
const LID_AT: Vector3 = Vector3(0, 0.285, -0.25)

static var _cache: Dictionary = {}


## lod is a graphics level: the same shape with fewer steps round its curves on the lighter ones.
static func mesh(chain: MergeChain, tier: int, lod: int = 0) -> ArrayMesh:
	var step: int = clampi(lod, 0, DETAIL.size() - 1)
	var key: String = "%s:%d:%d" % [chain.title, tier, step]
	if _cache.has(key):
		return _cache[key]
	var b: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.detail = DETAIL[step]
	build(b, ItemArt.art_id(chain.title, tier), MeshKit.lift(chain.colour, 0.08))
	MeshKit.detail = 1.0
	b.ambient_occlusion()
	b.drop_undersides()
	var m: ArrayMesh = b.commit()
	_cache[key] = m
	return m


## Family badge: an ink rim and a light face in the family's shape, lying flat. The stage turns it
## toward the camera and the overlay writes the step number on it.
static func badge(shape: int) -> ArrayMesh:
	var key: String = "badge:%d" % shape
	if _cache.has(key):
		return _cache[key]
	var b: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.prism(b, Transform3D.IDENTITY, badge_outline(shape, 1.18), 0.2, INK)
	MeshKit.prism(b, Transform3D.IDENTITY, badge_outline(shape, 1.0), 0.32, BADGE)
	b.drop_undersides()
	var m: ArrayMesh = b.commit()
	_cache[key] = m
	return m


## Outline of a family shape in a unit circle, x right and y toward the viewer.
static func badge_outline(shape: int, r: float) -> PackedVector2Array:
	if shape == 0:
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in 18:
			var a: float = TAU * float(i) / 18.0
			pts.append(Vector2(cos(a), sin(a)) * r)
		return pts
	return ItemArt.shape_points(shape, Vector2.ZERO, r)


static func clear_cache() -> void:
	_cache.clear()


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


static func _turn(euler: Vector3, x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.from_euler(euler), Vector3(x, y, z))


static func _plate(b: MeshKit.Builder, r: float = 0.4, col: Color = PLATE) -> void:
	MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
		Vector2(r * 0.68, 0), Vector2(r, 0.035), Vector2(r * 0.97, 0.052), Vector2(r * 0.72, 0.03), Vector2(0, 0.03)]), col, 18)


## Cake stand: a foot, a stem and a plate at height y.
static func _stand(b: MeshKit.Builder, y: float, r: float, col: Color) -> void:
	MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
		Vector2(0.2, 0), Vector2(0.2, 0.02), Vector2(0.07, 0.045), Vector2(0.07, y - 0.02), Vector2(r, y - 0.012), Vector2(r, y + 0.016), Vector2(0, y)]), col, 18)


static func _bowl(b: MeshKit.Builder, col: Color, r: float = 0.38, h: float = 0.2) -> void:
	MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
		Vector2(r * 0.5, 0), Vector2(r * 0.5, 0.025), Vector2(r * 0.88, h * 0.55), Vector2(r, h), Vector2(r * 0.96, h + 0.018),
		Vector2(r * 0.9, h), Vector2(r * 0.7, h * 0.6), Vector2(0, h * 0.55)]), col, 18)


static func _layer(b: MeshKit.Builder, y: float, r: float, h: float, col: Color, sides: int = 16) -> void:
	MeshKit.chamfer_cylinder(b, _at(0, y, 0), r, h, minf(0.03, h * 0.4), col, sides)


## Cake layer with a slice cut out.
static func _cut_layer(b: MeshKit.Builder, y: float, r: float, h: float, col: Color, inside: Color) -> void:
	MeshKit.sliced_cylinder(b, _at(0, y, 0), r, h, minf(0.03, h * 0.4), col, inside, 18, CUT_FROM, CUT_SPAN)


static func _leaf(b: MeshKit.Builder, at: Vector3, yaw: float, tilt: float, size: float, col: Color) -> void:
	MeshKit.ball(b, Transform3D(Basis.from_euler(Vector3(0, yaw, tilt)), at), size, col, Vector3(1.45, 0.34, 0.8), 4, 8)


## A strawberry lying on its side, tip toward the viewer, so it never reads as a tomato.
static func _strawberry(b: MeshKit.Builder, at: Vector3, k: float, col: Color, seeds: int) -> void:
	var xf: Transform3D = Transform3D(Basis.from_euler(Vector3(-0.95, 0, 0)) * Basis.from_scale(Vector3.ONE * k), at)
	MeshKit.lathe(b, xf, PackedVector2Array([
		Vector2(0, 0), Vector2(0.06, 0.025), Vector2(0.135, 0.11), Vector2(0.2, 0.22), Vector2(0.215, 0.29),
		Vector2(0.17, 0.355), Vector2(0.07, 0.38), Vector2(0, 0.38)]), col, 14)
	for i: int in 5:
		var a: float = TAU * float(i) / 5.0 + 0.3
		var leaf: Transform3D = xf * Transform3D(Basis.from_euler(Vector3(0, -a, -0.35)), Vector3(cos(a) * 0.12, 0.372, sin(a) * 0.12))
		MeshKit.ball(b, leaf, 0.075, GREEN, Vector3(1.5, 0.35, 0.75), 3, 6)
	for i: int in seeds:
		var row: int = i % 3
		var a2: float = PI * 0.5 + (float(i / 3) - float(seeds / 3 - 1) * 0.5) * 0.72 + (0.36 if row == 1 else 0.0)
		var r: float = [0.125, 0.185, 0.215][row]
		var y: float = [0.1, 0.19, 0.28][row]
		MeshKit.ball(b, xf * _at(cos(a2) * r, y, sin(a2) * r), 0.018, Color("#ffe39a"), Vector3(1, 1.6, 1), 2, 5)


static func build(b: MeshKit.Builder, id: String, base: Color) -> void:
	match id:
		"wheat":
			# Leans back so the ears face the camera instead of pointing at it.
			for i: int in 5:
				var tilt: float = (float(i) - 2.0) * 0.3
				var xf: Transform3D = _turn(Vector3(-0.62, 0, 0), 0, 0.06, 0.24) * _turn(Vector3(0, 0, -tilt), 0, 0, -0.02 * absf(float(i) - 2.0))
				MeshKit.chamfer_cylinder(b, xf, 0.024, 0.3, 0.008, base.darkened(0.3), 5)
				MeshKit.ball(b, xf * _at(0, 0.38, 0), 0.085, base if i % 2 == 0 else base.darkened(0.12), Vector3(0.8, 1.7, 0.8), 5, 8)
				for side: float in [-1.0, 1.0]:
					MeshKit.ball(b, xf * _turn(Vector3(0, 0, -0.5 * side), 0.05 * side, 0.31, 0.02), 0.05, base.lightened(0.12), Vector3(0.7, 1.4, 0.7), 3, 6)
			MeshKit.ring(b, _turn(Vector3(-0.62, 0, 0), 0, 0.15, 0.17), 0.08, 0.036, Color("#b95a14"), 12, 5)
		"flour":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0.25, 0), Vector2(0.32, 0.05), Vector2(0.33, 0.16), Vector2(0.27, 0.28),
				Vector2(0.12, 0.35), Vector2(0.1, 0.37), Vector2(0.19, 0.45), Vector2(0.15, 0.455), Vector2(0, 0.4)]), Color("#dfc49a"), 14)
			MeshKit.ball(b, _at(0, 0.41, 0), 0.13, Color("#fffaf0"), Vector3(1, 0.5, 1), 4, 10)
			MeshKit.ring(b, _at(0, 0.355, 0), 0.115, 0.028, Color("#a5512a"), 12, 5)
			MeshKit.chamfer_cylinder(b, _turn(Vector3(1.25, 0, 0), 0, 0.17, 0.27), 0.13, 0.05, 0.015, Color("#fff5e2"), 14)
			MeshKit.ball(b, _turn(Vector3(1.25, 0, 0), 0, 0.185, 0.32), 0.05, base.darkened(0.12), Vector3(0.7, 0.4, 1.4), 3, 7)
		"dough":
			MeshKit.rounded_box(b, _at(0, 0.03, 0), Vector3(0.78, 0.06, 0.6), 0.03, Color("#b9824f"), 1)
			MeshKit.ball(b, _at(-0.04, 0.15, -0.06), 0.25, Color("#f7e6c6"), Vector3(1.1, 0.62, 0.86), 6, 14)
			MeshKit.ball(b, _at(0.03, 0.275, -0.07), 0.1, Color("#fff3dc"), Vector3(1.4, 0.4, 1.0), 4, 9)
			MeshKit.pill(b, _turn(Vector3(0, 0.12, 0), 0, 0.12, 0.21), 0.06, 0.5, Color("#d9a25f"), 9)
			MeshKit.pill(b, _turn(Vector3(0, 0.12, 0), 0, 0.12, 0.21), 0.03, 0.74, Color("#8f5a30"), 7)
		"bun":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0.32, 0), Vector2(0.355, 0.05), Vector2(0.33, 0.15), Vector2(0.25, 0.245),
				Vector2(0.12, 0.3), Vector2(0, 0.31)]), Color("#d98f3f", 0.45), 18)
			for i: int in 9:
				var a: float = TAU * float(i) / 9.0 + 0.3
				var rr: float = [0.08, 0.17, 0.24][i % 3]
				var top: float = [0.305, 0.275, 0.25][i % 3]
				MeshKit.ball(b, Transform3D(Basis.from_euler(Vector3(0, a, 0)), Vector3(cos(a) * rr, top, sin(a) * rr)), 0.027, Color("#fff3d2"), Vector3(1.7, 0.7, 0.9), 3, 6)
		"loaf":
			MeshKit.rounded_box(b, _at(0, 0.175, 0), Vector3(0.8, 0.35, 0.46), 0.14, Color("#cf8a41"), 2)
			for i: int in 4:
				var x: float = (float(i) - 1.5) * 0.17
				MeshKit.rounded_box(b, _turn(Vector3(0, 0.45, 0), x, 0.345, 0), Vector3(0.06, 0.03, 0.32), 0.014, Color("#f8dda4"), 1)
		"layer_cake":
			_stand(b, 0.09, 0.4, PLATE)
			_cut_layer(b, 0.09, 0.32, 0.1, SPONGE, Color("#ffdf9b"))
			_cut_layer(b, 0.19, 0.325, 0.035, CREAM, CREAM)
			_cut_layer(b, 0.225, 0.32, 0.1, SPONGE, Color("#ffdf9b"))
			_cut_layer(b, 0.325, 0.335, 0.06, Color("#fffaf2", 0.45), Color("#fffaf2", 0.45))
			for i: int in 5:
				var a: float = CUT_FROM + CUT_SPAN * (float(i) + 0.5) / 5.0
				MeshKit.ball(b, _at(cos(a) * 0.23, 0.405, sin(a) * 0.23), 0.05, RED, Vector3.ONE, 4, 8)
		"berry":
			_strawberry(b, Vector3(0, 0.07, 0.21), 0.98, MeshKit.satin(base.darkened(0.06)), 12)
		"berry_bowl":
			_bowl(b, DISH)
			for i: int in 6:
				var a: float = TAU * float(i) / 6.0
				MeshKit.ball(b, _at(cos(a) * 0.21, 0.2, sin(a) * 0.21), 0.105, MeshKit.satin(base) if i % 2 == 0 else MeshKit.satin(base.darkened(0.14)), Vector3.ONE, 4, 8)
			for i: int in 3:
				var a2: float = TAU * float(i) / 3.0 + 0.5
				MeshKit.ball(b, _at(cos(a2) * 0.09, 0.3, sin(a2) * 0.09), 0.1, MeshKit.satin(base.lightened(0.08)), Vector3.ONE, 4, 8)
			_leaf(b, Vector3(0.05, 0.4, 0), 0.5, 0.2, 0.07, GREEN)
		"jam_jar":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0.25, 0), Vector2(0.29, 0.03), Vector2(0.295, 0.23), Vector2(0.25, 0.3), Vector2(0.17, 0.315), Vector2(0.17, 0.34)]), JAM, 16)
			MeshKit.lathe(b, _at(0, 0.33, 0), PackedVector2Array([
				Vector2(0.225, -0.03), Vector2(0.18, 0.015), Vector2(0.175, 0.08), Vector2(0.14, 0.1), Vector2(0, 0.105)]), Color("#fff1d8"), 16)
			MeshKit.ring(b, _at(0, 0.35, 0), 0.18, 0.022, Color("#3f8a46"), 16, 5)
			MeshKit.rounded_box(b, _turn(Vector3(-0.1, 0, 0), -0.03, 0.15, 0.28), Vector3(0.3, 0.17, 0.05), 0.02, CREAM, 1)
			MeshKit.ball(b, _at(-0.04, 0.155, 0.315), 0.055, RED, Vector3(1, 1, 0.4), 4, 8)
		"berry_tart":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0.3, 0), Vector2(0.39, 0.13), Vector2(0.35, 0.15), Vector2(0.33, 0.12), Vector2(0, 0.12)]), JAM.darkened(0.12), 18)
			for i: int in 14:
				var a: float = TAU * float(i) / 14.0
				MeshKit.ball(b, _at(cos(a) * 0.365, 0.1, sin(a) * 0.365), 0.068, CRUST, Vector3(1.0, 1.35, 1.0), 3, 6)
			for i: int in 6:
				var a2: float = TAU * float(i) / 6.0
				MeshKit.ball(b, _at(cos(a2) * 0.2, 0.17, sin(a2) * 0.2), 0.085, MeshKit.satin(base), Vector3.ONE, 4, 8)
			MeshKit.lathe(b, _at(0, 0.12, 0), PackedVector2Array([
				Vector2(0.12, 0), Vector2(0.12, 0.05), Vector2(0.07, 0.08), Vector2(0.07, 0.11), Vector2(0, 0.17)]), Color("#fffaf0"), 10)
		"berry_pie":
			_plate(b, 0.43, DISH)
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0.33, 0.03), Vector2(0.375, 0.1), Vector2(0.3, 0.19), Vector2(0.17, 0.255), Vector2(0, 0.275)]), JAM, 18)
			MeshKit.ring(b, _at(0, 0.12, 0), 0.355, 0.05, CRUST, 18, 6)
			for i: int in 4:
				var o: float = (float(i) - 1.5) * 0.155
				var y: float = 0.255 - o * o * 0.75
				MeshKit.rounded_box(b, _at(o, y, 0), Vector3(0.075, 0.04, 0.64 - absf(o) * 0.75), 0.018, Color("#f0c17c"), 1)
				MeshKit.rounded_box(b, _at(0, y + 0.012, o), Vector3(0.64 - absf(o) * 0.75, 0.04, 0.075), 0.018, Color("#f8d499"), 1)
		"berry_gateau":
			_stand(b, 0.07, 0.42, Color("#f3cf72"))
			_layer(b, 0.07, 0.35, 0.16, Color("#f08ba3", 0.45), 20)
			for i: int in 10:
				var a: float = TAU * float(i) / 10.0
				MeshKit.ball(b, _at(cos(a) * 0.33, 0.23, sin(a) * 0.33), 0.055, CREAM, Vector3(1, 0.8, 1), 3, 7)
			_layer(b, 0.23, 0.23, 0.13, Color("#fff1f2"), 16)
			for i: int in 5:
				var a2: float = TAU * float(i) / 5.0 + 0.3
				MeshKit.ball(b, _at(cos(a2) * 0.14, 0.39, sin(a2) * 0.14), 0.068, MeshKit.satin(base.darkened(0.08)), Vector3.ONE, 4, 8)
			MeshKit.ball(b, _at(0, 0.42, 0), 0.075, RED, Vector3.ONE, 5, 9)
		"milk_drop":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0.33, 0), Vector2(0.33, 0.02), Vector2(0.28, 0.035), Vector2(0, 0.03)]), Color("#f4faff"), 16)
			MeshKit.lathe(b, _at(0, 0.01, 0), PackedVector2Array([
				Vector2(0.11, 0), Vector2(0.19, 0.06), Vector2(0.22, 0.15), Vector2(0.18, 0.25),
				Vector2(0.09, 0.35), Vector2(0.03, 0.43), Vector2(0, 0.45)]), Color("#a9d2f2", 0.45), 14)
			MeshKit.ball(b, _at(-0.1, 0.2, 0.15), 0.05, Color.WHITE, Vector3(0.8, 1.3, 0.6), 4, 7)
		"milk_bottle":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0.18, 0), Vector2(0.21, 0.03), Vector2(0.21, 0.22), Vector2(0.12, 0.33), Vector2(0.105, 0.42)]), Color("#fbfdff", 0.45), 14)
			MeshKit.chamfer_cylinder(b, _at(0, 0.41, 0), 0.13, 0.07, 0.02, Color("#3f7fc4"), 12)
			_layer(b, 0.07, 0.216, 0.12, Color("#7fb4e2"), 14)
		"cream":
			_bowl(b, Color("#5f97c8", 0.45))
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0.33, 0.15), Vector2(0.32, 0.21), Vector2(0.24, 0.25), Vector2(0.25, 0.29),
				Vector2(0.16, 0.335), Vector2(0.17, 0.365), Vector2(0.08, 0.41), Vector2(0, 0.485)]), Color("#fffaf0"), 14)
		"butter":
			_plate(b, 0.43, DISH)
			MeshKit.rounded_box(b, _at(-0.03, 0.14, -0.03), Vector3(0.5, 0.22, 0.32), 0.04, Color("#fbd84f"), 2)
			MeshKit.rounded_box(b, _turn(Vector3(0.0, 0.25, 0), 0.05, 0.065, 0.22), Vector3(0.3, 0.07, 0.09), 0.025, Color("#ffe67d"), 1)
		"cheese_wheel":
			MeshKit.sliced_cylinder(b, Transform3D.IDENTITY, 0.4, 0.27, 0.05, Color("#f0ae2c"), Color("#ffe48c"), 20, CUT_FROM, CUT_SPAN)
			for p: Vector2 in [Vector2(0.18, 0.1), Vector2(0.02, -0.22), Vector2(-0.24, -0.12), Vector2(0.24, -0.12), Vector2(0.1, 0.27)]:
				MeshKit.ball(b, _at(p.x, 0.27, p.y), 0.05, Color("#c98416"), Vector3(1, 0.2, 1), 3, 8)
			MeshKit.sliced_cylinder(b, _at(-0.03, 0.0, 0.05), 0.3, 0.2, 0.03, Color("#f0ae2c"), Color("#ffe48c"), 20, 1.72, 0.68)
		"sprout":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0.3, 0), Vector2(0.24, 0.07), Vector2(0.13, 0.12), Vector2(0, 0.13)]), Color("#8a5a3a"), 12)
			MeshKit.chamfer_cylinder(b, _at(0, 0.1, 0), 0.026, 0.22, 0.006, DARK_GREEN, 6)
			_leaf(b, Vector3(0.14, 0.35, 0), 0.0, 0.5, 0.13, base)
			_leaf(b, Vector3(-0.14, 0.35, 0), 0.0, -0.5, 0.13, base.darkened(0.08))
		"herb":
			for i: int in 5:
				var tilt: float = (float(i) - 2.0) * 0.36
				var xf: Transform3D = _turn(Vector3(-0.62, 0, 0), 0, 0.06, 0.24) * _turn(Vector3(0, 0, -tilt), 0, 0, 0)
				MeshKit.chamfer_cylinder(b, xf, 0.018, 0.34, 0.006, DARK_GREEN, 5)
				for k: int in 3:
					var out: float = [-1.0, 1.0, 0.0][k]
					MeshKit.ball(b, xf * _turn(Vector3(0, 0, -0.7 * out), 0.07 * out, [0.24, 0.3, 0.4][k], 0.02), 0.068, base if (k + i) % 2 == 0 else DARK_GREEN, Vector3(0.75, 1.35, 0.4), 4, 7)
			MeshKit.ring(b, _turn(Vector3(-0.62, 0, 0), 0, 0.15, 0.17), 0.07, 0.034, Color("#e0b26c"), 12, 5)
		"salad":
			_bowl(b, WOOD.darkened(0.12), 0.4, 0.21)
			for i: int in 7:
				var a: float = TAU * float(i) / 7.0
				MeshKit.ball(b, Transform3D(Basis.from_euler(Vector3(0.4 * sin(a), 0, -0.4 * cos(a))), Vector3(cos(a) * 0.24, 0.24, sin(a) * 0.24)), 0.13, base if i % 2 == 0 else DARK_GREEN, Vector3(1.0, 0.5, 1.0), 4, 8)
			MeshKit.ball(b, _at(0, 0.27, 0), 0.15, base.lightened(0.15), Vector3(1, 0.6, 1), 4, 9)
			for p: Vector2 in [Vector2(0.1, 0.09), Vector2(-0.12, 0.05), Vector2(0.02, -0.13)]:
				MeshKit.ball(b, _at(p.x, 0.34, p.y), 0.068, RED, Vector3.ONE, 4, 8)
		"herb_soup":
			_bowl(b, TERRACOTTA, 0.4, 0.24)
			for side: float in [-1.0, 1.0]:
				MeshKit.rounded_box(b, _at(0.4 * side, 0.2, 0), Vector3(0.09, 0.05, 0.18), 0.02, TERRACOTTA.darkened(0.1), 1)
			_layer(b, 0.17, 0.355, 0.05, Color("#86bf4e", 0.45), 18)
			MeshKit.ring(b, _at(-0.03, 0.218, 0.02), 0.17, 0.02, CREAM, 14, 4)
			_leaf(b, Vector3(0.07, 0.245, 0.0), 0.6, 0.1, 0.09, DARK_GREEN)
			_leaf(b, Vector3(-0.07, 0.245, -0.04), -0.7, 0.1, 0.08, DARK_GREEN)
		"garden_platter":
			MeshKit.rounded_box(b, _at(0, 0.03, 0), Vector3(0.88, 0.06, 0.76), 0.03, Color("#a8713f"), 1)
			for i: int in 5:
				var a: float = TAU * float(i) / 5.0 + 0.4
				MeshKit.ball(b, _at(-0.19 + cos(a) * 0.09, 0.2, -0.13 + sin(a) * 0.08), 0.1, GREEN if i % 2 == 0 else base, Vector3(1, 0.95, 1), 4, 8)
			MeshKit.chamfer_cylinder(b, _at(-0.19, 0.05, -0.13), 0.06, 0.12, 0.01, Color("#b9dc8f"), 8)
			for i: int in 3:
				MeshKit.lathe(b, _turn(Vector3(1.35, 0.35 - 0.12 * float(i), 0), 0.08 + 0.12 * float(i), 0.12, -0.26), PackedVector2Array([
					Vector2(0, 0), Vector2(0.055, 0.01), Vector2(0.05, 0.18), Vector2(0, 0.33)]), Color("#f08a2c"), 8)
				MeshKit.ball(b, _at(0.05 + 0.12 * float(i), 0.15, -0.29), 0.05, GREEN, Vector3(0.8, 1.2, 0.8), 3, 6)
			for p: Vector2 in [Vector2(-0.3, 0.17), Vector2(-0.14, 0.23), Vector2(0.02, 0.18)]:
				MeshKit.ball(b, _at(p.x, 0.14, p.y), 0.09, RED, Vector3(1, 0.92, 1), 4, 9)
		"bean":
			MeshKit.ball(b, _at(0, 0.15, 0), 0.22, base.lightened(0.08), Vector3(1.35, 0.68, 1.0), 6, 12)
			MeshKit.pill(b, _at(0, 0.29, 0.015), 0.022, 0.38, base.darkened(0.45), 6)
		"roasted_bean":
			for i: int in 3:
				var xf: Transform3D = _turn(Vector3(0, [0.6, -0.5, 0.1][i], 0), [-0.2, 0.2, 0.0][i], [0.1, 0.1, 0.24][i], [0.09, 0.1, -0.08][i])
				MeshKit.ball(b, xf, 0.15, Color("#6b4022", 0.45) if i < 2 else Color("#7d4d2b", 0.45), Vector3(1.35, 0.66, 1.0), 5, 11)
				MeshKit.pill(b, xf * _at(0, 0.093, 0.01), 0.018, 0.27, Color("#2f1a0e"), 6)
		"ground_coffee":
			MeshKit.rounded_box(b, _at(0, 0.18, -0.02), Vector3(0.48, 0.36, 0.32), 0.05, Color("#c08d52"), 2)
			MeshKit.rounded_box(b, _at(0, 0.38, -0.02), Vector3(0.5, 0.1, 0.18), 0.03, Color("#8f5f34"), 1)
			MeshKit.rounded_box(b, _at(0, 0.18, 0.145), Vector3(0.32, 0.22, 0.03), 0.012, CREAM, 1)
			MeshKit.ball(b, _turn(Vector3(0, 0, 0.6), 0, 0.18, 0.165), 0.07, COFFEE, Vector3(1.3, 0.9, 0.35), 4, 9)
			MeshKit.ball(b, _at(0.27, 0.03, 0.2), 0.11, COFFEE, Vector3(1.1, 0.5, 0.9), 4, 9)
		"coffee_cup":
			_plate(b, 0.42, DISH)
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0.15, 0.03), Vector2(0.17, 0.06), Vector2(0.255, 0.26), Vector2(0.27, 0.33),
				Vector2(0.245, 0.34), Vector2(0.23, 0.3)]), Color("#fffaf2", 0.45), 18)
			_layer(b, 0.27, 0.24, 0.035, COFFEE, 16)
			MeshKit.ball(b, _at(0, 0.305, 0.01), 0.1, Color("#e8c79a"), Vector3(1.2, 0.12, 0.9), 3, 9)
			MeshKit.ring(b, _turn(Vector3(PI * 0.5, 0, 0), 0.3, 0.2, 0), 0.085, 0.032, Color("#fffaf2", 0.45), 12, 5)
		"coffee_pot":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0.24, 0), Vector2(0.29, 0.04), Vector2(0.28, 0.16), Vector2(0.19, 0.31),
				Vector2(0.17, 0.36), Vector2(0.21, 0.375), Vector2(0.19, 0.41), Vector2(0, 0.44)]), Color("#d2603a", 0.45), 16)
			MeshKit.ring(b, _at(0, 0.13, 0), 0.284, 0.022, Color("#ffd98a"), 18, 5)
			MeshKit.ball(b, _at(0, 0.455, 0), 0.042, COFFEE, Vector3.ONE, 4, 8)
			MeshKit.lathe(b, _turn(Vector3(0, 0, -0.75), 0.21, 0.16, 0), PackedVector2Array([
				Vector2(0.075, 0), Vector2(0.05, 0.12), Vector2(0.045, 0.25), Vector2(0.0, 0.24)]), Color("#d2603a", 0.45), 9)
			MeshKit.ring(b, _turn(Vector3(PI * 0.5, 0, 0), -0.29, 0.22, 0), 0.105, 0.035, COFFEE, 12, 5)
		_:
			MeshKit.ball(b, _at(0, 0.18, 0), 0.2, base, Vector3.ONE, 6, 12)


## The crate in one of its looks, as the body and the lid. The lid's origin is its back hinge.
static func crate(style: Dictionary) -> Array[ArrayMesh]:
	var key: String = "crate:%s" % str(style.get("look_crate", "pine"))
	if _cache.has(key):
		return _cache[key]
	var wood: Color = style.get("crate", Color("#b07a4a"))
	var dark: Color = style.get("crate_dark", Color("#7a4f2c"))
	var b: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.rounded_box(b, _at(0, 0.14, 0.03), Vector3(0.7, 0.28, 0.48), 0.02, dark.darkened(0.35), 1)
	for y: float in [0.055, 0.15, 0.245]:
		MeshKit.rounded_box(b, _at(0, y, 0.03), Vector3(0.76, 0.076, 0.54), 0.022, wood if y != 0.15 else wood.lightened(0.06), 1)
	for sx: float in [-1.0, 1.0]:
		MeshKit.rounded_box(b, _at(0.35 * sx, 0.145, 0.3), Vector3(0.1, 0.29, 0.05), 0.018, dark, 1)
	if bool(style.get("woven", false)):
		for i: int in 4:
			MeshKit.rounded_box(b, _at(-0.225 + 0.15 * float(i), 0.145, 0.3), Vector3(0.045, 0.27, 0.03), 0.012, dark.lightened(0.15), 1)
	MeshKit.chamfer_cylinder(b, _turn(Vector3(PI * 0.5, 0, 0), 0, 0.15, 0.3), 0.105, 0.035, 0.012, Color("#ffd76b", 0.4), 14)
	MeshKit.rounded_box(b, _turn(Vector3(0, 0, PI * 0.25), 0, 0.15, 0.335), Vector3(0.08, 0.08, 0.02), 0.008, dark, 1)
	b.ambient_occlusion()
	b.drop_undersides()
	var body: ArrayMesh = b.commit()
	var l: MeshKit.Builder = MeshKit.Builder.new()
	for i: int in 3:
		MeshKit.rounded_box(l, _at(0, 0.03, 0.115 + 0.19 * float(i)), Vector3(0.82, 0.06, 0.2), 0.024, wood.lightened(0.1 if i != 1 else 0.16), 1)
	for sx: float in [-1.0, 1.0]:
		MeshKit.rounded_box(l, _at(0.27 * sx, 0.06, 0.3), Vector3(0.08, 0.035, 0.54), 0.014, dark, 1)
	MeshKit.rounded_box(l, _at(0, 0.075, 0.5), Vector3(0.24, 0.04, 0.07), 0.018, dark, 1)
	var lid: ArrayMesh = l.commit()
	var out: Array[ArrayMesh] = [body, lid]
	_cache[key] = out
	return out
