class_name ItemArt
extends RefCounted
## Draws ingredients and dishes as flat shapes with an ink outline. Art is keyed by family title and tier.
## Every item also gets a badge in its family's shape with the tier number, so colour is never needed.

const ART: Dictionary = {
	"Grain": ["wheat", "flour", "dough", "bun", "loaf", "layer_cake"],
	"Berry": ["berry", "berry_bowl", "jam_jar", "berry_tart", "berry_pie", "berry_gateau"],
	"Dairy": ["milk_drop", "milk_bottle", "cream", "butter", "cheese_wheel"],
	"Leaf": ["sprout", "herb", "salad", "herb_soup", "garden_platter"],
	"Bean": ["bean", "roasted_bean", "ground_coffee", "coffee_cup", "coffee_pot"],
}
const PLATE: Color = Color("#fbf6ee")
const CRUST: Color = Color("#e3b16d")
const JAM: Color = Color("#c43d63")
const GREEN: Color = Color("#5aa853")
const DARK_GREEN: Color = Color("#3f8a46")
const COFFEE: Color = Color("#5b3a22")
const WOOD: Color = Color("#c8a06a")
const CREAM: Color = Color("#fff3dc")

## Half side of a picture, in radii.
const PICTURE: float = 1.04
const CRATE_EMPTY: Color = Color(0.72, 0.7, 0.68)

## When alpha is above zero every fill uses this colour, for silhouettes.
static var silhouette: Color = Color(0, 0, 0, 0)
static var _c: Vector2 = Vector2.ZERO
static var _u: float = 1.0
static var _w: float = 2.0


static func has_art(family: String, tier: int) -> bool:
	return ART.has(family) and tier >= 0 and tier < (ART[family] as Array).size()


static func art_id(family: String, tier: int) -> String:
	return str((ART[family] as Array)[tier]) if has_art(family, tier) else ""


static func draw(ci: CanvasItem, center: Vector2, radius: float, chain: MergeChain, tier: int, font: Font, badge: bool = true) -> void:
	if radius <= 1.0:
		return
	_c = center
	_u = radius * 0.9
	_w = maxf(2.0, radius * 0.07)
	var id: String = art_id(chain.title, tier)
	if FoodSprites.has(id):
		_picture(ci, id, center, radius)
	elif id == "":
		_fallback(ci, chain)
	else:
		_draw_id(ci, id, chain.colour)
	if badge:
		draw_badge(ci, center + Vector2(radius, radius) * 0.66, radius * 0.3, chain.shape, tier, font)


static func _picture(ci: CanvasItem, id: String, center: Vector2, radius: float) -> void:
	var half: Vector2 = Vector2.ONE * radius * PICTURE
	var hidden: bool = silhouette.a > 0.0
	ci.draw_texture_rect(FoodSprites.flat(id) if hidden else FoodSprites.texture(id), Rect2(center - half, half * 2.0), false, silhouette if hidden else Color.WHITE)


static func _draw_id(ci: CanvasItem, id: String, base: Color) -> void:
	match id:
		"wheat":
			_wheat(ci, base)
		"flour":
			_flour(ci, base)
		"dough":
			_dough(ci, base)
		"bun":
			_bun(ci, base)
		"loaf":
			_loaf(ci, base)
		"layer_cake":
			_layer_cake(ci, base)
		"berry":
			_berry(ci, base)
		"berry_bowl":
			_berry_bowl(ci, base)
		"jam_jar":
			_jam_jar(ci, base)
		"berry_tart":
			_berry_tart(ci, base)
		"berry_pie":
			_berry_pie(ci, base)
		"berry_gateau":
			_berry_gateau(ci, base)
		"milk_drop":
			_milk_drop(ci, base)
		"milk_bottle":
			_milk_bottle(ci, base)
		"cream":
			_cream(ci, base)
		"butter":
			_butter(ci, base)
		"cheese_wheel":
			_cheese_wheel(ci, base)
		"sprout":
			_sprout(ci, base)
		"herb":
			_herb(ci, base)
		"salad":
			_salad(ci, base)
		"herb_soup":
			_herb_soup(ci, base)
		"garden_platter":
			_garden_platter(ci, base)
		"bean":
			_bean(ci, base)
		"roasted_bean":
			_roasted_bean(ci, base)
		"ground_coffee":
			_ground_coffee(ci, base)
		"coffee_cup":
			_coffee_cup(ci, base)
		"coffee_pot":
			_coffee_pot(ci, base)


