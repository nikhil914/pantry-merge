extends Node
## Prints draw calls, triangles, 3D nodes and materials for three board states on the High level:
## the starting board, a full board, and a full board in the middle of merges and serves.
## Frame times under xvfb mean nothing; the counts do. Run with tools/perf.sh.

const STATES: Array[String] = ["small", "full", "busy"]


func _ready() -> void:
	Save.data["graphics"] = int(OS.get_environment("PERF_GRAPHICS")) if OS.get_environment("PERF_GRAPHICS") != "" else Graphics.SET_HIGH
	Save.data["pantry"] = null
	Save.data["tips"] = ["crate", "merge", "serve"]
	Save.data["reduce_motion"] = false
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)
	main.call("start_game", 0)
	await _frames(10)
	var view: PantryView = main.get("_game")
	var stage: PantryStage3D = view.get("_board").get("stage") as PantryStage3D
	for state: String in STATES:
		if state == "full" or state == "busy":
			_fill(view)
		if state == "busy" and stage != null:
			_busy(view, stage)
		await _frames(4)
		var draws: int = 0
		var tris: int = 0
		for i: int in 6:
			view.get("_board").call("redraw")
			await get_tree().process_frame
			draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			tris = maxi(tris, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		if stage == null:
			print("perf %s (simple board): draw_calls=%d triangles=%d" % [state, draws, tris])
			continue
		print("perf %s: draw_calls=%d triangles=%d mesh_nodes=%d materials=%d" % [state, draws, tris, stage.mesh_node_count(), stage.material_count()])
	Save.data.erase("pantry")
	get_tree().quit()


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


## Every cell holds an item, mixing every family and step so each food mesh is on screen.
func _fill(view: PantryView) -> void:
	var b: MergeBoard = view.game.board
	var kinds: Array[Vector2i] = []
	for ci: int in view.game.bal.chains.size():
		for t: int in view.game.bal.chains[ci].tiers.size():
			kinds.append(Vector2i(ci, t))
	var k: int = 0
	for y: int in b.h:
		for x: int in b.w:
			var c: Vector2i = Vector2i(x, y)
			if b.chain_at(c) == MergeBoard.CRATE:
				continue
			var it: Vector2i = kinds[k % kinds.size()]
			b.put(c, it.x, it.y)
			k += 1
	view.call("_refresh")


func _busy(view: PantryView, stage: PantryStage3D) -> void:
	var b: MergeBoard = view.game.board
	for x: int in b.w:
		var c: Vector2i = Vector2i(x, 2)
		stage.on_merge(c, PantryStage.center_of(Vector2i(x, 3)))
		stage.burst(PantryStage.center_of(c), b.chain_at(c), 12)
	var cells: Array[Vector2i] = [Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5)]
	stage.on_serve(cells, 1)
	view.get("_board").get("fx").add_trauma(0.6)
