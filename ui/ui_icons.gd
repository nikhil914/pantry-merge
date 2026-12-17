class_name UiIcons
extends RefCounted
## Small icons drawn in code, so no font needs symbol glyphs.


static func draw(ci: CanvasItem, icon: String, center: Vector2, size: float, color: Color) -> void:
	var s: float = size * 0.5
	var w: float = maxf(3.0, size * 0.1)
	match icon:
		"back":
			ci.draw_polyline(PackedVector2Array([center + Vector2(s * 0.25, -s * 0.6), center + Vector2(-s * 0.35, 0), center + Vector2(s * 0.25, s * 0.6)]), color, w, true)
		"close":
			ci.draw_line(center + Vector2(-s, -s) * 0.55, center + Vector2(s, s) * 0.55, color, w, true)
			ci.draw_line(center + Vector2(s, -s) * 0.55, center + Vector2(-s, s) * 0.55, color, w, true)
		"help":
			ci.draw_arc(center, s * 0.85, 0.0, TAU, 32, color, w * 0.7, true)
			ci.draw_arc(center + Vector2(0, -s * 0.18), s * 0.28, PI * 1.05, PI * 2.4, 16, color, w * 0.8, true)
			ci.draw_line(center + Vector2(0, s * 0.08), center + Vector2(0, s * 0.25), color, w * 0.8, true)
			ci.draw_circle(center + Vector2(0, s * 0.48), w * 0.55, color)
		"settings":
			for i: int in 8:
				var a: float = TAU * i / 8.0
				ci.draw_line(center + Vector2(cos(a), sin(a)) * s * 0.45, center + Vector2(cos(a), sin(a)) * s * 0.85, color, w * 1.2, true)
			ci.draw_arc(center, s * 0.5, 0.0, TAU, 24, color, w, true)
			ci.draw_circle(center, s * 0.16, color)
		"coin":
			ci.draw_circle(center, s * 0.85, color)
			ci.draw_arc(center, s * 0.6, 0.0, TAU, 24, color.darkened(0.3), w * 0.6, true)
			ci.draw_rect(Rect2(center - Vector2(s * 0.1, s * 0.32), Vector2(s * 0.2, s * 0.64)), color.darkened(0.3))
		"bolt":
			var pts: PackedVector2Array = PackedVector2Array([
				center + Vector2(s * 0.15, -s * 0.9), center + Vector2(-s * 0.55, s * 0.12), center + Vector2(-s * 0.02, s * 0.12),
				center + Vector2(-s * 0.15, s * 0.9), center + Vector2(s * 0.55, -s * 0.12), center + Vector2(s * 0.02, -s * 0.12),
			])
			ci.draw_colored_polygon(pts, color)
		"book":
			ci.draw_rect(Rect2(center + Vector2(-s * 0.75, -s * 0.6), Vector2(s * 0.68, s * 1.2)), color, false, w * 0.7)
			ci.draw_rect(Rect2(center + Vector2(s * 0.07, -s * 0.6), Vector2(s * 0.68, s * 1.2)), color, false, w * 0.7)
			for k: int in 3:
				var y: float = -s * 0.3 + k * s * 0.28
				ci.draw_line(center + Vector2(-s * 0.6, y), center + Vector2(-s * 0.22, y), color, w * 0.5)
				ci.draw_line(center + Vector2(s * 0.22, y), center + Vector2(s * 0.6, y), color, w * 0.5)
		"check":
			ci.draw_polyline(PackedVector2Array([center + Vector2(-s * 0.55, 0), center + Vector2(-s * 0.15, s * 0.4), center + Vector2(s * 0.6, -s * 0.45)]), color, w * 1.2, true)
		"plus":
			ci.draw_line(center + Vector2(-s * 0.55, 0), center + Vector2(s * 0.55, 0), color, w, true)
			ci.draw_line(center + Vector2(0, -s * 0.55), center + Vector2(0, s * 0.55), color, w, true)
		"pointer":
			var tip: PackedVector2Array = PackedVector2Array([center + Vector2(0, s), center + Vector2(-s * 0.7, 0), center + Vector2(-s * 0.28, 0), center + Vector2(-s * 0.28, -s), center + Vector2(s * 0.28, -s), center + Vector2(s * 0.28, 0), center + Vector2(s * 0.7, 0)])
			ci.draw_colored_polygon(tip, color)
			tip.append(tip[0])
			ci.draw_polyline(tip, Tokens.INK, maxf(2.0, w * 0.4), true)
		"hand":
			ci.draw_circle(center, s * 0.62, Color(color, 0.35))
			ci.draw_circle(center, s * 0.38, color)
			ci.draw_arc(center, s * 0.38, 0.0, TAU, 24, Tokens.INK, maxf(2.0, w * 0.4), true)
		"star":
			ci.draw_colored_polygon(StarRow.star_points(center, s * 0.9), color)
		_:
			ci.draw_circle(center, s * 0.5, color)


## A Control that only draws one icon, for use inside rows.
class Glyph:
	extends Control
	var icon: String = ""
	var color: Color = Color.WHITE

	func _init(icon_id: String, tint: Color, side: float) -> void:
		icon = icon_id
		color = tint
		custom_minimum_size = Vector2(side, side)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		UiIcons.draw(self, icon, size * 0.5, minf(size.x, size.y), color)
