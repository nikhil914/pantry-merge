class_name PantryStage
extends Control
## The board as BoardCanvas sees it: where cells are on screen, and the motion of items, the crate
## and serves. PantryStage2D and PantryStage3D draw it.
##
## BoardCanvas owns input, the held item and tips. It tells the stage what just happened (the rules
## have already changed) and asks it where cells are and whether anything is still moving.
## Positions in the timelines are in board units: the centre of cell c is Vector2(c) + (0.5, 0.5).

const NO_CELL: Vector2i = Vector2i(-1, -1)
const BONK_TIME: float = 0.3
## How long the crate's cell stays tinted after a tap that gave nothing.
const REFUSE_TIME: float = 0.5
const GLOW_TIME: float = 0.6
const SPOT_TIME: float = 1.0
## Share of a throw spent in the air; the rest is the landing.
const AIR: float = 0.76
const LIFT_TIME: float = 0.1
## How far a dragged item leans toward a cell it can merge into.
const MAGNET: float = 0.55


class Anim:
	extends RefCounted
	var from: Vector2
	var t: float = 0.0
	var dur: float = 0.2
	## Height of the hop, in board units.
	var arc: float = 0.0
	var pop: bool = false
	## Thrown from the crate: puffs once when it lands.
	var thrown: bool = false
	var landed: bool = false
	## Set when another item flew into this one to merge: where it came from.
	var merge_from: Vector2 = Vector2(-99, -99)


class Ghost:
	extends RefCounted
	var pos: Vector2
	var chain: int
	var tier: int
	var t: float = 0.0
	var dur: float = 0.4
	## Order slot the item is served to, for the flight.
	var slot: int = -1


var board: BoardCanvas
var game: MergeGame
var fx: EffectsClock
var anims: Dictionary = {}
var ghosts: Array[Ghost] = []
## x, y in board units, z elapsed seconds.
var rings: Array[Vector3] = []
var crate_squash: float = 0.0
var crate_bonk: float = 0.0
var crate_glow: float = 0.0
var crate_refused: float = 0.0
## Cells that just changed with reduce motion on, and the seconds left of their fade.
var fades: Dictionary = {}
## Cell in the spotlight of fx, for an item made for the first time.
var spot_cell: Vector2i = NO_CELL
## 0 to 1 as a dragged item leaves the board, and as it is pulled toward a match.
var lift_k: float = 0.0
var snap_k: float = 0.0
var motion: Dictionary = {}
var _hover: Vector2i = NO_CELL
var _hover_from: Vector2 = Vector2.INF
## Scatter only. The rules have their own generator, which effects must never touch.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var clock: float = 0.0


func _init(owner_board: BoardCanvas) -> void:
	board = owner_board
	game = owner_board.game
	fx = owner_board.fx
	motion = Graphics.params(owner_board.quality)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


# Placing the board on screen

## Screen rectangle over a cell, in the board's local coordinates.
func cell_rect(_c: Vector2i) -> Rect2:
	return Rect2()


## The cell under a point, or NO_CELL.
func cell_at(_pos: Vector2) -> Vector2i:
	return NO_CELL


## Board units under a point on screen, on the floor of the shelf.
func board_point(_pos: Vector2) -> Vector2:
	return Vector2.ZERO


## Screen point of a position in board units.
func screen_point(_p: Vector2) -> Vector2:
	return Vector2.ZERO


## Board units under the item the player is dragging, which floats a little above the finger.
func lifted_point(pos: Vector2) -> Vector2:
	return board_point(pos) - Vector2(0, 0.4)


func cell_center(c: Vector2i) -> Vector2:
	return cell_rect(c).get_center()


## Roughly how many pixels one cell spans on screen.
func cell_px() -> float:
	return 100.0


static func center_of(c: Vector2i) -> Vector2:
	return Vector2(c) + Vector2(0.5, 0.5)


## Asks for the board to be drawn again, for example after the held item or the focus changed.
func refresh() -> void:
	queue_redraw()


# What happened

func glide(c: Vector2i, from: Vector2, arc: float = 0.0) -> Anim:
	if Tokens.reduce_motion:
		return null
	var a: Anim = Anim.new()
	a.from = from
	a.arc = arc
	a.dur = Tokens.dur("base")
	anims[c] = a
	return a


func on_spawn(c: Vector2i) -> void:
	if Tokens.reduce_motion:
		flash(c)
		return
	crate_squash = Tokens.dur("slow")
	var a: Anim = glide(c, center_of(game.bal.crate_cell), float(motion["hop"]))
	a.thrown = true
	a.dur = Tokens.dur("base") * (1.7 if a.arc > 0.0 else 1.0)


