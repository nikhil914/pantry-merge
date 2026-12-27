class_name HomeArt
extends Control
## The crate with a few treats around it, for the home screen.

var bal: MergeBalance
var _t: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(0, 420)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(not Tokens.reduce_motion)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5 + Vector2(0, 30)
	var font: Font = get_theme_default_font()
	draw_circle(c, 200, Color(Ui.col("surface_alt"), 0.9))
	ItemArt.draw_crate(self, c + Vector2(0, 20), 100, false, 1.0 + 0.02 * sin(_t * TAU / 2.4))
	var picks: Array[Vector3] = [Vector3(1, 3, -2.4), Vector3(0, 3, -0.7), Vector3(2, 2, 0.7), Vector3(0, 5, 2.4)]
	for i: int in picks.size():
		var p: Vector3 = picks[i]
		var ch: int = int(p.x)
		if ch >= bal.chains.size():
			continue
		var tier: int = mini(int(p.y), bal.chains[ch].tiers.size() - 1)
		var a: float = p.z - PI * 0.5
		var bob: float = sin(_t * 2.0 + i) * 8.0
		ItemArt.draw(self, c + Vector2(cos(a), sin(a)) * Vector2(250, 170) + Vector2(0, bob), 70, bal.chains[ch], tier, font, false)
