class_name BoardCanvas
extends Control
## The merge grid. Drag an item onto another cell, or tap an item and then its target. Tap the crate for a
## new ingredient. Rules change at once; the stage only presents what already happened.

## kind: spawn, merge, move, swap, pick, drop, crate_empty, board_full, cursor.
signal acted(kind: String, cell: Vector2i)

const DRAG_START: float = 18.0
const NO_CELL: Vector2i = Vector2i(-1, -1)

var game: MergeGame
var fx: EffectsClock = EffectsClock.new()
var stage: PantryStage
## Picked item for tap play, or NO_CELL.
var held: Vector2i = NO_CELL
var cursor: Vector2i = Vector2i(0, 0)
var keyboard_active: bool = false
## Current tip: "crate", "merge" or "", with the cells it points at.
var tip_kind: String = ""
var tip_cells: Array[Vector2i] = []
## Cell the pointer went down on, and where it is now while dragging.
var press: Vector2i = NO_CELL
var drag_pos: Vector2 = Vector2.ZERO
var dragging: bool = false
## Graphics level (Graphics.Level) and the colours of the worn looks. Set before the board enters the tree.
var quality: int = Graphics.Level.SIMPLE
var palette: Dictionary = {}
var _press_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	accessibility_name = Strings.BOARD_NAME
	focus_entered.connect(func() -> void:
		accessibility_description = Describe.cell(game.bal, game.board, cursor)
		redraw())
	cursor = game.bal.crate_cell
	build_stage()


## Swaps the drawer without touching the game.
func build_stage() -> void:
	if stage != null:
		remove_child(stage)
		stage.queue_free()
	fx.reduce_motion = Tokens.reduce_motion
	fx.shake_level = int(Save.get_value("shake", 2))
	if palette.is_empty():
		palette = Collection.palette(Collection.DEFAULTS, Tokens.dark)
	stage = PantryStage3D.new(self) if Graphics.is_3d(quality) else PantryStage2D.new(self)
	add_child(stage)


## Switches the graphics level; the game state is untouched.
func set_quality(level: int, looks: Dictionary = {}) -> void:
	quality = level
	if not looks.is_empty():
		palette = looks
	if is_inside_tree():
		build_stage()


func redraw() -> void:
	if stage != null:
		stage.refresh()


func cell_center(c: Vector2i) -> Vector2:
	return stage.cell_center(c)


func cell_size() -> float:
	return stage.cell_px()


# Input

func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		keyboard_active = false
		if mb.pressed:
			press = stage.cell_at(mb.position)
			_press_pos = mb.position
			drag_pos = mb.position
			dragging = false
			redraw()
		else:
			_release(mb.position)
		accept_event()
		return
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm != null and press.x >= 0:
		drag_pos = mm.position
		if not dragging and drag_pos.distance_to(_press_pos) > DRAG_START and game.board.is_item(press):
			dragging = true
			held = NO_CELL
			Sfx.play("tap")
			Sfx.feel("tick")
		redraw()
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
				redraw()
				accept_event()
			return
	if event.is_action_pressed("ui_accept"):
		keyboard_active = true
		tap(cursor)
		accept_event()
	elif event.is_action_pressed("ui_cancel") and held.x >= 0:
		held = NO_CELL
		acted.emit("drop", cursor)
		redraw()
		accept_event()


func _release(pos: Vector2) -> void:
	var target: Vector2i = stage.cell_at(pos)
	if dragging and press.x >= 0:
		var lifted: Vector2 = stage.lifted_point(pos)
		if target.x < 0 or target == press:
			stage.on_drop(press, lifted)
			Sfx.play("swap", 0.8)
			acted.emit("drop", press)
		else:
			_apply_move(press, target, lifted)
	elif press.x >= 0 and press == target:
		tap(target)
	press = NO_CELL
	dragging = false
	redraw()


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
			Sfx.feel("tick")
			acted.emit("pick", target)
		TapInput.Act.DROP:
			held = NO_CELL
			acted.emit("drop", target)
		TapInput.Act.MOVE, TapInput.Act.MERGE:
			var from: Vector2i = held
			held = NO_CELL
			_apply_move(from, target, PantryStage.center_of(from))
	redraw()


func _apply_move(from: Vector2i, to: Vector2i, release_pos: Vector2) -> void:
	var b: MergeBoard = game.board
	var res: MergeBoard.Move = b.move(from, to)
	match res:
		MergeBoard.Move.MERGED:
			stage.on_merge(to, release_pos)
			Sfx.merge(b.tier_at(to))
			Sfx.feel("thud" if b.tier_at(to) >= 3 else "select")
			acted.emit("merge", to)
		MergeBoard.Move.MOVED:
			stage.on_move(to, release_pos)
			Sfx.play("swap")
			Sfx.feel("tick")
			acted.emit("move", to)
		MergeBoard.Move.SWAPPED:
			stage.on_swap(to, from, release_pos)
			Sfx.play("swap")
			Sfx.feel("tick")
			acted.emit("swap", to)
		_:
			stage.on_drop(from, release_pos)


func _tap_crate() -> void:
	var now: float = Time.get_unix_time_from_system()
	var c: Vector2i = game.tap_crate(now)
	if c.x >= 0:
		stage.on_spawn(c)
		Sfx.play("spawn")
		Sfx.feel("tick")
		acted.emit("spawn", c)
		return
	stage.on_bonk()
	Sfx.play("bonk")
	Sfx.feel("error")
	acted.emit("crate_empty" if game.energy <= 0 else "board_full", game.bal.crate_cell)


func _describe_cursor() -> void:
	accessibility_description = Describe.cell(game.bal, game.board, cursor)
	acted.emit("cursor", cursor)


## Call before serving: lets the stage copy the items on these cells before the rules clear them.
func play_serve(cells: Array[Vector2i], slot: int = -1) -> void:
	stage.on_serve(cells, slot)
	if held.x >= 0 and cells.has(held):
		held = NO_CELL
	redraw()


## Marks an item made for the first time.
func celebrate(cell: Vector2i) -> void:
	stage.on_discovery(cell)
	redraw()


func energy_ticked() -> void:
	stage.on_energy()


func _process(delta: float) -> void:
	var d: float = fx.advance(delta)
	if stage.is_busy():
		stage.advance(d)
	else:
		stage.clock += d