## Small token in the family's shape with the tier number.
static func draw_badge(ci: CanvasItem, pos: Vector2, r: float, shape: int, tier: int, font: Font) -> void:
	var ink: Color = Tokens.INK
	var fill: Color = Color("#fffaf2")
	var pts: PackedVector2Array = shape_points(shape, pos, r)
	if pts.is_empty():
		ci.draw_circle(pos, r + maxf(1.5, r * 0.14), ink)
		ci.draw_circle(pos, r, fill)
	else:
		ci.draw_colored_polygon(shape_points(shape, pos, r + maxf(1.5, r * 0.16)), ink)
		ci.draw_colored_polygon(pts, fill)
	var fs: int = maxi(1, int(r * 1.15))
	var dy: float = r * 0.18 if shape == 2 else 0.0
	ci.draw_string(font, pos + Vector2(-r, fs * 0.36 + dy), str(tier + 1), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, ink)


## 0 circle (empty array), 1 square, 2 triangle, 3 diamond, 4 hexagon.
static func shape_points(shape: int, c: Vector2, r: float) -> PackedVector2Array:
	var sides: int = 0
	var turn: float = 0.0
	match shape:
		1:
			sides = 4
			turn = PI / 4.0
			r *= 1.15
		2:
			sides = 3
			turn = -PI / 2.0
			r *= 1.25
		3:
			sides = 4
			r *= 1.15
		4:
			sides = 6
			r *= 1.05
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in sides:
		var a: float = turn + TAU * i / sides
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	if sides == 3:
		for i: int in pts.size():
			pts[i] += Vector2(0, r * 0.18)
	return pts


## The pantry crate. empty dims it and adds a sleep mark.
static func draw_crate(ci: CanvasItem, center: Vector2, half: float, empty: bool, squash: float = 1.0) -> void:
	var sz: Vector2 = Vector2(half * 2.0 / squash, half * 2.0 * squash)
	var r: Rect2 = Rect2(center + Vector2(-sz.x * 0.5, half - sz.y), sz)
	if FoodSprites.has("crate"):
		ci.draw_texture_rect(FoodSprites.texture("crate"), r.grow(half * 0.12), false, CRATE_EMPTY if empty else Color.WHITE)
		return
	var wood: Color = Color("#b07a4a") if not empty else Color("#9c8574")
	var dark: Color = Color("#7a4f2c") if not empty else Color("#6f5f53")
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = wood
	sb.border_color = Tokens.INK
	sb.set_border_width_all(int(maxf(2.0, half * 0.07)))
	sb.set_corner_radius_all(int(half * 0.18))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, r)
	var inner: Rect2 = r.grow(-half * 0.2)
	for k: int in 3:
		var y: float = inner.position.y + inner.size.y * (0.17 + 0.33 * k)
		ci.draw_line(Vector2(inner.position.x, y), Vector2(inner.end.x, y), dark, maxf(2.0, half * 0.08))
	ci.draw_line(inner.position, inner.end, dark, maxf(3.0, half * 0.12))
	if empty:
		var f: Vector2 = r.position + Vector2(r.size.x * 0.78, -half * 0.12)
		ci.draw_polyline(PackedVector2Array([f, f + Vector2(half * 0.25, 0), f + Vector2(0, half * 0.25), f + Vector2(half * 0.25, half * 0.25)]), Tokens.INK, maxf(2.0, half * 0.06), true)


# Helpers. Coordinates are in item units: -1 to 1 around the centre.

static func _p(x: float, y: float) -> Vector2:
	return _c + Vector2(x, y) * _u


static func _f(c: Color) -> Color:
	return silhouette if silhouette.a > 0.0 else c


static func _circle(ci: CanvasItem, x: float, y: float, r: float, fill: Color) -> void:
	ci.draw_circle(_p(x, y), r * _u + _w, Tokens.INK)
	ci.draw_circle(_p(x, y), r * _u, _f(fill))


static func _dot(ci: CanvasItem, x: float, y: float, r: float, fill: Color) -> void:
	ci.draw_circle(_p(x, y), r * _u, _f(fill))


