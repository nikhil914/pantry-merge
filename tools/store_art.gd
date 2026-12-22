extends Node
## Draws the launcher icon layers, the store icon and the feature graphic from the game's own clay
## foods, and takes the store screenshots from the running game. Run with tools/store_art.sh.

const STORE: String = "res://docs/store/graphics/"
const JAR: Vector2i = Vector2i(1, 2)
const ORANGE: Color = Color("#e08a3c")
const ORANGE_LIGHT: Color = Color("#f0a85a")
const SHOT_LEVEL: int = 7
## Chain and tier of each cell for the screenshots; "." is empty and "C" the crate.
const SHOT_BOARD: Array[String] = [
	"g5 .  b4 .  d3 .  l3",
	".  g4 .  b5 .  b2 . ",
	"d4 .  n3 .  l4 .  g3",
	".  b3 g2 g2 .  d2 . ",
	"l2 .  n1 .  b2 .  n2",
	"g1 d1 .  l1 b1 g1 . ",
	".  g0 b1 b0 g0 d0 l0",
	"n0 l0 g0 C  b0 d1 . ",
]
const FAMILIES: String = "gbdln"

var _bal: MergeBalance = load("res://data/balance.tres")


class Stage:
	extends MiniStage

	func build(pitch: float, width: float) -> void:
		_build(pitch, width)
		_vp.msaa_3d = Viewport.MSAA_8X

	func add(m: Mesh, at: Vector3, size: float, turn: float = 0.0) -> void:
		var mi: MeshInstance3D = _mesh(m, at)
		mi.scale = Vector3.ONE * size
		mi.rotation.y = turn

	func plank(width: float, depth: float) -> void:
		_plank(width, depth)

	func look_up(y: float) -> void:
		_cam.position += Vector3(0, y, 0)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(STORE + "screenshots")
	await _icons()
	await _feature()
	await _screenshots()
	get_tree().quit()


func _food(at: Vector2i) -> ArrayMesh:
	return FoodMeshes.mesh(_bal.chains[at.x], at.y)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _render(control: Control, size: Vector2i, transparent: bool) -> Image:
	var vp: SubViewport = SubViewport.new()
	vp.size = size
	vp.transparent_bg = transparent
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	control.size = Vector2(size)
	vp.add_child(control)
	add_child(vp)
	await _frames(6)
	var img: Image = vp.get_texture().get_image()
	vp.queue_free()
	return img


func _ground(size: Vector2) -> TextureRect:
	var g: Gradient = Gradient.new()
	g.set_color(0, ORANGE_LIGHT)
	g.set_color(1, ORANGE)
	var t: GradientTexture2D = GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.42)
	t.fill_to = Vector2(1.05, 1.0)
	t.width = int(size.x)
	t.height = int(size.y)
	var r: TextureRect = TextureRect.new()
	r.texture = t
	r.size = size
	return r


## The jam jar, share of the picture's width it fills.
func _jar(size: Vector2, share: float) -> Stage:
	var s: Stage = Stage.new()
	s.size = size
	s.ready.connect(func() -> void:
		s.build(24.0, 0.62 / share)
		s.add(_food(JAR), Vector3(0, 0, 0), 1.0, 0.0)
		s.look_up(0.185))
	return s


func _icons() -> void:
	var layer: Vector2i = Vector2i(432, 432)
	(await _render(_ground(Vector2(layer)), layer, false)).save_png("res://icon/background.png")
	(await _render(_jar(Vector2(layer), 0.5), layer, true)).save_png("res://icon/foreground.png")
	var mono: Control = Control.new()
	mono.draw.connect(_draw_mono.bind(mono))
	(await _render(mono, layer, true)).save_png("res://icon/monochrome.png")
	var full: Vector2i = Vector2i(512, 512)
	var c: Control = Control.new()
	c.add_child(_ground(Vector2(full)))
	c.add_child(_jar(Vector2(full), 0.72))
	var icon: Image = await _render(c, full, false)
	icon.convert(Image.FORMAT_RGBA8)
	icon.save_png(STORE + "icon_512.png")
	icon.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	icon.save_png("res://icon/icon_192.png")


## The jar as one flat shape for Android's themed icons: lid, jar and a frill left clear.
func _draw_mono(c: Control) -> void:
	var mid: float = c.size.x * 0.5
	var lid: StyleBoxFlat = Ui.box(Color.WHITE, 26)
	c.draw_style_box(lid, Rect2(mid - 88.0, 112.0, 176.0, 56.0))
	var top: PackedVector2Array = PackedVector2Array([Vector2(mid - 104.0, 180.0), Vector2(mid + 104.0, 180.0)])
	var bottom: PackedVector2Array = PackedVector2Array()
	for i: int in 9:
		var x: float = lerpf(-104.0, 104.0, float(i) / 8.0)
		var y: float = 236.0 if i % 2 == 0 else 252.0
		top.append(Vector2(mid - x, y))
		bottom.append(Vector2(mid + x, y + 16.0))
	c.draw_colored_polygon(top, Color.WHITE)
	bottom.append_array(PackedVector2Array([Vector2(mid + 104.0, 288.0), Vector2(mid + 72.0, 320.0), Vector2(mid - 72.0, 320.0), Vector2(mid - 104.0, 288.0)]))
	c.draw_colored_polygon(bottom, Color.WHITE)


