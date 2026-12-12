class_name BoardCanvas
extends Control
## The merge grid. Press and drag to move items; tap the crate for a new item.

signal changed(cell: Vector2i)

const DRAG_START: float = 18.0

var game: MergeGame
var selected: Vector2i = Vector2i(-1, -1)
var _cell: float = 100.0
var _origin: Vector2 = Vector2.ZERO
var _press: Vector2i = Vector2i(-1, -1)
var _press_pos: Vector2 = Vector2.ZERO
var _drag_pos: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _pulse: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)


func _cell_at(p: Vector2) -> Vector2i:
	var c: Vector2i = Vector2i(((p - _origin) / _cell).floor())
	return c if game.board.inside(c) else Vector2i(-1, -1)


func _gui_input(event: InputEvent) -> void:
	var now: float = Time.get_unix_time_from_system()
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb: InputEventMouseButton = event
		if mb.pressed:
			_press = _cell_at(mb.position)
			_press_pos = mb.position
			_drag_pos = mb.position
			_dragging = false
		else:
			var target: Vector2i = _cell_at(mb.position)
			if _dragging and _press.x >= 0 and target.x >= 0:
				var res: MergeBoard.Move = game.board.move(_press, target)
				if res == MergeBoard.Move.MERGED:
					Sfx.play("good")
					Sfx.buzz()
					_pulse[target] = 0.35
				elif res != MergeBoard.Move.NONE:
					Sfx.play("tap")
				selected = target
				changed.emit(target)
			elif not _dragging and _press.x >= 0 and _press == target:
				if game.board.chain_at(target) == MergeBoard.CRATE:
					var c: Vector2i = game.tap_crate(now)
					if c.x >= 0:
						Sfx.play("tap")
						_pulse[c] = 0.3
					else:
						Sfx.play("bad")
				selected = target
				changed.emit(target)
			_press = Vector2i(-1, -1)
			_dragging = false
			queue_redraw()
	elif event is InputEventMouseMotion and _press.x >= 0:
		_drag_pos = (event as InputEventMouseMotion).position
		if not _dragging and _drag_pos.distance_to(_press_pos) > DRAG_START and not game.board.is_empty(_press):
			_dragging = true
		queue_redraw()


func _process(delta: float) -> void:
	if _pulse.is_empty():
		return
	for k: Vector2i in _pulse.keys():
		_pulse[k] = float(_pulse[k]) - delta
		if float(_pulse[k]) <= 0.0:
			_pulse.erase(k)
	queue_redraw()


func _draw() -> void:
	var b: MergeBoard = game.board
	_cell = minf(size.x / b.w, size.y / b.h)
	_origin = (size - Vector2(b.w, b.h) * _cell) * 0.5
	var font: Font = get_theme_default_font()
	draw_style_box(Ui.box(Ui.PANEL, 30), Rect2(_origin, Vector2(b.w, b.h) * _cell).grow(12))
	for y: int in b.h:
		for x: int in b.w:
			var c: Vector2i = Vector2i(x, y)
			var r: Rect2 = Rect2(_origin + Vector2(c) * _cell, Vector2(_cell, _cell)).grow(-5)
			var tile: Color = Ui.PANEL_HI if (x + y) % 2 == 0 else Ui.PANEL_HI.darkened(0.12)
			if c == selected:
				tile = tile.lightened(0.15)
			if _dragging and _press.x >= 0 and c == _cell_at(_drag_pos) and b.can_merge(_press, c):
				tile = Ui.GOOD.darkened(0.3)
			draw_style_box(Ui.box(tile, 16), r)
			if _dragging and c == _press:
				continue
			_draw_cell(c, r.get_center(), font)
	if _dragging and _press.x >= 0:
		_draw_cell(_press, _drag_pos + Vector2(0, -_cell * 0.4), font, 1.15)


func _draw_cell(c: Vector2i, center: Vector2, font: Font, grow: float = 1.0) -> void:
	var b: MergeBoard = game.board
	var ch: int = b.chain_at(c)
	var s: float = 1.0 + float(_pulse.get(c, 0.0))
	if ch == MergeBoard.CRATE:
		var half: float = _cell * 0.4 * grow
		var r: Rect2 = Rect2(center - Vector2(half, half), Vector2(half, half) * 2.0)
		draw_style_box(Ui.box(Color("#8d5a34"), 14), r)
		draw_rect(r.grow(-half * 0.25), Color("#b07a4a"))
		draw_line(r.position + Vector2(half * 0.25, half * 0.25), r.end - Vector2(half * 0.25, half * 0.25), Color("#8d5a34"), 8)
		draw_string(font, Vector2(r.position.x - 20, r.end.y + 2), "%d" % game.energy, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x + 40, Ui.FONT_SMALL - 8, Ui.GOLD)
	elif ch >= 0:
		ItemArt.draw(self, center, _cell * 0.45 * grow * s, game.bal.chains[ch], b.tier_at(c), font)
