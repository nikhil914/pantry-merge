class_name PantryStage2D
extends PantryStage
## The flat board from 1.1.0: drawn shapes on a wooden tray. Shown with Graphics set to Simple board.

const MAX_PARTICLES: int = 48


class Particle:
	extends RefCounted
	var pos: Vector2
	var vel: Vector2
	var life: float
	var max_life: float
	var color: Color
	var r: float


var _cell: float = 100.0
var _origin: Vector2 = Vector2.ZERO
var _particles: Array[Particle] = []


func _ready() -> void:
	resized.connect(queue_redraw)


func _layout() -> void:
	var b: MergeBoard = game.board
	var pad: float = 18.0
	_cell = minf((size.x - pad * 2.0) / b.w, (size.y - pad * 2.0) / b.h)
	_origin = (size - Vector2(b.w, b.h) * _cell) * 0.5


func cell_rect(c: Vector2i) -> Rect2:
	_layout()
	return Rect2(_origin + Vector2(c) * _cell, Vector2(_cell, _cell)).grow(-5)


func cell_at(pos: Vector2) -> Vector2i:
	_layout()
	var c: Vector2i = Vector2i(((pos - _origin) / _cell).floor())
	return c if game.board.inside(c) else NO_CELL


func board_point(pos: Vector2) -> Vector2:
	_layout()
	return (pos - _origin) / _cell


func screen_point(p: Vector2) -> Vector2:
	return _origin + p * _cell


func cell_px() -> float:
	_layout()
	return _cell


func burst(at: Vector2, chain: int, n: int) -> void:
	if Tokens.reduce_motion:
		return
	var col: Color = Color("#f2c14e") if chain < 0 else game.bal.chains[chain].colour
	for i: int in n:
		if _particles.size() >= MAX_PARTICLES:
			_particles.pop_front()
		var p: Particle = Particle.new()
		var ang: float = TAU * (float(i) + randf() * 0.5) / float(n)
		p.pos = at
		p.vel = Vector2(cos(ang), sin(ang)) * randf_range(1.6, 3.0)
		p.max_life = randf_range(0.35, 0.6)
		p.life = p.max_life
		p.color = col if i % 3 != 0 else Color("#fff3dc")
		p.r = randf_range(0.04, 0.07)
		_particles.append(p)


func is_busy() -> bool:
	return super() or not _particles.is_empty()