## A short fade over a cell, in place of movement.
func flash(c: Vector2i) -> void:
	fades[c] = Tokens.FADE


## An item made for the first time: a spotlight and a gold burst once it has arrived.
func on_discovery(c: Vector2i) -> void:
	spot_cell = c
	fx.celebrate(SPOT_TIME)
	burst(center_of(c), -1, 16)


func on_move(to: Vector2i, from_pos: Vector2) -> void:
	glide(to, from_pos)


func on_swap(to: Vector2i, from: Vector2i, release_pos: Vector2) -> void:
	glide(to, release_pos)
	glide(from, center_of(to))


func on_merge(c: Vector2i, from_pos: Vector2) -> void:
	if Tokens.reduce_motion:
		flash(c)
		return
	var a: Anim = Anim.new()
	a.from = center_of(c)
	a.pop = true
	a.dur = Tokens.dur("slow")
	a.merge_from = from_pos
	anims[c] = a
	rings.append(Vector3(a.from.x, a.from.y, 0.0))
	burst(a.from, game.board.chain_at(c), 10)


## Puts an item that the board let go of back where it was.
func on_drop(c: Vector2i, from_pos: Vector2) -> void:
	glide(c, from_pos)


func on_bonk() -> void:
	crate_refused = REFUSE_TIME
	if not Tokens.reduce_motion:
		crate_bonk = BONK_TIME


func on_energy() -> void:
	if not Tokens.reduce_motion:
		crate_glow = GLOW_TIME


## Call before serving: copies the items on these cells so they can leave after the rules clear them.
func on_serve(cells: Array[Vector2i], slot: int) -> void:
	for c: Vector2i in cells:
		if Tokens.reduce_motion:
			flash(c)
			continue
		var g: Ghost = Ghost.new()
		g.pos = center_of(c)
		g.chain = game.board.chain_at(c)
		g.tier = game.board.tier_at(c)
		g.dur = Tokens.dur("slow") * 1.25
		g.slot = slot
		ghosts.append(g)
		burst(g.pos, -1, 6)


## Particles at a point in board units. chain -1 is the gold serve sparkle.
func burst(_at: Vector2, _chain: int, _n: int) -> void:
	pass


## A thrown item touched down.
func on_land(_c: Vector2i) -> void:
	pass


# Each frame

func is_busy() -> bool:
	return not (anims.is_empty() and ghosts.is_empty() and rings.is_empty()) \
		or crate_squash > 0.0 or crate_bonk > 0.0 or crate_glow > 0.0 or crate_refused > 0.0 \
		or not fades.is_empty() or fx.spotlight() > 0.0 or board.dragging or board.tip_kind != "" or crate_idle()


func crate_idle() -> bool:
	return not Tokens.reduce_motion and game.energy >= game.bal.energy_max


## Advances the timelines by delta seconds of effect time.
func advance(delta: float) -> void:
	clock += delta
	for k: Vector2i in anims.keys():
		var a: Anim = anims[k]
		a.t += delta
		if a.thrown and not a.landed and a.t >= a.dur * AIR:
			a.landed = true
			on_land(k)
		if a.t >= a.dur:
			anims.erase(k)
	for k: Vector2i in fades.keys():
		fades[k] = float(fades[k]) - delta
		if float(fades[k]) <= 0.0:
			fades.erase(k)
	for i: int in range(ghosts.size() - 1, -1, -1):
		ghosts[i].t += delta
		if ghosts[i].t >= ghosts[i].dur:
			ghosts.remove_at(i)
	for i: int in range(rings.size() - 1, -1, -1):
		rings[i].z += delta
		if rings[i].z >= Tokens.dur("slow"):
			rings.remove_at(i)
	crate_squash = maxf(0.0, crate_squash - delta)
	crate_bonk = maxf(0.0, crate_bonk - delta)
	crate_glow = maxf(0.0, crate_glow - delta)
	crate_refused = maxf(0.0, crate_refused - delta)
	var still: bool = Tokens.reduce_motion
	lift_k = 0.0 if not board.dragging else (1.0 if still else minf(1.0, lift_k + delta / LIFT_TIME))
	var pull: float = 1.0 if snapping() and not still else 0.0
	snap_k = move_toward(snap_k, pull, delta / LIFT_TIME)


