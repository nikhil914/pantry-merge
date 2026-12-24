extends Node
## Screenshot helper. Args after --: out.png level [steps...]; level -1 = title.
##
## Steps before the game opens:
##   save:key=json     put a value in the save, for example save:theme=2
##   looks:a,b,c,d     wear these looks (shelf, wall, crate, plates), locked or not
## Steps on the board (cells are column,row):
##   mixed | full      a sample board with a ready order, or the same board with no room
##   energy:n          set the energy left
##   pick:x,y          tap a cell
##   drag:x,y>x,y      drag an item over another cell and hold it there; drop lets go
##   serve:n           serve order n
##   waitN             wait N frames
##   x,y               tap a point in window pixels

const DROP_STEP: String = "drop"

var _drag_at: Vector2 = Vector2.ZERO
var _main: Node


func _ready() -> void:
	var root: Window = get_tree().root
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0]
	var level: int = int(args[1])
	var steps: PackedStringArray = args.slice(2)
	var looks: PackedStringArray = PackedStringArray()
	for s: String in steps:
		if s.begins_with("save:"):
			var kv: PackedStringArray = s.substr(5).split("=", true, 1)
			Save.data[kv[0]] = JSON.parse_string(kv[1])
		elif s.begins_with("looks:"):
			looks = s.substr(6).split(",")
	_main = load("res://main.tscn").instantiate()
	root.add_child.call_deferred(_main)
	await _frames(10)
	if level >= 0:
		_main.call("start_game", level)
	if not looks.is_empty():
		_wear(looks)
	await _frames(10)
	for s: String in steps:
		await _step(s)
	await _frames(5)
	root.get_texture().get_image().save_png(out)
	get_tree().quit()


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _step(s: String) -> void:
	if s.begins_with("save:") or s.begins_with("looks:"):
		return
	if s.begins_with("wait"):
		await _frames(int(s.substr(4)))
		return
	var view: PantryView = _main.get("_game") as PantryView
	var board: BoardCanvas = view.get("_board") as BoardCanvas if view != null else null
	if s == "mixed" or s == "full":
		_fill(view, s == "full")
	elif s.begins_with("energy:"):
		view.game.energy = int(s.substr(7))
		view.game.energy_stamp = Time.get_unix_time_from_system()
		view.call("_refresh")
	elif s.begins_with("pick:"):
		board.tap(_cell(s.substr(5)))
	elif s.begins_with("serve:"):
		view.serve(int(s.substr(6)))
	elif s.begins_with("drag:"):
		var ends: PackedStringArray = s.substr(5).split(">")
		var from: Vector2 = board.global_position + board.cell_center(_cell(ends[0]))
		_drag_at = board.global_position + board.cell_center(_cell(ends[1]))
		_button(from, true)
		_move(from.lerp(_drag_at, 0.5))
		await _frames(2)
		_move(_drag_at)
	elif s == DROP_STEP:
		_button(_drag_at, false)
	else:
		var p: PackedStringArray = s.split(",")
		# Window pixels to canvas units.
		var pos: Vector2 = get_viewport().get_screen_transform().affine_inverse() * Vector2(float(p[0]), float(p[1]))
		_button(pos, true)
		_button(pos, false)
		await _frames(5)


func _cell(s: String) -> Vector2i:
	var p: PackedStringArray = s.split(",")
	return Vector2i(int(p[0]), int(p[1]))


func _button(at: Vector2, down: bool) -> void:
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	ev.position = at
	ev.global_position = at
	get_tree().root.push_input(ev, true)


func _move(at: Vector2) -> void:
	var ev: InputEventMouseMotion = InputEventMouseMotion.new()
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	ev.position = at
	ev.global_position = at
	get_tree().root.push_input(ev, true)


func _wear(ids: PackedStringArray) -> void:
	var worn: Dictionary = {}
	for i: int in mini(ids.size(), Collection.SLOTS.size()):
		worn[Collection.SLOTS[i]] = ids[i]
	var palette: Dictionary = Collection.palette(worn, Tokens.dark)
	var view: PantryView = _main.get("_game") as PantryView
	if view != null:
		(view.get("_board") as BoardCanvas).set_quality(Graphics.current(), palette)
		return
	for hero: Node in _main.find_children("*", "HomeHero3D", true, false):
		var fresh: HomeHero3D = HomeHero3D.new()
		fresh.bal = (hero as HomeHero3D).bal
		fresh.compact = (hero as HomeHero3D).compact
		fresh.palette = palette
		var parent: Node = hero.get_parent()
		parent.add_child(fresh)
		parent.move_child(fresh, hero.get_index())
		hero.queue_free()


## Every family and step side by side with a few pairs. Order 1 is ready, 2 half there, 3 waiting.
func _fill(view: PantryView, full: bool) -> void:
	var g: MergeGame = view.game
	var b: MergeBoard = g.board
	g.level = 7
	g.coins = 240
	var kinds: Array[Vector2i] = []
	for ci: int in g.bal.chains.size():
		for t: int in g.bal.chains[ci].tiers.size():
			kinds.append(Vector2i(ci, t))
	var k: int = 0
	for y: int in b.h:
		for x: int in b.w:
			var c: Vector2i = Vector2i(x, y)
			if b.chain_at(c) == MergeBoard.CRATE:
				continue
			b.clear(c)
			if not full and (x * 3 + y * 5) % 7 >= 5:
				continue
			var it: Vector2i = kinds[k % kinds.size()]
			b.put(c, it.x, it.y)
			k += 1
	var asks: Array[Array] = [[Vector2i(0, 4)], [Vector2i(1, 2), Vector2i(2, 1)], [Vector2i(4, 3)]]
	if not full:
		for y: int in b.h:
			for x: int in b.w:
				if b.chain_at(Vector2i(x, y)) == 2 and b.tier_at(Vector2i(x, y)) == 1:
					b.put(Vector2i(x, y), 0, 0)
				if b.chain_at(Vector2i(x, y)) == 4 and b.tier_at(Vector2i(x, y)) == 3:
					b.put(Vector2i(x, y), 1, 0)
	for i: int in mini(asks.size(), g.orders.size()):
		g.orders[i].items.assign(asks[i])
	view.call("_refresh")