func advance(delta: float) -> void:
	super(delta)
	for i: int in range(_particles.size() - 1, -1, -1):
		var p: Particle = _particles[i]
		p.life -= delta
		p.vel += Vector2(0, 6.0) * delta
		p.vel *= 0.94
		p.pos += p.vel * delta
		if p.life <= 0.0:
			_particles.remove_at(i)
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
	var targets: Array[Vector2i] = merge_targets()
	var hover: Vector2i = hover_cell()
	for y: int in b.h:
		for x: int in b.w:
			var c: Vector2i = Vector2i(x, y)
			var r: Rect2 = cell_rect(c)
			var tile: Color = Ui.col("cell") if (x + y) % 2 == 0 else Ui.col("cell_alt")
			draw_style_box(Ui.box(tile, 20), r)
			if targets.has(c):
				var glow: float = 0.55 if Tokens.reduce_motion else 0.45 + 0.2 * sin(clock * 6.0)
				draw_style_box(_ring(Ui.col("success"), 8, glow), r)
			if c == hover and hover != board.press:
				draw_style_box(_ring(Ui.col("success") if b.can_merge(board.press, c) else Ui.col("ink"), 6, 0.8), r)
	for y: int in b.h:
		for x: int in b.w:
			var c: Vector2i = Vector2i(x, y)
			if board.dragging and c == board.press:
				continue
			_draw_cell(c, font)
	for g: Ghost in ghosts:
		var k: float = g.t / g.dur
		ItemArt.draw(self, screen_point(g.pos) + Vector2(0, -_cell * 0.3 * k), _cell * 0.45 * (1.0 - k), game.bal.chains[g.chain], g.tier, font, false)
	for ring: Vector3 in rings:
		var k: float = ring.z / Tokens.dur("slow")
		draw_arc(screen_point(Vector2(ring.x, ring.y)), _cell * (0.4 + 0.5 * k), 0.0, TAU, 32, Color(Ui.col("gold"), 1.0 - k), 6.0, true)
	for p: Particle in _particles:
		draw_circle(screen_point(p.pos), p.r * _cell * (p.life / p.max_life + 0.3), Color(p.color, clampf(p.life / p.max_life * 1.5, 0.0, 1.0)))
	if board.held.x >= 0 and not board.dragging:
		draw_style_box(_ring(Ui.col("primary"), 8, 1.0), cell_rect(board.held))
	if board.keyboard_active and board.has_focus():
		draw_style_box(_ring(Ui.col("ink"), 6, 1.0), cell_rect(board.cursor).grow(4))
	if board.dragging and board.press.x >= 0:
		var lifted: Vector2 = board.drag_pos - Vector2(0, _cell * 0.4)
		draw_circle(board.drag_pos + Vector2(0, _cell * 0.1), _cell * 0.3, Color(0, 0, 0, 0.15))
		ItemArt.draw(self, lifted, _cell * 0.45 * 1.15, game.bal.chains[b.chain_at(board.press)], b.tier_at(board.press), font)
	_draw_tip()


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
	var pose: Dictionary = item_pose(c)
	var center: Vector2 = screen_point(pose["pos"]) + Vector2(0, -float(pose["lift"]) * _cell)
	var scale_k: float = float(pose["scale"])
	if ch == MergeBoard.CRATE:
		center.x += crate_shake() * _cell
		var empty: bool = game.energy <= 0
		ItemArt.draw_crate(self, center, _cell * 0.4, empty, crate_squash_k())
		if not empty:
			var bp: Vector2 = center + Vector2(_cell * 0.3, -_cell * 0.3)
			draw_circle(bp, _cell * 0.16, Tokens.INK)
			draw_circle(bp, _cell * 0.13, Ui.col("gold"))
			UiIcons.draw(self, "bolt", bp, _cell * 0.2, Tokens.INK)
	elif ch >= 0:
		var lift: Vector2 = Vector2(0, -_cell * 0.06) if c == board.held else Vector2.ZERO
		ItemArt.draw(self, center + lift, _cell * 0.45 * scale_k * (1.08 if c == board.held else 1.0), game.bal.chains[ch], b.tier_at(c), font)


func _draw_tip() -> void:
	if board.tip_kind == "" or board.tip_cells.is_empty() or board.dragging or board.held.x >= 0:
		return
	var bob: float = 0.0 if Tokens.reduce_motion else sin(clock * 4.0) * _cell * 0.08
	if board.tip_kind == Tips.CRATE:
		var at: Vector2 = cell_center(board.tip_cells[0]) + Vector2(0, -_cell * 0.85 + bob)
		UiIcons.draw(self, "pointer", at, _cell * 0.5, Ui.col("primary"))
	elif board.tip_kind == Tips.MERGE and board.tip_cells.size() >= 2:
		var a: Vector2 = cell_center(board.tip_cells[0])
		var b: Vector2 = cell_center(board.tip_cells[1])
		if Tokens.reduce_motion:
			UiIcons.draw(self, "pointer", a + Vector2(0, -_cell * 0.8), _cell * 0.45, Ui.col("primary"))
			UiIcons.draw(self, "pointer", b + Vector2(0, -_cell * 0.8), _cell * 0.45, Ui.col("primary"))
			return
		var k: float = fmod(clock, 1.8) / 1.8
		var move: float = clampf((k - 0.15) / 0.6, 0.0, 1.0)
		var p: Vector2 = a.lerp(b, 1.0 - pow(1.0 - move, 2.0))
		var alpha: float = clampf(minf(k / 0.1, (1.0 - k) / 0.1), 0.0, 1.0)
		draw_dashed_line(a, b, Color(Ui.col("primary"), 0.6 * alpha), 6.0, 14.0, true, true)
		UiIcons.draw(self, "hand", p, _cell * 0.6, Color(Ui.col("primary"), alpha))
