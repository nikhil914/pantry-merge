class_name FoodMeshes
extends RefCounted
## Chunky clay foods for the 3D shelf, one mesh per family step, built from MeshKit shapes and cached.
## Each keeps the look of its 1.1.0 drawing: the sheaf, the sack, the jar, the cup. Origin is the
## middle of the cubby floor; every food fits a 0.8 wide footprint and stays under MAX_HEIGHT.

const MAX_HEIGHT: float = 0.5
const PLATE: Color = Color("#fbf6ee")
const CRUST: Color = Color("#e6b878")
const JAM: Color = Color("#cc4568")
const GREEN: Color = Color("#62b15b")
const DARK_GREEN: Color = Color("#45924c")
const COFFEE: Color = Color("#5b3a22")
const WOOD: Color = Color("#cfa774")
const CREAM: Color = Color("#fff5e2")
const RED: Color = Color("#d8404f")
const INK: Color = Color("#3b2a1e")
const BADGE: Color = Color("#fffaf2")

static var _cache: Dictionary = {}


static func mesh(chain: MergeChain, tier: int) -> ArrayMesh:
	var key: String = "%s:%d" % [chain.title, tier]
	if _cache.has(key):
		return _cache[key]
	var b: MeshKit.Builder = MeshKit.Builder.new()
	build(b, ItemArt.art_id(chain.title, tier), MeshKit.lift(chain.colour, 0.08))
	b.ambient_occlusion()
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


static func _plate(b: MeshKit.Builder, r: float = 0.38) -> void:
	MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
		Vector2(0, 0), Vector2(r * 0.7, 0), Vector2(r * 0.72, 0.01), Vector2(r, 0.035), Vector2(r * 0.97, 0.05),
		Vector2(r * 0.7, 0.03), Vector2(0, 0.03)]), PLATE, 16)


static func _bowl(b: MeshKit.Builder, col: Color, r: float = 0.34, h: float = 0.2) -> void:
	MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
		Vector2(0, 0), Vector2(r * 0.45, 0), Vector2(r * 0.48, 0.01), Vector2(r * 0.9, h * 0.6), Vector2(r, h),
		Vector2(r * 0.93, h), Vector2(r * 0.6, h * 0.5), Vector2(0, h * 0.45)]), col, 16)


static func _layer(b: MeshKit.Builder, y: float, r: float, h: float, col: Color) -> void:
	MeshKit.chamfer_cylinder(b, _at(0, y, 0), r, h, minf(0.03, h * 0.4), col, 16)