func _feature() -> void:
	var size: Vector2i = Vector2i(1024, 500)
	var c: Control = Control.new()
	c.add_child(_ground(Vector2(size)))
	var s: Stage = Stage.new()
	s.size = Vector2(size)
	s.ready.connect(func() -> void:
		s.build(24.0, 7.4)
		s.plank(6.6, 1.3)
		var row: Array[Vector2i] = [Vector2i(0, 4), Vector2i(1, 2), Vector2i(0, 5), Vector2i(1, 4), Vector2i(2, 4), Vector2i(4, 4)]
		for i: int in row.size():
			s.add(_food(row[i]), Vector3((float(i) - 2.5) * 1.06, 0, 0), 1.25)
		s.look_up(0.85))
	c.add_child(s)
	for line: Array in [["Pantry Merge", 104, 50.0], ["Merge, bake and serve", 42, 178.0]]:
		var l: Label = Label.new()
		var f: FontVariation = FontVariation.new()
		f.base_font = load("res://kit/Fredoka.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
		l.add_theme_font_override("font", f)
		l.add_theme_font_size_override("font_size", int(line[1]))
		l.add_theme_color_override("font_color", Tokens.INK)
		l.text = str(line[0])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, float(line[2]))
		l.size = Vector2(size.x, 0)
		c.add_child(l)
	var img: Image = await _render(c, size, false)
	img.convert(Image.FORMAT_RGB8)
	img.save_png(STORE + "feature_graphic.png")


func _pantry(now: float) -> Dictionary:
	var g: MergeGame = MergeGame.new(_bal)
	g.start(now)
	g.level = SHOT_LEVEL
	g.xp = int(g.xp_needed() * 0.6)
	g.coins = 214
	g.energy = 23
	g.energy_stamp = now
	for y: int in SHOT_BOARD.size():
		var cells: PackedStringArray = SHOT_BOARD[y].split(" ", false)
		for x: int in cells.size():
			var c: Vector2i = Vector2i(x, y)
			match cells[x]:
				".":
					g.board.clear(c)
				"C":
					g.board.put(c, MergeBoard.CRATE, 0)
				_:
					g.board.put(c, FAMILIES.find(cells[x][0]), int(cells[x][1]))
	var asks: Array = [[Vector2i(0, 4), Vector2i(1, 3)], [Vector2i(2, 4)], [Vector2i(4, 4)]]
	for i: int in asks.size():
		var o: MergeGame.Order = MergeGame.Order.new()
		o.created = now - 40.0 * float(i)
		for it: Vector2i in asks[i]:
			o.items.append(it)
			o.coins += _bal.coin_base * (1 << it.y)
			o.xp += _bal.xp_base * (it.y + 1)
		g.orders[i] = o
	return g.to_dict()


func _screenshots() -> void:
	var now: float = Time.get_unix_time_from_system()
	var found: Array = []
	for ci: int in _bal.chains.size():
		for t: int in _bal.chains[ci].tiers.size():
			if ci < 2 or t < 4:
				found.append(Discovery.key(ci, t))
	var today: int = DayKey.day_number(DayKey.today())
	Save.data.merge({
		"pantry": _pantry(now), "discovered": found, "tips": ["crate", "merge", "serve"],
		"graphics": Graphics.SET_HIGH, "theme": 1, "reduce_motion": false,
		"stats": {"merges": 312, "served": 64, "fresh": 27, "two": 12, "taps": 420, "tops": 3, "coins": 980, "chains": [120, 96, 60, 26, 10], "day": DayKey.today(), "today": 4, "best_day": 11, "fastest": 38.0, "days": 9, "last": DayKey.today(), "specials": 4},
		"streak": {"current": 4, "best": 6, "total": 9, "freezes": 2, "last": today - 1, "refill": 3, "note": 0},
		"looks": {"shelf": "oak", "wall": "sage", "crate": "red", "plates": "blue"},
	}, true)
	var steps: Array[Array] = [
		["01_board", "start_game", 1], ["02_today", "today", 1], ["03_recipes", "show_book", 1],
		["04_home", "show_title", 1], ["05_achievements", "show_trophies", 1], ["06_dark", "start_game", 2],
	]
	for step: Array in steps:
		Save.data["theme"] = int(step[2])
		Save.data["pantry"] = _pantry(now)
		var main: Node = load("res://main.tscn").instantiate()
		get_tree().root.add_child(main)
		await _frames(4)
		match str(step[1]):
			"start_game":
				main.call("start_game", 0)
			"today":
				main.call("start_game", 0)
				await _frames(10)
				(main.get("_game") as PantryView).show_today()
			_:
				main.call(str(step[1]))
		# Long enough for sheets to fade in and the home crate to settle.
		await get_tree().create_timer(1.2).timeout
		var img: Image = get_tree().root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png(STORE + "screenshots/%s.png" % step[0])
		main.queue_free()
		await _frames(2)
