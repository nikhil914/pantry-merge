class_name ItemIcon
extends Control
## One item drawn at any size. A check badge marks an item that is already on the board.

var chain: MergeChain
var tier: int = 0
var ready_mark: bool = false
## Draws the item as a flat shape, for recipe book entries not made yet.
var hidden_item: bool = false
var badge: bool = true


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var r: float = minf(size.x, size.y) * 0.5
	if hidden_item:
		ItemArt.silhouette = Color(Tokens.col("muted"), 0.45)
	ItemArt.draw(self, size * 0.5, r * 0.92, chain, tier, get_theme_default_font(), badge and not hidden_item)
	ItemArt.silhouette = Color(0, 0, 0, 0)
	if ready_mark:
		var at: Vector2 = Vector2(size.x - r * 0.28, r * 0.28)
		draw_circle(at, r * 0.26, Tokens.INK)
		draw_circle(at, r * 0.22, Tokens.col("success"))
		UiIcons.draw(self, "check", at, r * 0.3, Tokens.col("on_success"))
