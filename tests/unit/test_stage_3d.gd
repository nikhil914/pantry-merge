extends GutTest

var bal: MergeBalance
var host: Control
var board: BoardCanvas


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)
	FoodMeshes.clear_cache()


func _make(level: int, fill: bool) -> BoardCanvas:
	var g: MergeGame = MergeGame.new(bal)
	g.start(1000.0)
	if fill:
		var k: int = 0
		for y: int in g.board.h:
			for x: int in g.board.w:
				var c: Vector2i = Vector2i(x, y)
				if g.board.chain_at(c) == MergeBoard.CRATE:
					continue
				var ch: int = k % bal.chains.size()
				g.board.put(c, ch, (k / bal.chains.size()) % bal.chains[ch].tiers.size())
				k += 1
	host = Control.new()
	host.size = Vector2(1000, 1300)
	add_child_autofree(host)
	board = BoardCanvas.new()
	board.game = g
	board.quality = level
	board.size = host.size
	host.add_child(board)
	return board


func _stage() -> PantryStage3D:
	return board.stage as PantryStage3D


func test_food_meshes_fit_the_cubby_and_budget() -> void:
	for ci: int in bal.chains.size():
		for t: int in bal.chains[ci].tiers.size():
			var m: ArrayMesh = FoodMeshes.mesh(bal.chains[ci], t)
			var arrays: Array = m.surface_get_arrays(0)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			assert_eq(normals.size(), verts.size(), "normals present")
			assert_true(m.surface_get_array_index_len(0) / 3 <= 1500, "%s %d triangles" % [bal.chains[ci].title, t])
			var light: ArrayMesh = FoodMeshes.mesh(bal.chains[ci], t, Graphics.Level.SAVER)
			assert_lt(light.surface_get_array_index_len(0), m.surface_get_array_index_len(0), "%s %d is lighter on Saver" % [bal.chains[ci].title, t])
			var box: AABB = m.get_aabb()
			assert_true(box.end.y <= FoodMeshes.MAX_HEIGHT, "%s %d height" % [bal.chains[ci].title, t])
			assert_true(maxf(absf(box.position.x), absf(box.end.x)) <= 0.45 and maxf(absf(box.position.z), absf(box.end.z)) <= 0.45, "%s %d footprint" % [bal.chains[ci].title, t])


func test_mesh_kit_rounded_box_is_closed_and_lit() -> void:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.rounded_box(b, Transform3D.IDENTITY, Vector3(1, 0.5, 0.8), 0.1, Color.WHITE, 2)
	assert_gt(b.triangle_count(), 0)
	for i: int in b.verts.size():
		var p: Vector3 = b.verts[i]
		assert_true(absf(p.x) <= 0.5001 and absf(p.y) <= 0.2501 and absf(p.z) <= 0.4001)
		assert_almost_eq(b.normals[i].length(), 1.0, 0.001)


func test_3d_cells_line_up_like_the_2d_board() -> void:
	_make(Graphics.Level.HIGH, false)
	var st: PantryStage3D = _stage()
	var b: MergeBoard = board.game.board
	var area: Rect2 = Rect2(Vector2.ZERO, host.size)
	var rects: Array[Rect2] = []
	for y: int in b.h:
		for x: int in b.w:
			var r: Rect2 = st.cell_rect(Vector2i(x, y))
			assert_true(area.encloses(r), "cell %d,%d on screen" % [x, y])
			for other: Rect2 in rects:
				assert_false(r.intersects(other), "cells do not overlap")
			rects.append(r)
	for y: int in b.h:
		for x: int in b.w:
			var c: Vector2i = Vector2i(x, y)
			if b.chain_at(c) == MergeBoard.CRATE:
				continue
			b.clear(c)
	for y: int in b.h:
		for x: int in b.w:
			var c: Vector2i = Vector2i(x, y)
			if b.chain_at(c) == MergeBoard.CRATE:
				continue
			assert_eq(st.cell_at(st.cell_rect(c).get_center()), c, "tap round trip %d,%d" % [x, y])
	# Reading order matches the flat board: left to right, back row at the top of the screen.
	assert_lt(st.cell_rect(Vector2i(0, 0)).position.x, st.cell_rect(Vector2i(1, 0)).position.x)
	assert_lt(st.cell_rect(Vector2i(0, 0)).position.y, st.cell_rect(Vector2i(0, 1)).position.y)


