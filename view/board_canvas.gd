class_name BoardCanvas
extends Control
## The merge grid. Drag an item onto another cell, or tap an item and then its target. Tap the crate for a
## new ingredient. Rules change at once; the motion here only presents what already happened.

## kind: spawn, merge, move, swap, pick, drop, crate_empty, board_full, cursor.
signal acted(kind: String, cell: Vector2i)

const DRAG_START: float = 18.0
const MAX_PARTICLES: int = 48
const NO_CELL: Vector2i = Vector2i(-1, -1)


class Anim:
	extends RefCounted
	var from: Vector2
	var t: float = 0.0
	var dur: float = 0.2
	var arc: float = 0.0
	var pop: bool = false


class Ghost:
	extends RefCounted
	var pos: Vector2
	var chain: int
	var tier: int
	var t: float = 0.0
	var dur: float = 0.4


class Particle:
	extends RefCounted
	var pos: Vector2
	var vel: Vector2
	var life: float
	var max_life: float
	var color: Color
	var r: float


var game: MergeGame
## Picked item for tap play, or NO_CELL.
var held: Vector2i = NO_CELL
var cursor: Vector2i = Vector2i(0, 0)
var keyboard_active: bool = false
## Current tip: "crate", "merge" or "", with the cells it points at.
var tip_kind: String = ""
var tip_cells: Array[Vector2i] = []
var _cell: float = 100.0
var _origin: Vector2 = Vector2.ZERO
var _press: Vector2i = NO_CELL
var _press_pos: Vector2 = Vector2.ZERO
var _drag_pos: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _anims: Dictionary = {}
var _ghosts: Array[Ghost] = []
var _particles: Array[Particle] = []
var _rings: Array[Vector3] = []
var _crate_squash: float = 0.0
var _crate_bonk: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	accessibility_name = Strings.BOARD_NAME
	resized.connect(queue_redraw)
	focus_entered.connect(func() -> void:
		accessibility_description = Describe.cell(game.bal, game.board, cursor)
		queue_redraw())
	cursor = game.bal.crate_cell


func cell_center(c: Vector2i) -> Vector2:
	return _origin + (Vector2(c) + Vector2(0.5, 0.5)) * _cell


func cell_size() -> float:
	return _cell


func _cell_at(p: Vector2) -> Vector2i:
	var c: Vector2i = Vector2i(((p - _origin) / _cell).floor())
	return c if game.board.inside(c) else NO_CELL


func _layout() -> void:
	var b: MergeBoard = game.board
	var pad: float = 18.0
	_cell = minf((size.x - pad * 2.0) / b.w, (size.y - pad * 2.0) / b.h)
	_origin = (size - Vector2(b.w, b.h) * _cell) * 0.5


# Input

func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		keyboard_active = false
		if mb.pressed:
			_press = _cell_at(mb.position)
			_press_pos = mb.position
			_drag_pos = mb.position
			_dragging = false
		else:
			_release(mb.position)
		accept_event()
		return
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm != null and _press.x >= 0:
		_drag_pos = mm.position
		if not _dragging and _drag_pos.distance_to(_press_pos) > DRAG_START and game.board.is_item(_press):
			_dragging = true
			held = NO_CELL
			Sfx.play("tap")
		queue_redraw()
		return
	_key_input(event)


func _key_input(event: InputEvent) -> void:
	var dirs: Dictionary = {"ui_left": Vector2i.LEFT, "ui_right": Vector2i.RIGHT, "ui_up": Vector2i.UP, "ui_down": Vector2i.DOWN}
	for action: String in dirs:
		if event.is_action_pressed(action, true):
			var next: Vector2i = cursor + (dirs[action] as Vector2i)
			if game.board.inside(next):
				keyboard_active = true
				cursor = next
				_describe_cursor()
				queue_redraw()
				accept_event()
			return
	if event.is_action_pressed("ui_accept"):
		keyboard_active = true
		tap(cursor)
		accept_event()
	elif event.is_action_pressed("ui_cancel") and held.x >= 0:
		held = NO_CELL
		acted.emit("drop", cursor)
		queue_redraw()
		accept_event()


func _release(pos: Vector2) -> void:
	var target: Vector2i = _cell_at(pos)
	if _dragging and _press.x >= 0:
		if target.x < 0 or target == _press:
			_glide(_press, pos - Vector2(0, _cell * 0.4))
			Sfx.play("swap", 0.8)
			acted.emit("drop", _press)
		else:
			_apply_move(_press, target, pos - Vector2(0, _cell * 0.4))
	elif _press.x >= 0 and _press == target:
		tap(target)
	_press = NO_CELL
	_dragging = false
	queue_redraw()


