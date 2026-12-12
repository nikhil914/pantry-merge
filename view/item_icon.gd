class_name ItemIcon
extends Control

var chain: MergeChain
var tier: int = 0
var ready_mark: bool = false


func _draw() -> void:
	var r: float = minf(size.x, size.y) * 0.5
	ItemArt.draw(self, size * 0.5, r, chain, tier, get_theme_default_font())
	if ready_mark:
		draw_circle(Vector2(size.x - r * 0.25, r * 0.25), r * 0.22, Ui.GOOD)