static func _poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color) -> void:
	ci.draw_colored_polygon(pts, _f(fill))
	var loop: PackedVector2Array = pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, Tokens.INK, _w * 1.6, true)


static func _fill(ci: CanvasItem, pts: PackedVector2Array, fill: Color) -> void:
	ci.draw_colored_polygon(pts, _f(fill))


static func _line(ci: CanvasItem, x0: float, y0: float, x1: float, y1: float, color: Color, width: float) -> void:
	ci.draw_line(_p(x0, y0), _p(x1, y1), _f(color), width * _u, true)


static func _arc(ci: CanvasItem, x: float, y: float, r: float, a0: float, a1: float, color: Color, width: float) -> void:
	ci.draw_arc(_p(x, y), r * _u, a0, a1, 16, _f(color), width * _u, true)


static func _pts(coords: Array[float]) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in range(0, coords.size(), 2):
		out.append(_p(coords[i], coords[i + 1]))
	return out


static func _ell(x: float, y: float, rx: float, ry: float, rot: float = 0.0, n: int = 28) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in n:
		var a: float = TAU * i / n
		out.append(_p(x, y) + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot) * _u)
	return out


## Half ellipse with a flat edge at y; up = dome above the edge, else a bowl below it.
static func _half(x: float, y: float, rx: float, ry: float, up: bool) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var n: int = 16
	for i: int in n + 1:
		var a: float = PI * i / n
		out.append(_p(x, y) + Vector2(cos(a) * rx, (-1.0 if up else 1.0) * sin(a) * ry) * _u)
	return out