## A tap, or Enter on the keyboard cursor.
func tap(target: Vector2i) -> void:
	var act: TapInput.Act = TapInput.action(game.board, held, target)
	match act:
		TapInput.Act.CRATE:
			held = NO_CELL
			_tap_crate()
		TapInput.Act.PICK, TapInput.Act.REPICK:
			held = target
			Sfx.play("tap", 1.1)
			acted.emit("pick", target)
		TapInput.Act.DROP:
			held = NO_CELL
			acted.emit("drop", target)
		TapInput.Act.MOVE, TapInput.Act.MERGE:
			var from: Vector2i = held
			held = NO_CELL
			_apply_move(from, target, cell_center(from))
	queue_redraw()


func _apply_move(from: Vector2i, to: Vector2i, release_pos: Vector2) -> void:
	var b: MergeBoard = game.board
	var other_pos: Vector2 = cell_center(to)
	var res: MergeBoard.Move = b.move(from, to)
	match res:
		MergeBoard.Move.MERGED:
			_pop(to)
			Sfx.merge(b.tier_at(to))
			Sfx.feel("merge")
			acted.emit("merge", to)
		MergeBoard.Move.MOVED:
			_glide(to, release_pos)
			Sfx.play("swap")
			acted.emit("move", to)
		MergeBoard.Move.SWAPPED:
			_glide(to, release_pos)
			_glide(from, other_pos)
			Sfx.play("swap")
			acted.emit("swap", to)
		_:
			_glide(from, release_pos)


func _tap_crate() -> void:
	var now: float = Time.get_unix_time_from_system()
	var c: Vector2i = game.tap_crate(now)
	if c.x >= 0:
		_crate_squash = Tokens.dur("base")
		var a: Anim = _glide(c, cell_center(game.bal.crate_cell))
		if a != null:
			a.arc = _cell * 0.5
		Sfx.play("spawn")
		Sfx.feel("spawn")
		acted.emit("spawn", c)
		return
	_crate_bonk = 0.18
	Sfx.play("bonk")
	Sfx.feel("bonk")
	acted.emit("crate_empty" if game.energy <= 0 else "board_full", game.bal.crate_cell)


func _describe_cursor() -> void:
	accessibility_description = Describe.cell(game.bal, game.board, cursor)
	acted.emit("cursor", cursor)


# Presentation

func _glide(c: Vector2i, from: Vector2) -> Anim:
	if Tokens.reduce_motion:
		return null
	var a: Anim = Anim.new()
	a.from = from
	a.dur = Tokens.dur("base")
	_anims[c] = a
	return a


func _pop(c: Vector2i) -> void:
	if Tokens.reduce_motion:
		return
	var a: Anim = Anim.new()
	a.from = cell_center(c)
	a.pop = true
	a.dur = Tokens.dur("slow")
	_anims[c] = a
	_rings.append(Vector3(cell_center(c).x, cell_center(c).y, 0.0))
	var col: Color = game.bal.chains[game.board.chain_at(c)].colour
	burst(cell_center(c), col, 10)


func burst(at: Vector2, col: Color, n: int) -> void:
	if Tokens.reduce_motion:
		return
	for i: int in n:
		if _particles.size() >= MAX_PARTICLES:
			_particles.pop_front()
		var p: Particle = Particle.new()
		var ang: float = TAU * (float(i) + randf() * 0.5) / float(n)
		p.pos = at
		p.vel = Vector2(cos(ang), sin(ang)) * _cell * randf_range(1.6, 3.0)
		p.max_life = randf_range(0.35, 0.6)
		p.life = p.max_life
		p.color = col if i % 3 != 0 else Color("#fff3dc")
		p.r = _cell * randf_range(0.04, 0.07)
		_particles.append(p)


## Call before serving: copies the items on these cells so they can fade out after the rules clear them.
func play_serve(cells: Array[Vector2i]) -> void:
	for c: Vector2i in cells:
		if Tokens.reduce_motion:
			continue
		var g: Ghost = Ghost.new()
		g.pos = cell_center(c)
		g.chain = game.board.chain_at(c)
		g.tier = game.board.tier_at(c)
		g.dur = Tokens.dur("slow")
		_ghosts.append(g)
		burst(g.pos, Color("#f2c14e"), 6)
	if held.x >= 0 and cells.has(held):
		held = NO_CELL
	queue_redraw()


