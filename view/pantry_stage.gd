class_name PantryStage
extends Control
## The board as BoardCanvas sees it: where cells are on screen, and the motion of items, the crate
## and serves. PantryStage2D and PantryStage3D draw it.
##
## BoardCanvas owns input, the held item and tips. It tells the stage what just happened (the rules
## have already changed) and asks it where cells are and whether anything is still moving.
## Positions in the timelines are in board units: the centre of cell c is Vector2(c) + (0.5, 0.5).

const NO_CELL: Vector2i = Vector2i(-1, -1)
const BONK_TIME: float = 0.18
const GLOW_TIME: float = 0.6


class Anim:
	extends RefCounted
	var from: Vector2
	var t: float = 0.0
	var dur: float = 0.2
	## Height of the hop, in board units.
	var arc: float = 0.0
	var pop: bool = false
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
var clock: float = 0.0


func _init(owner_board: BoardCanvas) -> void:
	board = owner_board
	game = owner_board.game
	fx = owner_board.fx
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
	crate_squash = Tokens.dur("base")
	glide(c, center_of(game.bal.crate_cell), 0.5)


func on_move(to: Vector2i, from_pos: Vector2) -> void:
	glide(to, from_pos)


func on_swap(to: Vector2i, from: Vector2i, release_pos: Vector2) -> void:
	glide(to, release_pos)
	glide(from, center_of(to))


func on_merge(c: Vector2i, from_pos: Vector2) -> void:
	if Tokens.reduce_motion:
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
	crate_bonk = BONK_TIME


func on_energy() -> void:
	if not Tokens.reduce_motion:
		crate_glow = GLOW_TIME


## Call before serving: copies the items on these cells so they can leave after the rules clear them.
func on_serve(cells: Array[Vector2i], slot: int) -> void:
	for c: Vector2i in cells:
		if Tokens.reduce_motion:
			continue
		var g: Ghost = Ghost.new()
		g.pos = center_of(c)
		g.chain = game.board.chain_at(c)
		g.tier = game.board.tier_at(c)
		g.dur = Tokens.dur("slow")
		g.slot = slot
		ghosts.append(g)
		burst(g.pos, -1, 6)


## Particles at a point in board units. chain -1 is the gold serve sparkle.
func burst(_at: Vector2, _chain: int, _n: int) -> void:
	pass


# Each frame

func is_busy() -> bool:
	return not (anims.is_empty() and ghosts.is_empty() and rings.is_empty()) \
		or crate_squash > 0.0 or crate_bonk > 0.0 or crate_glow > 0.0 or board.dragging or board.tip_kind != "" or crate_idle()


func crate_idle() -> bool:
	return not Tokens.reduce_motion and game.energy >= game.bal.energy_max


## Advances the timelines by delta seconds of effect time.
func advance(delta: float) -> void:
	clock += delta
	for k: Vector2i in anims.keys():
		var a: Anim = anims[k]
		a.t += delta
		if a.t >= a.dur:
			anims.erase(k)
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


## Where an item stands now, in board units, with its scale. Reads the glide and pop timelines.
func item_pose(c: Vector2i) -> Dictionary:
	var at: Vector2 = center_of(c)
	var lift: float = 0.0
	var scale_k: float = 1.0
	var squash: float = 1.0
	if anims.has(c):
		var a: Anim = anims[c]
		var k: float = clampf(a.t / a.dur, 0.0, 1.0)
		var e: float = 1.0 - pow(1.0 - k, 3.0)
		if a.pop:
			scale_k = 1.0 + 0.3 * sin(PI * k)
		else:
			at = a.from.lerp(at, e)
			lift = a.arc * sin(PI * k)
			if k > 0.8:
				squash = 1.0 - 0.12 * sin(PI * (k - 0.8) / 0.2)
	return {"pos": at, "lift": lift, "scale": scale_k, "squash": squash}


## Squash of the crate: below 1 when tapped, a slow breath when full, 1 otherwise.
func crate_squash_k() -> float:
	if crate_squash > 0.0:
		return 1.0 - 0.1 * sin(PI * crate_squash / Tokens.dur("base"))
	if crate_idle():
		return 1.0 + 0.02 * sin(clock * TAU / 2.4)
	return 1.0


## Side wobble of the crate when tapped with no energy or no room, in board units.
func crate_shake() -> float:
	if crate_bonk <= 0.0:
		return 0.0
	return sin(crate_bonk / BONK_TIME * TAU * 3.0) * 0.06


## Items the player is holding or dragging, and the cells that can take them.
func held_cell() -> Vector2i:
	return board.press if board.dragging else board.held


func merge_targets() -> Array[Vector2i]:
	return TapInput.merge_targets(game.board, held_cell())


func hover_cell() -> Vector2i:
	return cell_at(board.drag_pos) if board.dragging else NO_CELL
