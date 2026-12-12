class_name ItemArt
extends RefCounted
## Draws an item as a flat shape: chain sets colour and outline, tier sets size and the number.


static func draw(ci: CanvasItem, center: Vector2, radius: float, chain: MergeChain, tier: int, font: Font) -> void:
	if radius <= 1.0:
		return
	var r: float = radius * (0.74 + 0.05 * tier)
	var fill: Color = chain.colour
	var edge: Color = fill.darkened(0.45)
	var pts: PackedVector2Array = outline(chain.shape, center, r)
	if pts.is_empty():
		ci.draw_circle(center, r + radius * 0.06, edge)
		ci.draw_circle(center, r, fill)
	else:
		ci.draw_colored_polygon(outline(chain.shape, center, r + radius * 0.06), edge)
		ci.draw_colored_polygon(pts, fill)
	var fs: int = maxi(1, int(radius * 0.7))
	ci.draw_string(font, center + Vector2(-radius, fs * 0.36), str(tier + 1), HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, fs, edge)


static func outline(shape: int, c: Vector2, r: float) -> PackedVector2Array:
	var sides: int = 0
	var turn: float = 0.0
	match shape:
		1:
			sides = 4
			turn = PI / 4.0
			r *= 1.2
		2:
			sides = 3
			turn = -PI / 2.0
		3:
			sides = 4
			r *= 1.1
		4:
			sides = 6
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in sides:
		var a: float = turn + TAU * i / sides
		pts.append(c + Vector2(cos(a), sin(a)) * r * (1.15 if sides == 3 else 1.0))
	if sides == 3:
		for i: int in pts.size():
			pts[i] += Vector2(0, r * 0.2)
	return pts