static func _rr(x0: float, y0: float, x1: float, y1: float, rad: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var corners: Array[Vector2] = [Vector2(x1 - rad, y1 - rad), Vector2(x0 + rad, y1 - rad), Vector2(x0 + rad, y0 + rad), Vector2(x1 - rad, y0 + rad)]
	for k: int in 4:
		for i: int in 5:
			var a: float = PI * 0.5 * k + PI * 0.5 * i / 4.0
			out.append(_p(corners[k].x, corners[k].y) + Vector2(cos(a), sin(a)) * rad * _u)
	return out


static func _fallback(ci: CanvasItem, chain: MergeChain) -> void:
	var pts: PackedVector2Array = shape_points(chain.shape, _c, _u * 0.8)
	if pts.is_empty():
		_circle(ci, 0, 0, 0.8, chain.colour)
	else:
		_poly(ci, pts, chain.colour)


# Grain

static func _wheat(ci: CanvasItem, base: Color) -> void:
	_line(ci, 0, 0.9, 0, -0.5, Tokens.INK, 0.17)
	_line(ci, 0, 0.88, 0, -0.48, Color("#b5893c"), 0.08)
	for i: int in 3:
		var y: float = 0.38 - i * 0.33
		_poly(ci, _ell(-0.2, y, 0.3, 0.14, -0.7), base)
		_poly(ci, _ell(0.2, y, 0.3, 0.14, 0.7), base)
	_poly(ci, _ell(0, -0.68, 0.14, 0.28), base)


static func _flour(ci: CanvasItem, base: Color) -> void:
	_poly(ci, _ell(0, -0.66, 0.3, 0.13), Color("#f4ead8"))
	_poly(ci, _pts([-0.2, -0.58, 0.2, -0.58, 0.32, -0.36, -0.32, -0.36]), Color("#f4ead8"))
	_poly(ci, _pts([-0.45, -0.38, 0.45, -0.38, 0.66, 0.5, 0.52, 0.82, -0.52, 0.82, -0.66, 0.5]), Color("#f4ead8"))
	_line(ci, -0.3, -0.42, 0.3, -0.42, Color("#b5893c"), 0.09)
	_circle(ci, 0, 0.25, 0.24, base)
	_line(ci, 0, 0.38, 0, 0.1, Color("#b5893c"), 0.06)


static func _dough(ci: CanvasItem, _base: Color) -> void:
	_poly(ci, _ell(0, 0.15, 0.82, 0.56), Color("#f2ddb3"))
	_fill(ci, _ell(-0.28, -0.05, 0.26, 0.12, -0.2), Color("#fff3dc"))
	_arc(ci, 0.18, 0.25, 0.3, PI * 1.1, PI * 1.65, Tokens.INK, 0.05)
	_arc(ci, -0.15, 0.4, 0.22, PI * 1.15, PI * 1.7, Tokens.INK, 0.05)


static func _bun(ci: CanvasItem, _base: Color) -> void:
	_poly(ci, _rr(-0.8, 0.22, 0.8, 0.62, 0.18), Color("#f0c98a"))
	_poly(ci, _half(0, 0.32, 0.8, 0.78, true), Color("#d99a52"))
	for p: Vector2 in [Vector2(-0.35, -0.05), Vector2(0, -0.25), Vector2(0.3, -0.02), Vector2(0.05, 0.08), Vector2(-0.15, -0.3)]:
		_fill(ci, _ell(p.x, p.y, 0.07, 0.04, 0.4), CREAM)


static func _loaf(ci: CanvasItem, _base: Color) -> void:
	_poly(ci, _rr(-0.88, -0.4, 0.88, 0.58, 0.36), Color("#c98b45"))
	_fill(ci, _rr(-0.7, -0.32, 0.7, -0.12, 0.1), Color("#dba468"))
	for k: int in 3:
		var x: float = -0.45 + k * 0.42
		_line(ci, x, -0.05, x + 0.22, 0.35, Color("#f0c98a"), 0.1)


static func _layer_cake(ci: CanvasItem, _base: Color) -> void:
	_poly(ci, _ell(0, 0.74, 0.95, 0.2), PLATE)
	_poly(ci, _rr(-0.66, -0.2, 0.66, 0.68, 0.08), Color("#f0c98a"))
	_fill(ci, _rr(-0.64, 0.14, 0.64, 0.26, 0.02), CREAM)
	_poly(ci, _rr(-0.72, -0.42, 0.72, -0.1, 0.12), CREAM)
	for x: float in [-0.45, -0.1, 0.3]:
		_dot(ci, x, -0.08, 0.09, CREAM)
	_line(ci, 0.02, -0.62, 0.15, -0.85, DARK_GREEN, 0.06)
	_circle(ci, 0, -0.56, 0.16, Color("#d8324f"))


# Berry

static func _berry(ci: CanvasItem, base: Color) -> void:
	_circle(ci, 0, 0.12, 0.62, base)
	for p: Vector2 in [Vector2(-0.25, 0.0), Vector2(0.22, -0.05), Vector2(0, 0.3), Vector2(-0.3, 0.38), Vector2(0.3, 0.35)]:
		_fill(ci, _ell(p.x, p.y, 0.05, 0.08), Color("#ffe29a"))
	_poly(ci, _ell(-0.2, -0.5, 0.25, 0.1, -0.35), GREEN)
	_poly(ci, _ell(0.2, -0.5, 0.25, 0.1, 0.35), GREEN)
	_line(ci, 0, -0.5, 0.05, -0.8, DARK_GREEN, 0.08)


static func _berry_bowl(ci: CanvasItem, base: Color) -> void:
	_circle(ci, -0.32, -0.05, 0.27, base)
	_circle(ci, 0.32, -0.05, 0.27, base)
	_circle(ci, 0, -0.28, 0.28, base)
	_poly(ci, _half(0, 0.05, 0.88, 0.72, false), PLATE)
	_line(ci, -0.8, 0.14, 0.8, 0.14, Color("#e7d8c3"), 0.06)


static func _jam_jar(ci: CanvasItem, base: Color) -> void:
	_poly(ci, _rr(-0.56, -0.38, 0.56, 0.84, 0.2), JAM)
	_fill(ci, _rr(-0.44, -0.25, -0.3, 0.6, 0.06), base.lightened(0.35))
	_poly(ci, _rr(-0.62, -0.7, 0.62, -0.36, 0.1), Color("#f2c14e"))
	_line(ci, -0.4, -0.53, 0.4, -0.53, Color("#c9971f"), 0.05)
	_poly(ci, _ell(0.05, 0.25, 0.38, 0.25), CREAM)
	_dot(ci, 0.05, 0.25, 0.1, base)


static func _berry_tart(ci: CanvasItem, base: Color) -> void:
	_poly(ci, _pts([-0.9, 0.08, 0.9, 0.08, 0.68, 0.62, -0.68, 0.62]), CRUST)
	_poly(ci, _ell(0, 0.08, 0.9, 0.2), JAM)
	for x: float in [-0.5, -0.17, 0.17, 0.5]:
		_circle(ci, x, -0.04, 0.17, base)
	_line(ci, -0.6, 0.35, 0.6, 0.35, Color("#c48b45"), 0.05)


static func _berry_pie(ci: CanvasItem, base: Color) -> void:
	_poly(ci, _ell(0, 0.6, 0.96, 0.26), PLATE)
	_poly(ci, _half(0, 0.52, 0.86, 0.7, true), CRUST)
	for p: Vector2 in [Vector2(-0.35, 0.18), Vector2(0.1, 0.28), Vector2(0.4, 0.05), Vector2(-0.1, -0.1)]:
		_dot(ci, p.x, p.y, 0.09, JAM)
	for x: float in [-0.45, 0.0, 0.45]:
		_line(ci, x, 0.48, x * 0.85, 0.52 - sqrt(maxf(0.0, 1.0 - pow(x / 0.86, 2.0))) * 0.62, Color("#c48b45"), 0.08)
	_line(ci, -0.72, 0.26, 0.72, 0.26, Color("#c48b45"), 0.08)
	_line(ci, -0.5, -0.02, 0.5, -0.02, Color("#c48b45"), 0.08)


static func _berry_gateau(ci: CanvasItem, base: Color) -> void:
	_poly(ci, _ell(0, 0.74, 0.95, 0.2), PLATE)
	_poly(ci, _rr(-0.76, 0.12, 0.76, 0.72, 0.1), Color("#f6b6c8"))
	_poly(ci, _rr(-0.5, -0.36, 0.5, 0.16, 0.1), Color("#f9cad7"))
	for x: float in [-0.55, -0.2, 0.15, 0.5]:
		_dot(ci, x, 0.2, 0.08, Color("#fff3f6"))
	for x: float in [-0.28, 0.0, 0.28]:
		_circle(ci, x, -0.46, 0.13, base)


# Dairy

static func _milk_drop(ci: CanvasItem, _base: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([_p(0, -0.85)])
	var n: int = 20
	for i: int in n + 1:
		var a: float = -PI * 0.5 + 0.7 + (TAU - 1.4) * i / n
		pts.append(_p(0, 0.22) + Vector2(cos(a), sin(a)) * 0.58 * _u)
	_poly(ci, pts, Color("#eaf4fb"))
	_fill(ci, _ell(-0.2, 0.15, 0.1, 0.2, 0.3), Color.WHITE)


static func _milk_bottle(ci: CanvasItem, _base: Color) -> void:
	_poly(ci, _pts([-0.27, -0.25, 0.27, -0.25, 0.48, 0.0, -0.48, 0.0]), Color("#f4f9fd"))
	_poly(ci, _rr(-0.48, -0.08, 0.48, 0.88, 0.2), Color("#f4f9fd"))
	_poly(ci, _rr(-0.27, -0.6, 0.27, -0.2, 0.06), Color("#f4f9fd"))
	_poly(ci, _rr(-0.32, -0.8, 0.32, -0.58, 0.06), Color("#5b9bd5"))
	_poly(ci, _rr(-0.36, 0.22, 0.36, 0.58, 0.08), Color("#cfe3f2"))


static func _cream(ci: CanvasItem, _base: Color) -> void:
	_poly(ci, _ell(0, -0.5, 0.12, 0.2), Color("#fffdf8"))
	_poly(ci, _ell(0, -0.3, 0.3, 0.14), Color("#fffdf8"))
	_poly(ci, _ell(0, -0.1, 0.46, 0.17), Color("#fffdf8"))
	_poly(ci, _ell(0, 0.12, 0.62, 0.2), Color("#fffdf8"))
	_poly(ci, _half(0, 0.18, 0.84, 0.62, false), Color("#cfe3f2"))


static func _butter(ci: CanvasItem, _base: Color) -> void:
	_poly(ci, _ell(0, 0.58, 0.95, 0.24), Color("#cfe3f2"))
	_poly(ci, _pts([-0.62, 0.0, 0.42, 0.0, 0.42, 0.52, -0.62, 0.52]), Color("#f5d76e"))
	_poly(ci, _pts([-0.62, 0.0, 0.42, 0.0, 0.7, -0.26, -0.34, -0.26]), Color("#fbe9a0"))
	_poly(ci, _pts([0.42, 0.0, 0.7, -0.26, 0.7, 0.26, 0.42, 0.52]), Color("#e0bd4f"))


static func _cheese_wheel(ci: CanvasItem, _base: Color) -> void:
	var body: PackedVector2Array = PackedVector2Array()
	var n: int = 14
	for i: int in n + 1:
		var a: float = PI + PI * i / n
		body.append(_p(0, -0.12) + Vector2(cos(a) * 0.84, sin(a) * 0.3) * _u)
	for i: int in n + 1:
		var a: float = PI * i / n
		body.append(_p(0, 0.42) + Vector2(cos(a) * 0.84, sin(a) * 0.3) * _u)
	_poly(ci, body, Color("#f2c14e"))
	_poly(ci, _ell(0, -0.12, 0.84, 0.3), Color("#f8d978"))
	for p: Vector2 in [Vector2(-0.35, -0.15), Vector2(0.25, -0.05), Vector2(0.1, -0.25), Vector2(-0.5, 0.35), Vector2(0.45, 0.4)]:
		_fill(ci, _ell(p.x, p.y, 0.09, 0.05), Color("#d9a21b"))


# Leaf

static func _sprout(ci: CanvasItem, base: Color) -> void:
	_line(ci, 0, 0.5, 0, -0.1, Tokens.INK, 0.14)
	_line(ci, 0, 0.5, 0, -0.08, DARK_GREEN, 0.07)
	_poly(ci, _ell(-0.3, -0.25, 0.36, 0.17, -0.5), base)
	_poly(ci, _ell(0.3, -0.32, 0.36, 0.17, 0.5), base)
	_poly(ci, _half(0, 0.78, 0.72, 0.36, true), Color("#8a5a3c"))


static func _herb(ci: CanvasItem, base: Color) -> void:
	for tip: Vector2 in [Vector2(-0.4, -0.35), Vector2(0, -0.55), Vector2(0.4, -0.35)]:
		_line(ci, 0, 0.82, tip.x, tip.y, DARK_GREEN, 0.07)
	for p: Array in [[-0.42, -0.45, -0.5], [0.0, -0.68, 0.0], [0.42, -0.45, 0.5], [-0.25, 0.0, -0.9], [0.25, -0.05, 0.9], [0.0, -0.2, 0.0]]:
		_poly(ci, _ell(float(p[0]), float(p[1]), 0.15, 0.27, float(p[2])), base)
	_poly(ci, _rr(-0.2, 0.36, 0.2, 0.52, 0.04), WOOD)


static func _salad(ci: CanvasItem, base: Color) -> void:
	_circle(ci, -0.42, -0.08, 0.3, base)
	_circle(ci, 0.42, -0.08, 0.3, base.lightened(0.15))
	_circle(ci, 0, -0.3, 0.32, GREEN)
	_circle(ci, 0.18, -0.06, 0.16, Color("#e0533d"))
	_poly(ci, _half(0, 0.1, 0.92, 0.72, false), WOOD)
	_line(ci, -0.82, 0.18, 0.82, 0.18, Color("#a8804e"), 0.06)


static func _herb_soup(ci: CanvasItem, _base: Color) -> void:
	for x: float in [-0.3, 0.0, 0.3]:
		_arc(ci, x + 0.06, -0.55, 0.12, PI * 0.5, PI * 1.5, Color(Tokens.INK, 0.4), 0.05)
		_arc(ci, x - 0.06, -0.31, 0.12, -PI * 0.5, PI * 0.5, Color(Tokens.INK, 0.4), 0.05)
	_poly(ci, _half(0, 0.05, 0.88, 0.72, false), PLATE)
	_poly(ci, _ell(0, 0.05, 0.88, 0.2), Color("#8fcf6a"))
	_poly(ci, _ell(0.22, 0.02, 0.18, 0.07, 0.3), DARK_GREEN)


static func _garden_platter(ci: CanvasItem, base: Color) -> void:
	_poly(ci, _ell(0, 0.32, 0.96, 0.5), PLATE)
	_fill(ci, _ell(0, 0.32, 0.75, 0.36), Color("#efe4d4"))
	_circle(ci, -0.45, 0.2, 0.25, base)
	_circle(ci, -0.25, 0.0, 0.22, GREEN)
	_circle(ci, 0.05, 0.2, 0.2, Color("#e0533d"))
	_poly(ci, _pts([0.28, 0.02, 0.78, 0.22, 0.36, 0.38]), Color("#f08a2e"))
	_circle(ci, -0.05, 0.5, 0.13, Color("#e2557a"))
	_poly(ci, _ell(0.42, 0.52, 0.16, 0.07, -0.3), DARK_GREEN)


# Bean

static func _bean(ci: CanvasItem, base: Color) -> void:
	_poly(ci, _ell(0, 0.05, 0.62, 0.4, -0.5), base)
	_arc(ci, 0.05, 0.1, 0.32, PI * 1.05, PI * 1.6, base.darkened(0.4), 0.06)
	_fill(ci, _ell(-0.22, -0.12, 0.16, 0.07, -0.5), base.lightened(0.3))


static func _roasted_bean(ci: CanvasItem, _base: Color) -> void:
	_poly(ci, _ell(0.38, -0.4, 0.34, 0.24, -0.7), COFFEE)
	_poly(ci, _ell(-0.08, 0.15, 0.6, 0.42, 0.6), COFFEE)
	ci.draw_polyline(_pts([-0.42, -0.12, -0.12, 0.1, 0.0, 0.2, 0.28, 0.42]), _f(Color("#8a5a3c")), 0.08 * _u, true)


static func _ground_coffee(ci: CanvasItem, _base: Color) -> void:
	_poly(ci, _rr(-0.56, -0.46, 0.56, 0.86, 0.12), WOOD)
	_poly(ci, _pts([-0.56, -0.46, 0.56, -0.46, 0.5, -0.74, -0.5, -0.74]), Color("#b48a56"))
	_line(ci, -0.56, -0.46, 0.56, -0.46, Tokens.INK, 0.04)
	_poly(ci, _ell(0, 0.22, 0.32, 0.32), CREAM)
	_poly(ci, _half(0, 0.34, 0.24, 0.16, true), COFFEE)


static func _coffee_cup(ci: CanvasItem, _base: Color) -> void:
	for x: float in [-0.2, 0.15]:
		_arc(ci, x + 0.06, -0.72, 0.1, PI * 0.5, PI * 1.5, Color(Tokens.INK, 0.4), 0.05)
		_arc(ci, x - 0.06, -0.52, 0.1, -PI * 0.5, PI * 0.5, Color(Tokens.INK, 0.4), 0.05)
	_poly(ci, _ell(0, 0.66, 0.92, 0.22), PLATE)
	_arc(ci, 0.55, 0.15, 0.22, -PI * 0.6, PI * 0.6, Tokens.INK, 0.16)
	_arc(ci, 0.55, 0.15, 0.22, -PI * 0.6, PI * 0.6, PLATE, 0.07)
	_poly(ci, _pts([-0.62, -0.25, 0.62, -0.25, 0.44, 0.6, -0.44, 0.6]), PLATE)
	_poly(ci, _ell(0, -0.25, 0.62, 0.15), COFFEE)


static func _coffee_pot(ci: CanvasItem, base: Color) -> void:
	_poly(ci, _pts([-0.42, -0.1, -0.95, -0.42, -0.55, 0.22]), base)
	_arc(ci, 0.6, 0.2, 0.3, -PI * 0.6, PI * 0.6, Tokens.INK, 0.18)
	_arc(ci, 0.6, 0.2, 0.3, -PI * 0.6, PI * 0.6, base, 0.08)
	_poly(ci, _pts([-0.45, -0.32, 0.45, -0.32, 0.62, 0.72, -0.62, 0.72]), base)
	_fill(ci, _rr(-0.5, 0.2, 0.5, 0.34, 0.02), base.darkened(0.25))
	_poly(ci, _half(0, -0.3, 0.46, 0.24, true), base.lightened(0.15))
	_circle(ci, 0, -0.6, 0.1, base.darkened(0.2))