static func build(b: MeshKit.Builder, id: String, base: Color) -> void:
	match id:
		"wheat":
			for i: int in 5:
				var tilt: float = (float(i) - 2.0) * 0.22
				var lean: float = 0.14 if i % 2 == 0 else -0.12
				var xf: Transform3D = _turn(Vector3(lean, 0, -tilt), 0, 0.02, 0)
				MeshKit.chamfer_cylinder(b, xf, 0.03, 0.3, 0.01, base.darkened(0.25), 6)
				var top: Vector3 = xf * Vector3(0, 0.33, 0)
				MeshKit.ball(b, Transform3D(Basis.from_euler(Vector3(lean, 0, -tilt)), top), 0.075, base, Vector3(0.85, 1.7, 0.85), 5, 8)
			MeshKit.ring(b, _at(0, 0.11, 0), 0.075, 0.032, Color("#b95a14"), 12, 5)
		"flour":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0, 0), Vector2(0.24, 0), Vector2(0.29, 0.05), Vector2(0.3, 0.17), Vector2(0.26, 0.29),
				Vector2(0.12, 0.36), Vector2(0.09, 0.38), Vector2(0.14, 0.43), Vector2(0, 0.45)]), Color("#f4ead8"), 14)
			MeshKit.ring(b, _at(0, 0.37, 0), 0.1, 0.025, Color("#b07a4a"), 12, 5)
			MeshKit.chamfer_cylinder(b, _turn(Vector3(PI * 0.5, 0, 0), 0, 0.17, 0.28), 0.09, 0.03, 0.01, base, 12)
		"dough":
			MeshKit.ball(b, _at(0, 0.15, 0), 0.26, Color("#f3e2c4"), Vector3(1.15, 0.58, 1.0), 7, 14)
			MeshKit.ball(b, _at(0.08, 0.27, 0.04), 0.1, Color("#f8ecd6"), Vector3(1.4, 0.45, 1.0), 4, 10)
		"bun":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0, 0), Vector2(0.29, 0), Vector2(0.31, 0.04), Vector2(0.29, 0.14), Vector2(0.22, 0.23),
				Vector2(0.1, 0.28), Vector2(0, 0.29)]), Color("#d99a4e"), 16)
			for i: int in 6:
				var a: float = TAU * float(i) / 6.0 + 0.3
				var rr: float = 0.1 if i % 2 == 0 else 0.16
				var p: Vector3 = Vector3(cos(a) * rr, 0.27 - rr * 0.35, sin(a) * rr)
				MeshKit.ball(b, Transform3D(Basis.from_euler(Vector3(0, a, 0)), p), 0.025, CREAM, Vector3(1.6, 0.6, 0.9), 3, 6)
		"loaf":
			MeshKit.rounded_box(b, _at(0, 0.15, 0), Vector3(0.66, 0.3, 0.42), 0.13, Color("#c98a45"), 2)
			for i: int in 3:
				var x: float = (float(i) - 1.0) * 0.18
				MeshKit.rounded_box(b, _turn(Vector3(0, 0.5, 0), x, 0.3, 0), Vector3(0.05, 0.03, 0.3), 0.012, Color("#f1cf93"), 1)
		"layer_cake":
			_plate(b)
			_layer(b, 0.03, 0.26, 0.1, Color("#f6d48f"))
			_layer(b, 0.13, 0.265, 0.035, CREAM)
			_layer(b, 0.165, 0.26, 0.1, Color("#f6d48f"))
			_layer(b, 0.265, 0.275, 0.05, Color("#fff1f2"))
			MeshKit.ball(b, _at(0, 0.36, 0), 0.055, RED, Vector3.ONE, 5, 10)
		"berry":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0, 0.02), Vector2(0.1, 0.04), Vector2(0.2, 0.13), Vector2(0.24, 0.23), Vector2(0.2, 0.32),
				Vector2(0.08, 0.36), Vector2(0, 0.36)]), base, 14)
			for i: int in 5:
				var a: float = TAU * float(i) / 5.0
				MeshKit.ball(b, Transform3D(Basis.from_euler(Vector3(0, -a, 0.35)), Vector3(cos(a) * 0.07, 0.36, sin(a) * 0.07)), 0.06, GREEN, Vector3(1.4, 0.35, 0.7), 3, 6)
			for i: int in 7:
				var a2: float = TAU * float(i) / 7.0
				MeshKit.ball(b, _at(cos(a2) * 0.215, 0.2 + 0.05 * float(i % 2), sin(a2) * 0.215), 0.016, CREAM, Vector3(1, 1.5, 1), 2, 5)
		"berry_bowl":
			_bowl(b, PLATE)
			for i: int in 5:
				var a: float = TAU * float(i) / 5.0
				MeshKit.ball(b, _at(cos(a) * 0.15, 0.17, sin(a) * 0.15), 0.085, base, Vector3.ONE, 5, 9)
			MeshKit.ball(b, _at(0, 0.23, 0), 0.085, base, Vector3.ONE, 5, 9)
		"jam_jar":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0, 0), Vector2(0.19, 0), Vector2(0.21, 0.02), Vector2(0.21, 0.26), Vector2(0.19, 0.28),
				Vector2(0.15, 0.3), Vector2(0, 0.3)]), JAM, 14)
			_layer(b, 0.09, 0.215, 0.1, CREAM)
			MeshKit.chamfer_cylinder(b, _at(0, 0.29, 0), 0.19, 0.08, 0.02, Color("#f0d9b5"), 14)
			MeshKit.ball(b, _at(0, 0.14, 0.2), 0.05, RED, Vector3(1, 1, 0.4), 3, 8)
		"berry_tart":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0, 0), Vector2(0.3, 0), Vector2(0.33, 0.03), Vector2(0.34, 0.1), Vector2(0.31, 0.12),
				Vector2(0.29, 0.1), Vector2(0, 0.1)]), CRUST, 18)
			_layer(b, 0.08, 0.29, 0.03, JAM)
			for i: int in 7:
				var a: float = TAU * float(i) / 7.0
				MeshKit.ball(b, _at(cos(a) * 0.2, 0.13, sin(a) * 0.2), 0.055, base, Vector3.ONE, 4, 8)
			MeshKit.ball(b, _at(0, 0.14, 0), 0.06, base, Vector3.ONE, 4, 8)
		"berry_pie":
			_plate(b)
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0, 0.03), Vector2(0.32, 0.03), Vector2(0.34, 0.06), Vector2(0.3, 0.14), Vector2(0.2, 0.19),
				Vector2(0, 0.21)]), CRUST, 18)
			for i: int in 3:
				var o: float = (float(i) - 1.0) * 0.13
				MeshKit.rounded_box(b, _at(o, 0.19 - absf(o) * 0.2, 0), Vector3(0.05, 0.035, 0.5 - absf(o) * 0.8), 0.015, Color("#f2cf98"), 1)
				MeshKit.rounded_box(b, _at(0, 0.2 - absf(o) * 0.2, o), Vector3(0.5 - absf(o) * 0.8, 0.035, 0.05), 0.015, Color("#f2cf98"), 1)
			for p: Vector2 in [Vector2(0.065, 0.065), Vector2(-0.065, 0.065), Vector2(0.065, -0.065), Vector2(-0.065, -0.065)]:
				MeshKit.ball(b, _at(p.x, 0.2, p.y), 0.035, JAM, Vector3(1, 0.6, 1), 3, 6)
		"berry_gateau":
			_plate(b)
			_layer(b, 0.03, 0.26, 0.1, Color("#f2a7b8"))
			_layer(b, 0.13, 0.265, 0.035, CREAM)
			_layer(b, 0.165, 0.26, 0.1, Color("#f2a7b8"))
			_layer(b, 0.265, 0.275, 0.05, CREAM)
			for i: int in 5:
				var a: float = TAU * float(i) / 5.0
				MeshKit.ball(b, _at(cos(a) * 0.17, 0.35, sin(a) * 0.17), 0.05, base, Vector3.ONE, 4, 8)
		"milk_drop":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0, 0), Vector2(0.12, 0.02), Vector2(0.2, 0.09), Vector2(0.22, 0.17), Vector2(0.18, 0.25),
				Vector2(0.1, 0.33), Vector2(0.03, 0.4), Vector2(0, 0.42)]), Color("#e6f1fb"), 14)
		"milk_bottle":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0, 0), Vector2(0.15, 0), Vector2(0.16, 0.02), Vector2(0.16, 0.24), Vector2(0.1, 0.32),
				Vector2(0.08, 0.36), Vector2(0.08, 0.4), Vector2(0, 0.4)]), Color("#f7fbff"), 14)
			MeshKit.chamfer_cylinder(b, _at(0, 0.39, 0), 0.088, 0.05, 0.015, Color("#4a86c5"), 12)
			_layer(b, 0.09, 0.163, 0.09, Color("#bcd6ee"))
		"cream":
			_bowl(b, Color("#dbe9f5"))
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0, 0.09), Vector2(0.25, 0.09), Vector2(0.25, 0.13), Vector2(0.19, 0.16), Vector2(0.19, 0.2),
				Vector2(0.12, 0.23), Vector2(0.12, 0.27), Vector2(0.05, 0.3), Vector2(0, 0.35)]), Color("#fffaf0"), 14)
		"butter":
			_plate(b)
			MeshKit.rounded_box(b, _at(0, 0.1, 0), Vector3(0.38, 0.15, 0.25), 0.04, Color("#f7d55c"), 2)
			MeshKit.rounded_box(b, _turn(Vector3(0, 0.3, 0), 0.2, 0.06, 0.13), Vector3(0.1, 0.06, 0.08), 0.02, Color("#f7d55c"), 1)
		"cheese_wheel":
			MeshKit.chamfer_cylinder(b, Transform3D.IDENTITY, 0.32, 0.2, 0.05, Color("#f2c14e"), 18)
			for p: Vector2 in [Vector2(0.12, 0.05), Vector2(-0.1, 0.12), Vector2(-0.05, -0.14), Vector2(0.15, -0.1)]:
				MeshKit.ball(b, _at(p.x, 0.2, p.y), 0.04, Color("#d9a21b"), Vector3(1, 0.25, 1), 3, 8)
		"sprout":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0, 0), Vector2(0.27, 0), Vector2(0.2, 0.06), Vector2(0.1, 0.09), Vector2(0, 0.1)]), Color("#8a5a3a"), 14)
			MeshKit.chamfer_cylinder(b, _at(0, 0.08, 0), 0.022, 0.2, 0.006, DARK_GREEN, 6)
			MeshKit.ball(b, _turn(Vector3(0, 0, 0.45), 0.1, 0.29, 0), 0.1, base, Vector3(1.4, 0.35, 0.8), 4, 8)
			MeshKit.ball(b, _turn(Vector3(0, 0, -0.45), -0.1, 0.29, 0), 0.1, base, Vector3(1.4, 0.35, 0.8), 4, 8)
		"herb":
			for i: int in 3:
				var tilt: float = (float(i) - 1.0) * 0.28
				var xf: Transform3D = _turn(Vector3(0.1 * float(i % 2), 0, -tilt), 0, 0.02, 0)
				MeshKit.chamfer_cylinder(b, xf, 0.018, 0.28, 0.006, DARK_GREEN, 6)
				for k: int in 3:
					var at: Vector3 = xf * Vector3(0.05 * (1.0 if k % 2 == 0 else -1.0), 0.17 + 0.08 * float(k), 0)
					MeshKit.ball(b, Transform3D(Basis.from_euler(Vector3(0, float(k), 0.5 * (1.0 if k % 2 == 0 else -1.0))), at), 0.07, base if k != 1 else DARK_GREEN, Vector3(1.2, 0.4, 0.8), 3, 7)
			MeshKit.ring(b, _at(0, 0.08, 0), 0.05, 0.022, Color("#c8a06a"), 12, 5)
		"salad":
			_bowl(b, WOOD)
			for i: int in 6:
				var a: float = TAU * float(i) / 6.0
				MeshKit.ball(b, _at(cos(a) * 0.15, 0.17, sin(a) * 0.15), 0.1, base if i % 2 == 0 else DARK_GREEN, Vector3(1.1, 0.6, 1.1), 4, 8)
			MeshKit.ball(b, _at(0.03, 0.24, 0.02), 0.065, RED, Vector3.ONE, 5, 9)
		"herb_soup":
			_bowl(b, PLATE)
			_layer(b, 0.13, 0.28, 0.03, Color("#7cb35a"))
			MeshKit.ball(b, _at(0.06, 0.165, 0.02), 0.06, DARK_GREEN, Vector3(1.4, 0.3, 0.8), 3, 7)
			MeshKit.ball(b, _at(-0.08, 0.165, -0.05), 0.05, DARK_GREEN, Vector3(1.4, 0.3, 0.8), 3, 7)
		"garden_platter":
			_plate(b, 0.4)
			for p: Vector3 in [Vector3(-0.15, 0.08, -0.08), Vector3(0.05, 0.08, -0.15), Vector3(-0.05, 0.08, 0.1)]:
				MeshKit.ball(b, _at(p.x, p.y, p.z), 0.11, base, Vector3(1.1, 0.55, 1.1), 4, 8)
			MeshKit.ball(b, _at(0.16, 0.08, 0.05), 0.07, RED, Vector3.ONE, 5, 9)
			MeshKit.ball(b, _at(0.06, 0.07, 0.2), 0.055, RED, Vector3.ONE, 4, 8)
			MeshKit.lathe(b, _turn(Vector3(0, 0.4, PI * 0.5), 0.2, 0.07, -0.12), PackedVector2Array([
				Vector2(0, 0), Vector2(0.04, 0.01), Vector2(0.035, 0.1), Vector2(0, 0.18)]), Color("#e98a35"), 8)
		"bean":
			MeshKit.ball(b, _at(0, 0.13, 0), 0.2, base, Vector3(1.3, 0.65, 0.95), 6, 12)
			MeshKit.rounded_box(b, _at(0, 0.255, 0), Vector3(0.32, 0.02, 0.035), 0.01, Color("#6b4428"), 1)
		"roasted_bean":
			for side: float in [-1.0, 1.0]:
				var xf: Transform3D = _turn(Vector3(0, 0.5 * side, 0), 0.1 * side, 0.1, -0.05 * side)
				MeshKit.ball(b, xf, 0.16, Color("#6b4428"), Vector3(1.3, 0.62, 0.95), 6, 12)
				MeshKit.rounded_box(b, xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), Vector3(0.26, 0.02, 0.03), 0.01, Color("#3e2515"), 1)
		"ground_coffee":
			MeshKit.rounded_box(b, _at(0, 0.19, 0), Vector3(0.42, 0.38, 0.28), 0.05, Color("#c9a06a"), 2)
			MeshKit.rounded_box(b, _at(0, 0.4, 0), Vector3(0.44, 0.06, 0.3), 0.02, Color("#a97f4f"), 1)
			MeshKit.chamfer_cylinder(b, _turn(Vector3(PI * 0.5, 0, 0), 0, 0.19, 0.155), 0.1, 0.02, 0.008, COFFEE, 14)
			MeshKit.ball(b, _at(0, 0.19, 0.175), 0.05, Color("#a0704a"), Vector3(1.2, 0.9, 0.4), 3, 8)
		"coffee_cup":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0, 0), Vector2(0.24, 0), Vector2(0.31, 0.03), Vector2(0.3, 0.045), Vector2(0, 0.03)]), PLATE, 16)
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0, 0.03), Vector2(0.13, 0.03), Vector2(0.15, 0.05), Vector2(0.19, 0.24), Vector2(0.2, 0.27),
				Vector2(0.18, 0.27), Vector2(0, 0.25)]), Color("#fbf8f2"), 14)
			_layer(b, 0.235, 0.175, 0.02, COFFEE)
			MeshKit.ring(b, _turn(Vector3(PI * 0.5, 0, 0), 0.22, 0.16, 0), 0.06, 0.022, Color("#fbf8f2"), 12, 5)
		"coffee_pot":
			MeshKit.lathe(b, Transform3D.IDENTITY, PackedVector2Array([
				Vector2(0, 0), Vector2(0.19, 0), Vector2(0.23, 0.05), Vector2(0.24, 0.17), Vector2(0.19, 0.29),
				Vector2(0.12, 0.35), Vector2(0.1, 0.37), Vector2(0, 0.38)]), Color("#b07a4a"), 14)
			MeshKit.ball(b, _at(0, 0.4, 0), 0.045, COFFEE, Vector3.ONE, 4, 8)
			MeshKit.lathe(b, _turn(Vector3(0, 0, -0.9), 0.18, 0.13, 0), PackedVector2Array([
				Vector2(0.05, 0), Vector2(0.035, 0.1), Vector2(0.02, 0.2)]), Color("#b07a4a"), 8)
			MeshKit.ring(b, _turn(Vector3(PI * 0.5, 0, 0), -0.25, 0.19, 0), 0.08, 0.025, COFFEE, 12, 5)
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
	MeshKit.rounded_box(b, _at(0, 0.24, 0), Vector3(0.76, 0.46, 0.64), 0.06, wood, 2)
	for y: float in [0.11, 0.33]:
		MeshKit.rounded_box(b, _at(0, y, 0), Vector3(0.8, 0.07, 0.68), 0.025, dark, 1)
	for sx: float in [-1.0, 1.0]:
		MeshKit.rounded_box(b, _turn(Vector3(0, 0, 0.62 * sx), 0, 0.23, 0.33), Vector3(0.06, 0.5, 0.02), 0.01, dark, 1)
	if bool(style.get("woven", false)):
		for i: int in 5:
			MeshKit.rounded_box(b, _at(-0.3 + 0.15 * float(i), 0.22, 0.33), Vector3(0.04, 0.34, 0.02), 0.01, dark.lightened(0.15), 1)
	b.ambient_occlusion()
	var body: ArrayMesh = b.commit()
	var l: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.rounded_box(l, _at(0, 0.035, 0.36), Vector3(0.82, 0.07, 0.72), 0.03, wood.lightened(0.05), 2)
	MeshKit.rounded_box(l, _at(0, 0.075, 0.36), Vector3(0.6, 0.03, 0.08), 0.012, dark, 1)
	var lid: ArrayMesh = l.commit()
	var out: Array[ArrayMesh] = [body, lid]
	_cache[key] = out
	return out