func test_tapping_a_food_picks_its_cell() -> void:
	_make(Graphics.Level.HIGH, true)
	var st: PantryStage3D = _stage()
	var b: MergeBoard = board.game.board
	for y: int in b.h:
		for x: int in b.w:
			var c: Vector2i = Vector2i(x, y)
			assert_eq(st.cell_at(st.cell_center(c)), c, "food %d,%d" % [x, y])


func test_no_food_hides_the_one_behind() -> void:
	_make(Graphics.Level.HIGH, true)
	var st: PantryStage3D = _stage()
	var cam: Camera3D = st.camera()
	var b: MergeBoard = board.game.board
	var tallest: float = FoodMeshes.MAX_HEIGHT
	for y: int in range(1, b.h):
		for x: int in b.w:
			var back: Vector2i = Vector2i(x, y - 1)
			var front: Vector2i = Vector2i(x, y)
			var top: Vector3 = st.world(PantryStage.center_of(back), st.floor_y(back.y) + tallest)
			var p: Vector3 = st.world(PantryStage.center_of(front), st.floor_y(front.y))
			var r: Rect2 = Rect2(cam.unproject_position(p + Vector3(-PantryStage3D.FOOTPRINT, 0, PantryStage3D.FOOTPRINT)), Vector2.ZERO)
			for corner: Vector3 in [Vector3(PantryStage3D.FOOTPRINT, 0, PantryStage3D.FOOTPRINT), Vector3(-PantryStage3D.FOOTPRINT, tallest, -PantryStage3D.FOOTPRINT), Vector3(PantryStage3D.FOOTPRINT, tallest, -PantryStage3D.FOOTPRINT)]:
				r = r.expand(cam.unproject_position(p + corner))
			assert_false(r.has_point(cam.unproject_position(top)), "top of %d,%d shows over %d,%d" % [back.x, back.y, front.x, front.y])


func test_full_board_stays_inside_the_node_budget() -> void:
	_make(Graphics.Level.HIGH, true)
	var st: PantryStage3D = _stage()
	st.force_sync()
	assert_true(st.mesh_node_count() <= 80, "mesh nodes %d" % st.mesh_node_count())
	assert_true(st.material_count() <= 8, "materials %d" % st.material_count())


func test_simple_board_switch_keeps_the_game() -> void:
	_make(Graphics.Level.HIGH, true)
	var before: Dictionary = board.game.to_dict()
	board.set_quality(Graphics.Level.SIMPLE)
	assert_true(board.stage is PantryStage2D)
	board.set_quality(Graphics.Level.BALANCED)
	assert_true(board.stage is PantryStage3D)
	assert_eq(board.game.to_dict(), before)
	await wait_physics_frames(2)


func test_reduce_motion_stills_the_board() -> void:
	var was: bool = Tokens.reduce_motion
	Tokens.reduce_motion = true
	_make(Graphics.Level.HIGH, false)
	assert_true(board.fx.reduce_motion)
	assert_false(_stage().crate_idle())
	assert_null(_stage().glide(Vector2i(0, 0), Vector2.ZERO))
	Tokens.reduce_motion = was


func test_saver_turns_idle_motion_off() -> void:
	var was: bool = Tokens.reduce_motion
	Tokens.reduce_motion = false
	_make(Graphics.Level.SAVER, false)
	assert_false(_stage().crate_idle())
	Tokens.reduce_motion = was


func test_foods_stand_out_from_every_cell() -> void:
	for dark: bool in [false, true]:
		for shelf: String in ["oak", "walnut", "mint"]:
			var pal: Dictionary = Collection.palette({"shelf": shelf}, dark)
			var a: Color = pal["floor_a"]
			assert_eq(a.a, 1.0)
			assert_gte(Tokens.contrast(Tokens.INK, a), 7.0 if not dark else 2.0, "%s cells keep dark foods readable" % shelf)
			assert_true(Tokens.contrast(a, pal["wood_dark"]) >= 1.8, "%s cells stand off the rails" % shelf)
	assert_gte(Tokens.contrast(Color("#fffaf0"), Collection.palette({}, true)["floor_a"]), 4.5, "pale foods on dark cells")


func test_glazes_are_satin_and_the_rest_is_matte() -> void:
	assert_between(FoodMeshes.JAM.a, 0.35, 0.52)
	assert_between(FoodMeshes.PLATE.a, 0.35, 0.52)
	assert_eq(FoodMeshes.WOOD.a, 1.0)