## Where an item stands now, in board units, with its scale. Reads the glide and pop timelines.
func item_pose(c: Vector2i) -> Dictionary:
	var at: Vector2 = center_of(c)
	var lift: float = 0.0
	var scale_k: float = 1.0
	var squash: float = 1.0
	if anims.has(c):
		var a: Anim = anims[c]
		var bounce: float = float(motion["squash"])
		var k: float = clampf(a.t / a.dur, 0.0, 1.0)
		if a.pop:
			scale_k = lerpf(0.6, 1.0, EffectsClock.pop(k))
		elif a.arc > 0.0:
			var air: float = minf(1.0, k / AIR)
			at = a.from.lerp(at, air)
			lift = a.arc * EffectsClock.hop(air)
			scale_k = lerpf(0.7, 1.0, minf(1.0, air * 2.0))
			squash = 1.0 + 0.12 * bounce * absf(1.0 - 2.0 * air) if air < 1.0 else EffectsClock.squash((k - AIR) / (1.0 - AIR), 0.26 * bounce)
		else:
			at = a.from.lerp(at, 1.0 - pow(1.0 - k, 3.0))
			if k > 0.8:
				squash = 1.0 - 0.12 * bounce * sin(PI * (k - 0.8) / 0.2)
	return {"pos": at, "lift": lift, "scale": scale_k, "squash": squash}


## Squash of the crate: dips when tapped, a slow breath when full, 1 otherwise.
func crate_squash_k() -> float:
	if crate_squash > 0.0:
		return EffectsClock.squash(1.0 - crate_squash / Tokens.dur("slow"), 0.24 * float(motion["squash"]))
	if crate_idle():
		return 1.0 + 0.02 * sin(clock * TAU / 2.4)
	return 1.0


## Small shudder of the crate when it has nothing to give, in board units. It dies away by itself.
func crate_shake() -> float:
	if crate_bonk <= 0.0:
		return 0.0
	var k: float = crate_bonk / BONK_TIME
	return sin(k * TAU * 2.5) * 0.035 * k


## True when a tap on the crate would give an item.
func crate_ready() -> bool:
	return game.energy > 0 and not crate_blocked()


## True when there is no free cell for a new item.
func crate_blocked() -> bool:
	return game.board.nearest_empty(game.bal.crate_cell).x < 0


## True while the dragged item is over a cell it can merge into.
func snapping() -> bool:
	return board.dragging and game.board.can_merge(board.press, hover_cell())


## Board units under the dragged item, pulled toward a match it hovers over.
func drag_point() -> Vector2:
	var p: Vector2 = lifted_point(board.drag_pos)
	return p.lerp(center_of(hover_cell()), MAGNET * snap_k) if snapping() else p


## Strength of the glow on cells that take the held item, steady with reduce motion on.
func target_pulse() -> float:
	return 0.8 if Tokens.reduce_motion else 0.75 + 0.25 * sin(clock * 6.0)


## 1 to 0 over the fade of a cell that changed with reduce motion on.
func fade_k(c: Vector2i) -> float:
	return clampf(float(fades.get(c, 0.0)) / Tokens.FADE, 0.0, 1.0)


## Items the player is holding or dragging, and the cells that can take them.
func held_cell() -> Vector2i:
	return board.press if board.dragging else board.held


func merge_targets() -> Array[Vector2i]:
	return TapInput.merge_targets(game.board, held_cell())


## Cell under the finger while dragging. Asked for several times a frame, so it is kept until the finger moves.
func hover_cell() -> Vector2i:
	if not board.dragging:
		_hover_from = Vector2.INF
		return NO_CELL
	if _hover_from != board.drag_pos:
		_hover_from = board.drag_pos
		_hover = cell_at(board.drag_pos)
	return _hover


## Mark on the crate: a gold bolt when a tap gives an item, a grey zero without energy, and an
## exclamation mark when the board has no room.
func draw_crate_mark(ci: CanvasItem, at: Vector2, r: float, font: Font) -> void:
	ci.draw_circle(at, r, Tokens.INK)
	if game.energy > 0 and not crate_blocked():
		ci.draw_circle(at, r * 0.84, Color("#ffc94d"))
		UiIcons.draw(ci, "bolt", at, r * 1.25, Tokens.INK)
		return
	var empty: bool = game.energy <= 0
	ci.draw_circle(at, r * 0.84, Color("#c9beb3") if empty else Color("#f0a13c"))
	var fs: int = maxi(8, int(r * 1.5))
	ci.draw_string(font, at + Vector2(-r, fs * 0.36), "0" if empty else "!", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Tokens.INK)