func _busy() -> bool:
	return not (_anims.is_empty() and _ghosts.is_empty() and _particles.is_empty() and _rings.is_empty()) \
		or _crate_squash > 0.0 or _crate_bonk > 0.0 or _dragging or tip_kind != "" or _crate_idle()


func _crate_idle() -> bool:
	return not Tokens.reduce_motion and game.energy >= game.bal.energy_max


func _process(delta: float) -> void:
	_clock += delta
	if not _busy():
		return
	for k: Vector2i in _anims.keys():
		var a: Anim = _anims[k]
		a.t += delta
		if a.t >= a.dur:
			_anims.erase(k)
	for i: int in range(_ghosts.size() - 1, -1, -1):
		_ghosts[i].t += delta
		if _ghosts[i].t >= _ghosts[i].dur:
			_ghosts.remove_at(i)
	for i: int in range(_particles.size() - 1, -1, -1):
		var p: Particle = _particles[i]
		p.life -= delta
		p.vel += Vector2(0, _cell * 6.0) * delta
		p.vel *= 0.94
		p.pos += p.vel * delta
		if p.life <= 0.0:
			_particles.remove_at(i)
	for i: int in range(_rings.size() - 1, -1, -1):
		_rings[i].z += delta
		if _rings[i].z >= Tokens.dur("slow"):
			_rings.remove_at(i)
	_crate_squash = maxf(0.0, _crate_squash - delta)
	_crate_bonk = maxf(0.0, _crate_bonk - delta)
	queue_redraw()


func _draw() -> void:
	_layout()
	var b: MergeBoard = game.board
	var font: Font = get_theme_default_font()
	var frame: Rect2 = Rect2(_origin, Vector2(b.w, b.h) * _cell).grow(14)
	var wood: StyleBoxFlat = Ui.box(Ui.col("board"), Tokens.RADIUS_CARD)
	wood.shadow_color = Color(0, 0, 0, 0.18)
	wood.shadow_size = 10
	wood.shadow_offset = Vector2(0, 6)
	draw_style_box(wood, frame)
	var holding: Vector2i = _press if _dragging else held
	var targets: Array[Vector2i] = TapInput.merge_targets(b, holding)
	var hover: Vector2i = _cell_at(_drag_pos) if _dragging else NO_CELL
	for y: int in b.h:
		for x: int in b.w:
			var c: Vector2i = Vector2i(x, y)
			var r: Rect2 = Rect2(_origin + Vector2(c) * _cell, Vector2(_cell, _cell)).grow(-5)
			var tile: Color = Ui.col("cell") if (x + y) % 2 == 0 else Ui.col("cell_alt")
			draw_style_box(Ui.box(tile, 20), r)
			if targets.has(c):
				var glow: float = 0.55 if Tokens.reduce_motion else 0.45 + 0.2 * sin(_clock * 6.0)
				draw_style_box(_ring(Ui.col("success"), 8, glow), r)
			if c == hover and hover != _press:
				draw_style_box(_ring(Ui.col("success") if b.can_merge(_press, c) else Ui.col("ink"), 6, 0.8), r)
	for y: int in b.h:
		for x: int in b.w:
			var c: Vector2i = Vector2i(x, y)
			if _dragging and c == _press:
				continue
			_draw_cell(c, font)
	for g: Ghost in _ghosts:
		var k: float = g.t / g.dur
		ItemArt.draw(self, g.pos + Vector2(0, -_cell * 0.3 * k), _cell * 0.45 * (1.0 - k), game.bal.chains[g.chain], g.tier, font, false)
	for ring: Vector3 in _rings:
		var k: float = ring.z / Tokens.dur("slow")
		draw_arc(Vector2(ring.x, ring.y), _cell * (0.4 + 0.5 * k), 0.0, TAU, 32, Color(Ui.col("gold"), 1.0 - k), 6.0, true)
	for p: Particle in _particles:
		draw_circle(p.pos, p.r * (p.life / p.max_life + 0.3), Color(p.color, clampf(p.life / p.max_life * 1.5, 0.0, 1.0)))
	if held.x >= 0 and not _dragging:
		draw_style_box(_ring(Ui.col("primary"), 8, 1.0), _cell_rect(held))
	if keyboard_active and has_focus():
		draw_style_box(_ring(Ui.col("ink"), 6, 1.0), _cell_rect(cursor).grow(4))
	if _dragging and _press.x >= 0:
		var lifted: Vector2 = _drag_pos - Vector2(0, _cell * 0.4)
		draw_circle(_drag_pos + Vector2(0, _cell * 0.1), _cell * 0.3, Color(0, 0, 0, 0.15))
		ItemArt.draw(self, lifted, _cell * 0.45 * 1.15, game.bal.chains[b.chain_at(_press)], b.tier_at(_press), font)
	_draw_tip(font)


