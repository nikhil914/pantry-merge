extends SceneTree
## Renders every item, normal and as a silhouette, to a PNG for review.
## Run: xvfb-run godot --path apps/pantry_merge --rendering-driver opengl3 -s res://tools/item_sheet.gd -- out.png

const CELL: float = 150.0


class Sheet:
	extends Control
	var bal: MergeBalance

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Tokens.col("bg"))
		var font: Font = load("res://kit/Fredoka.ttf")
		for row: int in bal.chains.size():
			var ch: MergeChain = bal.chains[row]
			for t: int in ch.tiers.size():
				for sil: int in 2:
					var c: Vector2 = Vector2(CELL * (t + 0.5) + sil * CELL * 6.2, CELL * (row + 0.5))
					draw_rect(Rect2(c - Vector2(CELL, CELL) * 0.46, Vector2(CELL, CELL) * 0.92), Tokens.col("cell"))
					ItemArt.silhouette = Tokens.INK if sil == 1 else Color(0, 0, 0, 0)
					ItemArt.draw(self, c, CELL * 0.4, ch, t, font, sil == 0)
		ItemArt.silhouette = Color(0, 0, 0, 0)


func _initialize() -> void:
	var sheet: Sheet = Sheet.new()
	sheet.bal = load("res://data/balance.tres")
	sheet.size = Vector2(CELL * 12.4, CELL * 5)
	root.size = Vector2i(sheet.size)
	root.add_child(sheet)
	for i: int in 4:
		await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://items.png"
	root.get_texture().get_image().save_png(out)
	quit()