func _cell_rect(c: Vector2i) -> Rect2:
	return Rect2(_origin + Vector2(c) * _cell, Vector2(_cell, _cell)).grow(-5)


func _ring(col: Color, width: int, alpha: float) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color(col, alpha)
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(20)
	sb.anti_aliasing = true
	return sb


func _draw_cell(c: Vector2i, font: Font) -> void:
	var b: MergeBoard = game.board
	var ch: int = b.chain_at(c)
	var center: Vector2 = cell_center(c)
	var scale_k: float = 1.0
	if _anims.has(c):
		var a: Anim = _anims[c]
		var k: float = clampf(a.t / a.dur, 0.0, 1.0)
		var e: float = 1.0 - pow(1.0 - k, 3.0)
		if a.pop:
			scale_k = 1.0 + 0.3 * sin(PI * k)
		else:
			center = a.from.lerp(center, e) + Vector2(0, -a.arc * sin(PI * k))
	if ch == MergeBoard.CRATE:
		var squash: float = 1.0
		if _crate_squash > 0.0:
			squash = 1.0 - 0.1 * sin(PI * _crate_squash / Tokens.dur("base"))
		elif _crate_idle():
			squash = 1.0 + 0.02 * sin(_clock * TAU / 2.4)
		if _crate_bonk > 0.0:
			center.x += sin(_crate_bonk / 0.18 * TAU * 3.0) * _cell * 0.06
		var empty: bool = game.energy <= 0
		ItemArt.draw_crate(self, center, _cell * 0.4, empty, squash)
		if not empty:
			var bp: Vector2 = center + Vector2(_cell * 0.3, -_cell * 0.3)
			draw_circle(bp, _cell * 0.16, Tokens.INK)
			draw_circle(bp, _cell * 0.13, Ui.col("gold"))
			UiIcons.draw(self, "bolt", bp, _cell * 0.2, Tokens.INK)
	elif ch >= 0:
		var lift: Vector2 = Vector2(0, -_cell * 0.06) if c == held else Vector2.ZERO
		ItemArt.draw(self, center + lift, _cell * 0.45 * scale_k * (1.08 if c == held else 1.0), game.bal.chains[ch], b.tier_at(c), font)


func _draw_tip(_font: Font) -> void:
	if tip_kind == "" or tip_cells.is_empty() or _dragging or held.x >= 0:
		return
	var bob: float = 0.0 if Tokens.reduce_motion else sin(_clock * 4.0) * _cell * 0.08
	if tip_kind == Tips.CRATE:
		var at: Vector2 = cell_center(tip_cells[0]) + Vector2(0, -_cell * 0.85 + bob)
		UiIcons.draw(self, "pointer", at, _cell * 0.5, Ui.col("primary"))
	elif tip_kind == Tips.MERGE and tip_cells.size() >= 2:
		var a: Vector2 = cell_center(tip_cells[0])
		var b: Vector2 = cell_center(tip_cells[1])
		if Tokens.reduce_motion:
			UiIcons.draw(self, "pointer", a + Vector2(0, -_cell * 0.8), _cell * 0.45, Ui.col("primary"))
			UiIcons.draw(self, "pointer", b + Vector2(0, -_cell * 0.8), _cell * 0.45, Ui.col("primary"))
			return
		var k: float = fmod(_clock, 1.8) / 1.8
		var move: float = clampf((k - 0.15) / 0.6, 0.0, 1.0)
		var p: Vector2 = a.lerp(b, 1.0 - pow(1.0 - move, 2.0))
		var alpha: float = clampf(minf(k / 0.1, (1.0 - k) / 0.1), 0.0, 1.0)
		draw_dashed_line(a, b, Color(Ui.col("primary"), 0.6 * alpha), 6.0, 14.0, true, true)
		UiIcons.draw(self, "hand", p, _cell * 0.6, Color(Ui.col("primary"), alpha))
