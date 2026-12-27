class_name PantryStage3D
extends PantryStage
## The pantry shelf in 3D: a stepped wooden shelf of cubbies against a papered wall, clay foods in
## the cubbies, seen through a fixed orthographic camera from the front and above.
##
## Built for the GL Compatibility renderer on phones: one sun, blob shadows under every food, the shelf
## and wall as two static meshes, and one MultiMesh per kind of food, so a full board is a few dozen
## draw calls. The viewport stops rendering while nothing moves.

const PITCH: float = 48.0
## Shelf top height at the front row, and the rise of each row toward the back.
const BASE: float = 0.12
const STEP: float = 0.07
const CAM_BACK: float = 14.0
const FOOTPRINT: float = 0.4
const BADGE_R: float = 0.105
const BADGE_SPOT: Vector3 = Vector3(0.27, 0.07, 0.36)
const LIFT_DRAG: float = 0.38
const MAX_FX: int = 64
const MAX_RINGS: int = 8
const MAX_ITEMS: int = 64
## Merges: share of the pop spent bringing the two items together.
const IMPACT: float = 0.35
const SHAPES: int = 5
const GOLD: Color = Color("#ffc94d")
const REFUSED: Color = Color("#d9622b")


class Particle:
	extends RefCounted
	var pos: Vector3
	var vel: Vector3
	var life: float = 0.0
	var max_life: float = 1.0
	var color: Color
	var size: float = 0.06
	var gravity: float = -6.0
	var grow: float = 0.0


var palette: Dictionary = {}
var level: int = Graphics.Level.HIGH
var _params: Dictionary = {}
var _container: SubViewportContainer
var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _sun: DirectionalLight3D
var _env: Environment
var _overlay: Control
var _mat: ShaderMaterial
var _mat_dim: ShaderMaterial
var _mat_soft: StandardMaterial3D
var _mat_glow: StandardMaterial3D
var _mat_badge: StandardMaterial3D
var _shelf: MeshInstance3D
var _wall: MeshInstance3D
var _crate: MeshInstance3D
var _lid: MeshInstance3D
var _items: Dictionary = {}
var _counts: Dictionary = {}
var _badges: Array[MultiMeshInstance3D] = []
var _badge_counts: PackedInt32Array = PackedInt32Array()
var _shadows: MultiMeshInstance3D
var _pads: MultiMeshInstance3D
var _fx: MultiMeshInstance3D
var _rings: MultiMeshInstance3D
var _particles: Array[Particle] = []
## Where to write the step numbers: [screen position, tier, radius px].
var _labels: Array[Array] = []
var _ppu: float = 100.0
var _dirty: bool = true
var _idle_frames: int = 0
var _impacts: Dictionary = {}
var _heights: Dictionary = {}


func _init(owner_board: BoardCanvas) -> void:
	super(owner_board)
	level = owner_board.quality
	palette = owner_board.palette
	_params = Graphics.params(level)
	for i: int in MAX_FX:
		_particles.append(Particle.new())


func _ready() -> void:
	_container = SubViewportContainer.new()
	_container.stretch = false
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_container)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.handle_input_locally = false
	_vp.disable_3d = false
	_vp.msaa_3d = _params["msaa"]
	_vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	_vp.scaling_3d_scale = float(_params["scale"])
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_container.add_child(_vp)
	_world = Node3D.new()
	_vp.add_child(_world)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_make_materials()
	_build_room()
	_build_pools()
	resized.connect(_on_resized)
	_on_resized()


func _make_materials() -> void:
	_mat = MeshKit.clay()
	_mat_dim = MeshKit.clay(Color("#9a93a0"))
	# Family tags always show over the foods in front, like the step numbers written on them.
	_mat_badge = StandardMaterial3D.new()
	_mat_badge.roughness = 0.9
	_mat_badge.metallic_specular = 0.2
	_mat_badge.vertex_color_use_as_albedo = true
	_mat_badge.vertex_color_is_srgb = true
	_mat_badge.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_badge.no_depth_test = true
	_mat_badge.render_priority = 1
	_mat_soft = StandardMaterial3D.new()
	_mat_soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_soft.vertex_color_use_as_albedo = true
	_mat_soft.vertex_color_is_srgb = true
	_mat_soft.albedo_texture = MeshKit.radial_texture()
	_mat_soft.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat_glow = StandardMaterial3D.new()
	_mat_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_glow.vertex_color_use_as_albedo = true
	_mat_glow.vertex_color_is_srgb = true
	_mat_glow.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat_glow.no_depth_test = false


func _build_room() -> void:
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_cam.rotation = Vector3(-deg_to_rad(PITCH), 0, 0)
	_cam.near = 0.05
	_cam.far = CAM_BACK + 30.0
	_vp.add_child(_cam)
	_cam.current = true
	var with_fill: bool = bool(_params["fill"])
	_sun = CosyLight.add_lights(_world, Tokens.dark, bool(_params["shadows"]), with_fill)
	_sun.shadow_opacity = 0.65
	_sun.shadow_blur = 1.5
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = CAM_BACK + 12.0
	var we: WorldEnvironment = WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Ui.col("bg")
	CosyLight.set_ambient(_env, Tokens.dark, with_fill)
	we.environment = _env
	_world.add_child(we)
	_shelf = MeshInstance3D.new()
	_shelf.mesh = _shelf_mesh()
	_shelf.material_override = _mat
	# Its own shade is baked; only the crate casts a real shadow.
	_shelf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(_shelf)
	_wall = MeshInstance3D.new()
	_wall.mesh = _wall_mesh()
	_wall.material_override = _mat
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(_wall)
	var skirt: MeshInstance3D = MeshInstance3D.new()
	skirt.mesh = _skirt_mesh()
	skirt.material_override = _mat_glow
	skirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(skirt)
	var parts: Array[ArrayMesh] = FoodMeshes.crate(palette)
	_crate = MeshInstance3D.new()
	_crate.mesh = parts[0]
	_crate.material_override = _mat
	_world.add_child(_crate)
	_lid = MeshInstance3D.new()
	_lid.mesh = parts[1]
	_lid.material_override = _mat
	_crate.add_child(_lid)
	_lid.position = FoodMeshes.LID_AT


func _build_pools() -> void:
	_shadows = _multi(MeshKit.blob_shadow_quad(), MAX_ITEMS * 2, _mat_soft, true)
	_pads = _multi(_frame_mesh(), MAX_ITEMS, _mat_glow, true)
	var dot: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.ball(dot, Transform3D.IDENTITY, 0.5, Color.WHITE, Vector3.ONE, 3, 6)
	_fx = _multi(dot.commit(), MAX_FX, _mat_glow, true)
	var rb: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.ring(rb, Transform3D.IDENTITY, 0.5, 0.03, Color.WHITE, 20, 4)
	_rings = _multi(rb.commit(), MAX_RINGS, _mat_glow, true)
	for s: int in SHAPES:
		_badges.append(_multi(FoodMeshes.badge(s), MAX_ITEMS, _mat_badge, false))
		_badges[s].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_badge_counts.resize(SHAPES)


func _multi(mesh: Mesh, count: int, mat: Material, colors: bool) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	var mi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if colors else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_world.add_child(mi)
	return mi


func _item_multi(chain: int, tier: int) -> MultiMeshInstance3D:
	var key: int = chain * 100 + tier
	if _items.has(key):
		return _items[key]
	var id: String = ItemArt.art_id(game.bal.chains[chain].title, tier)
	var mi: MultiMeshInstance3D
	if FoodSprites.has(id):
		mi = _multi(FoodSprites.cutout(id, PITCH, FoodSprites.board_foot(id, PITCH)), MAX_ITEMS, FoodSprites.material(id, Tokens.dark), false)
	else:
		mi = _multi(FoodMeshes.mesh(game.bal.chains[chain], tier, level), MAX_ITEMS, _mat, false)
	# Foods get blob shadows; only the shelf, wall and crate cast real ones.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_items[key] = mi
	return mi


# The room

func floor_y(row: int) -> float:
	return BASE + float(game.board.h - 1 - clampi(row, 0, game.board.h - 1)) * STEP


## Floor height under a position in board units, smooth between rows for things in flight.
func floor_at(py: float) -> float:
	var row_f: float = clampf(py - 0.5, 0.0, float(game.board.h - 1))
	return BASE + (float(game.board.h - 1) - row_f) * STEP


func world(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x - game.board.w * 0.5, y, p.y - game.board.h * 0.5)


func _shelf_mesh() -> ArrayMesh:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	var w: int = game.board.w
	var h: int = game.board.h
	var wood: Color = palette.get("wood", Color("#c99a66"))
	var dark: Color = palette.get("wood_dark", Color("#a0744a"))
	for row: int in h:
		var top: float = floor_y(row)
		var z: float = float(row) + 0.5 - h * 0.5
		var depth: float = 1.0 if row > 0 else 1.25
		var zc: float = z if row > 0 else z - 0.125
		var from: int = b.verts.size()
		MeshKit.rounded_box(b, Transform3D(Basis.IDENTITY, Vector3(0, top - STEP, zc)), Vector3(w + 0.3, STEP * 2.0, depth), 0.02, wood if row % 2 == 0 else wood.darkened(0.03), 1)
		b.ambient_occlusion(from, 0.3)
		for col: int in w:
			var c: Color = palette.get("floor_a", Color("#f3e3c8")) if (col + row) % 2 == 0 else palette.get("floor_b", Color("#e9d4b2"))
			_tile(b, world(PantryStage.center_of(Vector2i(col, row)), top), c, wood.lightened(0.12), wood.darkened(0.22))
	# Side rails follow the steps, so they never shade the first column.
	var slope: Basis = Basis(Vector3.RIGHT, Vector3.UP, Vector3(0, -STEP, 1.0))
	var mid: float = BASE + STEP * float(h - 1) * 0.5
	for sx: float in [-1.0, 1.0]:
		MeshKit.rounded_box(b, Transform3D(slope, Vector3(sx * (w * 0.5 + 0.21), mid + 0.12 - 0.45, 0.0)), Vector3(0.17, 0.9, h + 0.34), 0.05, dark, 2)
	MeshKit.rounded_box(b, Transform3D(Basis.IDENTITY, Vector3(0, BASE * 0.5, h * 0.5 + 0.1)), Vector3(w + 0.62, BASE + 0.12, 0.16), 0.05, dark, 2)
	b.drop_undersides()
	return b.commit()


## One recessed cell: a raised lip in the tray's wood, a shaded bevel, then the floor, darker at its edge.
func _tile(b: MeshKit.Builder, at: Vector3, floor_c: Color, lip: Color, bevel: Color) -> void:
	var rings: Array[Array] = [[0.468, 0.022, lip], [0.435, 0.022, lip], [0.415, 0.006, bevel], [0.415, 0.006, floor_c.darkened(0.16)], [0.35, 0.006, floor_c]]
	var starts: Array[int] = []
	for r: Array in rings:
		starts.append(b.verts.size())
		for p: Vector2 in _tile_outline(float(r[0])):
			var up: Vector3 = Vector3.UP
			if starts.size() == 3:
				up = Vector3(-p.x, 0.6, -p.y).normalized()
			b.vertex(at + Vector3(p.x, float(r[1]), p.y), up, r[2])
	for i: int in rings.size() - 1:
		if i == 2:
			continue
		for k: int in 8:
			var n: int = (k + 1) % 8
			b.quad(starts[i] + k, starts[i] + n, starts[i + 1] + n, starts[i + 1] + k)
	var last: int = starts[rings.size() - 1]
	for k: int in range(1, 7):
		b.tri(last, last + k, last + k + 1)


## A square with cut corners, light on triangles. h is half its side.
static func _tile_outline(h: float) -> PackedVector2Array:
	var k: float = 0.07
	return PackedVector2Array([Vector2(-h + k, -h), Vector2(h - k, -h), Vector2(h, -h + k), Vector2(h, h - k),
		Vector2(h - k, h), Vector2(-h + k, h), Vector2(-h, h - k), Vector2(-h, -h + k)])


## Soft shade on the table round the foot of the tray.
func _skirt_mesh() -> ArrayMesh:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	var half: Vector2 = Vector2(game.board.w * 0.5 + 0.28, game.board.h * 0.5 + 0.16)
	var starts: Array[int] = []
	for ring: Vector2 in [Vector2(0.0, 0.42), Vector2(0.14, 0.2), Vector2(0.5, 0.0)]:
		starts.append(b.verts.size())
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			for i: int in 4:
				var a: float = corner.angle() - PI * 0.25 + PI * 0.5 * float(i) / 3.0
				var p: Vector2 = half * corner + Vector2(cos(a), sin(a)) * ring.x
				b.vertex(Vector3(p.x, 0.006, p.y + ring.x * 0.25), Vector3.UP, Color(0.16, 0.09, 0.05, ring.y))
	for i: int in 2:
		for k: int in 16:
			var n: int = (k + 1) % 16
			b.quad(starts[i] + k, starts[i] + n, starts[i + 1] + n, starts[i + 1] + k)
	return b.commit()


func _wall_mesh() -> ArrayMesh:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	var z: float = -game.board.h * 0.5 - 0.35
	var a: Color = palette.get("wall", Color("#f6ead6"))
	var c2: Color = palette.get("wall_b", Color("#eedcc0"))
	var half_w: float = 9.0
	var top: float = 16.0
	_flat(b, Vector3(-half_w, -0.1, z), Vector3(half_w, top, z), a)
	_table(b, half_w, z)
	match str(palette.get("pattern", "stripes")):
		"stripes":
			var x: float = -half_w
			while x < half_w:
				_flat(b, Vector3(x, 0.0, z + 0.01), Vector3(x + 0.35, top, z + 0.01), c2)
				x += 0.8
		"check":
			for gy: int in 21:
				for gx: int in 24:
					if (gx + gy) % 2 == 0:
						var p: Vector3 = Vector3(-half_w + gx * 0.75, gy * 0.75, z + 0.01)
						_flat(b, p, p + Vector3(0.75, 0.75, 0), c2)
		"dots":
			for gy: int in 15:
				for gx: int in 19:
					var dx: float = -half_w + gx * 1.0 + (0.5 if gy % 2 == 0 else 0.0)
					MeshKit.chamfer_cylinder(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(dx, 0.5 + gy * 1.0, z + 0.01)), 0.12, 0.01, 0.0, c2, 8)
	MeshKit.rounded_box(b, Transform3D(Basis.IDENTITY, Vector3(0, floor_y(0) - 0.13, z + 0.14)), Vector3(game.board.w + 0.62, 0.5, 0.16), 0.05, palette.get("wood_dark", Color("#a0744a")), 2)
	return b.commit()


## The table the tray stands on: planks running left to right, in a tone between the wall and the wood.
func _table(b: MeshKit.Builder, half_w: float, back: float) -> void:
	var wood: Color = palette.get("wood", Color("#c99a66"))
	var wall: Color = palette.get("wall", Color("#f6ead6"))
	var tone: Color = palette.get("table", wood.lerp(wall, 0.55))
	var z: float = back
	var i: int = 0
	while z < 16.0:
		var c: Color = tone if i % 2 == 0 else tone.darkened(0.035)
		var from: int = b.verts.size()
		for p: Vector3 in [Vector3(-half_w, 0, z), Vector3(half_w, 0, z), Vector3(half_w, 0, z + 1.36), Vector3(-half_w, 0, z + 1.36)]:
			b.vertex(p, Vector3.UP, c)
		b.quad(from, from + 1, from + 2, from + 3)
		from = b.verts.size()
		for p: Vector3 in [Vector3(-half_w, 0, z + 1.36), Vector3(half_w, 0, z + 1.36), Vector3(half_w, 0, z + 1.4), Vector3(-half_w, 0, z + 1.4)]:
			b.vertex(p, Vector3.UP, tone.darkened(0.2))
		b.quad(from, from + 1, from + 2, from + 3)
		z += 1.4
		i += 1


func _flat(b: MeshKit.Builder, lo: Vector3, hi: Vector3, c: Color) -> void:
	var n: Vector3 = Vector3(0, 0, 1)
	var p0: int = b.vertex(Vector3(lo.x, lo.y, lo.z), n, c)
	var p1: int = b.vertex(Vector3(hi.x, lo.y, lo.z), n, c)
	var p2: int = b.vertex(Vector3(hi.x, hi.y, lo.z), n, c)
	var p3: int = b.vertex(Vector3(lo.x, hi.y, lo.z), n, c)
	b.quad(p0, p1, p2, p3)


## Flat ring with round corners, one cell wide: marks cells that take the held item.
func _frame_mesh() -> ArrayMesh:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	var ring: Array[PackedVector2Array] = []
	for half: float in [0.5, 0.41]:
		var r: float = half - 0.33
		var pts: PackedVector2Array = PackedVector2Array()
		for corner: int in 4:
			for i: int in 5:
				var a: float = PI * 0.5 * (float(corner) + float(i) / 4.0)
				var mid: Vector2 = Vector2(0.33, 0.33).rotated(PI * 0.5 * float(corner))
				pts.append(mid + Vector2(cos(a), sin(a)) * r)
		ring.append(pts)
	for pts: PackedVector2Array in ring:
		for p: Vector2 in pts:
			b.vertex(Vector3(p.x, 0.0, p.y), Vector3.UP, Color.WHITE)
	var n: int = ring[0].size()
	for i: int in n:
		b.quad(i, (i + 1) % n, n + (i + 1) % n, n + i)
	return b.commit()


# Placing the board on screen

func _on_resized() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	_vp.size = Vector2i(maxi(1, int(size.x)), maxi(1, int(size.y)))
	var basis: Basis = _cam.basis
	var w: float = game.board.w * 0.5 + 0.35
	var h: float = game.board.h * 0.5
	var lo: Vector2 = Vector2(INF, INF)
	var hi: Vector2 = Vector2(-INF, -INF)
	for p: Vector3 in [Vector3(-w, 0, h + 0.2), Vector3(w, 0, h + 0.2), Vector3(-w, floor_y(0) + FoodMeshes.MAX_HEIGHT + 0.1, -h - 0.2), Vector3(w, floor_y(0) + FoodMeshes.MAX_HEIGHT + 0.1, -h - 0.2)]:
		var s: Vector2 = Vector2(p.dot(basis.x), p.dot(basis.y))
		lo = lo.min(s)
		hi = hi.max(s)
	var span: Vector2 = hi - lo
	_ppu = maxf(8.0, minf(size.x / span.x, size.y / span.y))
	_cam.size = size.x / _ppu
	var mid: Vector2 = (lo + hi) * 0.5
	_cam.position = basis.x * mid.x + basis.y * mid.y + basis.z * CAM_BACK
	_dirty = true


func cell_px() -> float:
	return _ppu


func _project(p: Vector3) -> Vector2:
	return _cam.unproject_position(p)


func cell_rect(c: Vector2i) -> Rect2:
	var y: float = floor_y(c.y)
	var at: Vector3 = world(PantryStage.center_of(c), y)
	var r: Rect2 = Rect2(_project(at + Vector3(-0.5, 0, -0.5)), Vector2.ZERO)
	for corner: Vector3 in [Vector3(0.5, 0, -0.5), Vector3(-0.5, 0, 0.5), Vector3(0.5, 0, 0.5)]:
		r = r.expand(_project(at + corner))
	return r.grow(-2.0)


## Screen box round the food standing in a cell.
func _item_rect(c: Vector2i) -> Rect2:
	var y: float = floor_y(c.y)
	var at: Vector3 = world(PantryStage.center_of(c), y)
	var top: float = _item_height(c)
	var r: Rect2 = Rect2(_project(at + Vector3(-FOOTPRINT, 0, FOOTPRINT)), Vector2.ZERO)
	for corner: Vector3 in [Vector3(FOOTPRINT, 0, FOOTPRINT), Vector3(-FOOTPRINT, top, -FOOTPRINT), Vector3(FOOTPRINT, top, -FOOTPRINT)]:
		r = r.expand(_project(at + corner))
	return r


func _item_height(c: Vector2i) -> float:
	var b: MergeBoard = game.board
	if b.chain_at(c) == MergeBoard.CRATE:
		return 0.36
	if not b.is_item(c):
		return 0.0
	return food_height(b.chain_at(c), b.tier_at(c))


func food_height(chain: int, tier: int) -> float:
	var key: int = chain * 100 + tier
	if not _heights.has(key):
		if FoodSprites.has(ItemArt.art_id(game.bal.chains[chain].title, tier)):
			_heights[key] = FoodSprites.TAP_HEIGHT
			return FoodSprites.TAP_HEIGHT
		_heights[key] = FoodMeshes.mesh(game.bal.chains[chain], tier, level).get_aabb().end.y
	return float(_heights[key])


func _row_hit(pos: Vector2, row: int) -> Vector3:
	var from: Vector3 = _cam.project_ray_origin(pos)
	var dir: Vector3 = _cam.project_ray_normal(pos)
	if absf(dir.y) < 0.0001:
		return Vector3(INF, INF, INF)
	var t: float = (floor_y(row) - from.y) / dir.y
	return from + dir * t


func cell_at(pos: Vector2) -> Vector2i:
	var b: MergeBoard = game.board
	# Foods stand up off the floor, so a tap on a food's body picks it, front ones first.
	for row: int in range(b.h - 1, -1, -1):
		for col: int in b.w:
			var c: Vector2i = Vector2i(col, row)
			if b.is_empty(c):
				continue
			if _item_rect(c).has_point(pos):
				var floor_hit: Vector2i = _floor_cell(pos)
				if floor_hit.x >= 0 and floor_hit.y > row and not b.is_empty(floor_hit):
					return floor_hit
				return c
	return _floor_cell(pos)


func _floor_cell(pos: Vector2) -> Vector2i:
	var b: MergeBoard = game.board
	for row: int in range(b.h - 1, -1, -1):
		var q: Vector3 = _row_hit(pos, row)
		var c: Vector2i = Vector2i(floori(q.x + b.w * 0.5), floori(q.z + b.h * 0.5))
		if c.y == row and b.inside(c):
			return c
	return NO_CELL


func board_point(pos: Vector2) -> Vector2:
	var b: MergeBoard = game.board
	for row: int in range(b.h - 1, -1, -1):
		var q: Vector3 = _row_hit(pos, row)
		var p: Vector2 = Vector2(q.x + b.w * 0.5, q.z + b.h * 0.5)
		if floori(p.y) == row:
			return p
	var mid: Vector3 = _row_hit(pos, b.h / 2)
	return Vector2(mid.x + b.w * 0.5, mid.z + b.h * 0.5)


func lifted_point(pos: Vector2) -> Vector2:
	return board_point(pos + Vector2(0, -_ppu * 0.45))


func screen_point(p: Vector2) -> Vector2:
	return _project(world(p, floor_at(p.y)))


func cell_center(c: Vector2i) -> Vector2:
	return _project(world(PantryStage.center_of(c), floor_y(c.y) + 0.2))


# What happened

func on_merge(c: Vector2i, from_pos: Vector2) -> void:
	if Tokens.reduce_motion:
		flash(c)
		_dirty = true
		return
	var a: Anim = Anim.new()
	a.from = PantryStage.center_of(c)
	a.pop = true
	a.dur = Tokens.dur("slow") * 1.1
	a.merge_from = from_pos
	anims[c] = a
	_impacts[c] = true
	_dirty = true


func on_spawn(c: Vector2i) -> void:
	super(c)
	_dirty = true


## A little flour where a thrown item touches down.
func on_land(c: Vector2i) -> void:
	if float(_params["particles"]) < Graphics.DUST_FROM:
		return
	_scatter(PantryStage.center_of(c), "Grain", Color.WHITE, 8, 0.04)


func refresh() -> void:
	_dirty = true


func crate_idle() -> bool:
	return super() and bool(_params["idle"])


func is_busy() -> bool:
	if super():
		return true
	for p: Particle in _particles:
		if p.life > 0.0:
			return true
	return fx.trauma > 0.0 or _dirty


func burst(at: Vector2, chain: int, n: int) -> void:
	if Tokens.reduce_motion:
		return
	var kind: String = "gold" if chain < 0 else game.bal.chains[chain].title
	_scatter(at, kind, Color("#f2c14e") if chain < 0 else game.bal.chains[chain].colour, n, 0.25)


func _scatter(at: Vector2, kind: String, col: Color, n: int, height: float) -> void:
	var count: int = maxi(2, int(round(float(n) * float(_params["particles"]))))
	var base: Vector3 = world(at, floor_at(at.y) + height)
	for i: int in count:
		var p: Particle = _free_particle()
		var ang: float = TAU * (float(i) + _rng.randf() * 0.6) / float(count)
		var out: Vector3 = Vector3(cos(ang), 0.0, sin(ang))
		p.pos = base + out * 0.1
		p.max_life = _rng.randf_range(0.45, 0.8)
		p.life = p.max_life
		p.grow = 0.0
		match kind:
			"Grain":
				p.vel = out * _rng.randf_range(0.6, 1.2) + Vector3(0, _rng.randf_range(0.8, 1.4), 0)
				p.gravity = -1.2
				p.color = Color("#fff8ea") if i % 2 == 0 else Color("#f3e2c4")
				p.size = _rng.randf_range(0.07, 0.12)
				p.grow = 0.25
			"Berry":
				p.vel = out * _rng.randf_range(1.0, 1.8) + Vector3(0, _rng.randf_range(1.6, 2.4), 0)
				p.gravity = -7.0
				p.color = col if i % 3 != 0 else Color(FoodMeshes.JAM, 1.0)
				p.size = _rng.randf_range(0.05, 0.08)
			"Dairy":
				p.vel = out * _rng.randf_range(0.9, 1.6) + Vector3(0, _rng.randf_range(1.6, 2.2), 0)
				p.gravity = -7.0
				p.color = Color("#f7fbff") if i % 2 == 0 else Color("#cfe3f2")
				p.size = _rng.randf_range(0.05, 0.08)
			"Leaf":
				p.vel = out * _rng.randf_range(0.7, 1.3) + Vector3(0, _rng.randf_range(1.0, 1.6), 0)
				p.gravity = -2.5
				p.color = FoodMeshes.GREEN if i % 2 == 0 else FoodMeshes.DARK_GREEN
				p.size = _rng.randf_range(0.06, 0.09)
			"Bean":
				p.vel = out * _rng.randf_range(0.2, 0.5) + Vector3(0, _rng.randf_range(0.6, 1.0), 0)
				p.gravity = 0.4
				p.color = Color(0.92, 0.9, 0.88, 0.85)
				p.size = _rng.randf_range(0.08, 0.12)
				p.grow = 0.35
			_:
				p.vel = out * _rng.randf_range(0.8, 1.6) + Vector3(0, _rng.randf_range(1.2, 2.0), 0)
				p.gravity = -5.0
				p.color = col if i % 2 == 0 else Color("#fff3dc")
				p.size = _rng.randf_range(0.05, 0.08)
	_dirty = true


func _free_particle() -> Particle:
	var best: Particle = _particles[0]
	for p: Particle in _particles:
		if p.life <= 0.0:
			return p
		if p.life < best.life:
			best = p
	return best


# Each frame

func advance(delta: float) -> void:
	for c: Vector2i in _impacts.keys():
		if not anims.has(c):
			_impacts.erase(c)
			continue
		var a: Anim = anims[c]
		if (a.t + delta) / a.dur >= IMPACT:
			_impacts.erase(c)
			_impact(c)
	super(delta)
	for p: Particle in _particles:
		if p.life <= 0.0:
			continue
		p.life -= delta
		p.vel.y += p.gravity * delta
		p.vel *= pow(0.2, delta)
		p.pos += p.vel * delta
	_dirty = true


func _impact(c: Vector2i) -> void:
	var b: MergeBoard = game.board
	if not b.is_item(c):
		return
	var t: int = b.tier_at(c)
	burst(PantryStage.center_of(c), b.chain_at(c), 10 + 2 * t)
	if bool(_params["stop"]):
		fx.hit_stop(0.025 + 0.012 * float(t))
	if t >= 3:
		fx.add_trauma(0.22 + 0.08 * float(t - 3))


func _process(_delta: float) -> void:
	if _dirty or board.dragging or fx.trauma > 0.0:
		_sync()
		_dirty = false
		_idle_frames = 0
		_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	else:
		_idle_frames += 1
		if _idle_frames == 3:
			_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _begin() -> void:
	for k: int in _items:
		_counts[k] = 0
	for s: int in SHAPES:
		_badge_counts[s] = 0
	_labels.clear()


func _end() -> void:
	for k: int in _items:
		(_items[k] as MultiMeshInstance3D).multimesh.visible_instance_count = int(_counts.get(k, 0))
	for s: int in SHAPES:
		_badges[s].multimesh.visible_instance_count = _badge_counts[s]


func _put_item(chain: int, tier: int, at: Vector3, scale: Vector3, with_badge: bool) -> void:
	var mi: MultiMeshInstance3D = _item_multi(chain, tier)
	var key: int = chain * 100 + tier
	var n: int = int(_counts.get(key, 0))
	if n >= MAX_ITEMS:
		return
	mi.multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(scale), at))
	_counts[key] = n + 1
	if not with_badge or scale.x < 0.5:
		return
	var shape: int = game.bal.chains[chain].shape
	var bn: int = _badge_counts[shape]
	if bn >= MAX_ITEMS:
		return
	var cb: Basis = _cam.global_transform.basis
	var r: float = BADGE_R * Tokens.text_scale
	var spot: Vector3 = at + Vector3(BADGE_SPOT.x * scale.x, BADGE_SPOT.y, BADGE_SPOT.z * scale.z)
	var face: Basis = Basis(cb.x, cb.z, -cb.y) * Basis.from_scale(Vector3(r, r * 0.25, r))
	_badges[shape].multimesh.set_instance_transform(bn, Transform3D(face, spot))
	_badge_counts[shape] = bn + 1
	var centre: Vector3 = spot + cb.z * (r * 0.1)
	_labels.append([_project(centre), tier, r * _ppu])


func _sync() -> void:
	var b: MergeBoard = game.board
	_begin()
	var shadow_n: int = 0
	var shade: MultiMesh = _shadows.multimesh
	var shake: Vector3 = fx.shake()
	_cam.h_offset = shake.x
	_cam.v_offset = shake.y
	_cam.rotation = Vector3(-deg_to_rad(PITCH), 0, deg_to_rad(shake.z))
	var takes: Array[Vector2i] = merge_targets()
	var hover: Vector2i = hover_cell()
	var pulse: float = target_pulse()
	shadow_n = _glows(shadow_n, takes, hover, pulse)
	var drag_from: Vector2i = board.press if board.dragging else NO_CELL
	for y: int in b.h:
		for x: int in b.w:
			var c: Vector2i = Vector2i(x, y)
			var ch: int = b.chain_at(c)
			if ch == MergeBoard.CRATE:
				_place_crate(c)
				shade.set_instance_transform(shadow_n, _shadow_xf(world(PantryStage.center_of(c), floor_y(y)), 1.05, 0.0))
				shade.set_instance_color(shadow_n, Color(0.14, 0.08, 0.04, 0.45))
				shadow_n += 1
				continue
			if ch < 0 or c == drag_from:
				continue
			var pose: Dictionary = item_pose(c)
			var p: Vector2 = pose["pos"]
			var lift: float = float(pose["lift"])
			var s: float = float(pose["scale"])
			var sq: float = float(pose["squash"])
			var tier: int = b.tier_at(c)
			if c == spot_cell:
				s *= 1.0 + 0.14 * fx.spotlight()
			if c == board.held:
				lift += 0.06
				s *= 1.08
			elif not Tokens.reduce_motion and takes.has(c):
				s *= 1.0 + 0.05 * pulse + (0.08 * snap_k if c == hover else 0.0)
			elif c == board.press and not board.dragging:
				sq *= 0.92
			var floor_h: float = floor_at(p.y)
			if anims.has(c) and (anims[c] as Anim).pop:
				var a: Anim = anims[c]
				var k: float = clampf(a.t / a.dur, 0.0, 1.0)
				if a.merge_from.x > -50.0 and k < IMPACT and tier > 0:
					var kk: float = k / IMPACT
					var e: float = kk * kk
					var from_p: Vector2 = a.merge_from.lerp(PantryStage.center_of(c), e)
					var hop: float = 0.25 * sin(PI * kk)
					var squeeze: float = 1.0 - 0.18 * e
					_put_item(ch, tier - 1, world(from_p, floor_at(from_p.y) + hop), Vector3(squeeze, 1.0 / squeeze, squeeze), false)
					_put_item(ch, tier - 1, world(PantryStage.center_of(c), floor_h), Vector3(1.0 / squeeze, squeeze, 1.0 / squeeze), true)
					shadow_n = _add_shadow(shadow_n, world(from_p, floor_at(from_p.y)), 0.8, hop)
					shadow_n = _add_shadow(shadow_n, world(PantryStage.center_of(c), floor_h), 0.8, 0.0)
					continue
				var kp: float = clampf((k - (IMPACT if a.merge_from.x > -50.0 else 0.0)) / (1.0 - (IMPACT if a.merge_from.x > -50.0 else 0.0)), 0.0, 1.0)
				s = lerpf(0.55, 1.0, EffectsClock.pop(kp))
				sq = 1.0 + 0.16 * float(_params["squash"]) * sin(kp * TAU) * (1.0 - kp)
			var at: Vector3 = world(p, floor_h + lift)
			_put_item(ch, tier, at, Vector3(s / sqrt(sq), s * sq, s / sqrt(sq)), true)
			shadow_n = _add_shadow(shadow_n, world(p, floor_h), 0.8 * s, lift)
	if board.dragging and b.is_item(board.press):
		var dp: Vector2 = drag_point()
		var fh: float = floor_at(dp.y)
		var up: float = LIFT_DRAG * lift_k
		_put_item(b.chain_at(board.press), b.tier_at(board.press), world(dp, fh + up), Vector3.ONE * lerpf(1.0, 1.15, lift_k), true)
		# The sun stands to the left, so the shadow slides right and back as the item rises.
		shadow_n = _add_shadow(shadow_n, world(dp + Vector2(0.18, -0.06) * lift_k, fh), 1.15, up * 0.5)
	for g: Ghost in ghosts:
		var k2: float = clampf(g.t / g.dur, 0.0, 1.0)
		var end: Vector2 = Vector2((float(maxi(g.slot, 0)) + 0.5) / 3.0 * float(b.w), -1.2)
		# A pop on the spot first, then off to the ticket.
		var ready_k: float = minf(1.0, k2 / 0.3)
		var fly: float = clampf((k2 - 0.25) / 0.75, 0.0, 1.0)
		var gp: Vector2 = g.pos.lerp(end, fly * fly)
		var gy: float = floor_at(g.pos.y) + 0.15 * sin(PI * ready_k) + 1.8 * sin(PI * 0.5 * fly) + 0.2 * sin(PI * fly)
		_put_item(g.chain, g.tier, world(gp, gy), Vector3.ONE * (lerpf(1.0, 0.35, fly) + 0.2 * sin(PI * ready_k)), false)
	shade.visible_instance_count = shadow_n
	_end()
	_sync_pads()
	_sync_fx()
	_overlay.queue_redraw()


## Soft light on cells, drawn under the shadows: matches for the held item, the crate when it has
## something to give, a new item's spotlight, and the fades of reduce motion.
func _glows(n: int, takes: Array[Vector2i], hover: Vector2i, pulse: float) -> int:
	var hl: Color = palette.get("highlight", Collection.HIGHLIGHT)
	for c: Vector2i in takes:
		n = _add_glow(n, c, Color(hl, (0.95 if c == hover else 0.6) * pulse), 1.55 if c == hover else 1.35)
	var crate_cell: Vector2i = game.bal.crate_cell
	if crate_refused > 0.0:
		n = _add_glow(n, crate_cell, Color(REFUSED, 0.9 * crate_refused / REFUSE_TIME), 1.7)
	elif crate_ready():
		n = _add_glow(n, crate_cell, Color(GOLD, 0.8 if not crate_idle() else 0.7 + 0.2 * sin(clock * TAU / 2.4)), 1.7)
	var spot: float = fx.spotlight()
	if spot > 0.0 and spot_cell.x >= 0:
		n = _add_glow(n, spot_cell, Color(GOLD, spot), 2.3)
	for c: Vector2i in fades:
		n = _add_glow(n, c, Color(GOLD, fade_k(c)), 1.5)
	return n


func _add_glow(n: int, c: Vector2i, col: Color, width: float) -> int:
	var shade: MultiMesh = _shadows.multimesh
	if n >= shade.instance_count:
		return n
	shade.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(width, 1.0, width)), world(PantryStage.center_of(c), floor_y(c.y) + 0.028)))
	shade.set_instance_color(n, col)
	return n + 1


func _shadow_xf(at: Vector3, width: float, height: float) -> Transform3D:
	var k: float = clampf(1.0 - height * 0.6, 0.4, 1.0)
	return Transform3D(Basis.from_scale(Vector3(width * k, 1.0, width * k * 0.9)), at + Vector3(0, 0.004, 0.03))


func _add_shadow(n: int, at: Vector3, width: float, height: float) -> int:
	var shade: MultiMesh = _shadows.multimesh
	if n >= shade.instance_count:
		return n
	shade.set_instance_transform(n, _shadow_xf(at, width, height))
	shade.set_instance_color(n, Color(0.14, 0.08, 0.04, 0.42 * clampf(1.0 - height * 0.9, 0.25, 1.0)))
	return n + 1


func _place_crate(c: Vector2i) -> void:
	var at: Vector3 = world(PantryStage.center_of(c), floor_y(c.y))
	at.x += crate_shake()
	var sq: float = crate_squash_k()
	_crate.transform = Transform3D(Basis.from_scale(Vector3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq))), at)
	var open: float = 0.0
	if crate_squash > 0.0:
		# Flies open, falls shut and bounces once.
		var k: float = 1.0 - crate_squash / Tokens.dur("slow")
		open = sin(PI * minf(1.0, k / 0.62)) + 0.18 * sin(PI * clampf((k - 0.62) / 0.38, 0.0, 1.0))
	_lid.rotation = Vector3(-0.95 * open, 0, 0)
	_crate.material_override = _mat_dim if game.energy <= 0 else _mat
	_lid.material_override = _crate.material_override


func _sync_pads() -> void:
	var mm: MultiMesh = _pads.multimesh
	var n: int = 0
	var hl: Color = palette.get("highlight", Collection.HIGHLIGHT)
	var pulse: float = target_pulse()
	for c: Vector2i in merge_targets():
		n = _pad(mm, n, c, Color(hl, pulse), 1.0)
	var hover: Vector2i = hover_cell()
	if hover.x >= 0 and hover != board.press:
		var ok: bool = game.board.can_merge(board.press, hover)
		n = _pad(mm, n, hover, Color(hl if ok else palette.get("focus", Tokens.INK), 1.0 if ok else 0.55), 1.0 + (0.12 * snap_k if ok else 0.0))
	if board.held.x >= 0 and not board.dragging:
		n = _pad(mm, n, board.held, Color(Ui.col("primary"), 1.0), 1.0)
	if board.keyboard_active and board.has_focus():
		n = _pad(mm, n, board.cursor, Color(palette.get("focus", Tokens.INK), 1.0), 1.06)
	if board.tip_kind != "" and not board.dragging and board.held.x < 0:
		for c2: Vector2i in board.tip_cells:
			n = _pad(mm, n, c2, Color(Ui.col("primary"), pulse * 0.8), 1.0)
	mm.visible_instance_count = n


func _pad(mm: MultiMesh, n: int, c: Vector2i, col: Color, s: float) -> int:
	if n >= mm.instance_count:
		return n
	var at: Vector3 = world(PantryStage.center_of(c), floor_y(c.y) + 0.034)
	mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(s, 1.0, s)), at))
	mm.set_instance_color(n, col)
	return n + 1


func _sync_fx() -> void:
	var mm: MultiMesh = _fx.multimesh
	var n: int = 0
	for p: Particle in _particles:
		if p.life <= 0.0:
			continue
		var k: float = p.life / p.max_life
		var s: float = p.size * (1.0 + p.grow * (1.0 - k)) * (0.5 + 0.5 * k)
		mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * s), p.pos))
		mm.set_instance_color(n, Color(p.color, p.color.a * clampf(k * 1.6, 0.0, 1.0)))
		n += 1
	mm.visible_instance_count = n
	var rm: MultiMesh = _rings.multimesh
	var rn: int = 0
	for ring: Vector3 in rings:
		if rn >= rm.instance_count:
			break
		var k2: float = ring.z / Tokens.dur("slow")
		var at: Vector3 = world(Vector2(ring.x, ring.y), floor_at(ring.y) + 0.03)
		rm.set_instance_transform(rn, Transform3D(Basis.from_scale(Vector3.ONE * (0.8 + 1.0 * k2)), at))
		rm.set_instance_color(rn, Color(GOLD, 1.0 - k2))
		rn += 1
	rm.visible_instance_count = rn


# The overlay: step numbers, the crate's energy mark and the first-run pointer

## Rounds the corners of the 3D view so it sits on the page like the panels round it.
func _draw_corners() -> void:
	var r: float = float(Tokens.RADIUS_CARD)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var at: Vector2 = corner * size
		var inward: Vector2 = Vector2.ONE - corner * 2.0
		var pts: PackedVector2Array = PackedVector2Array([at - inward])
		for i: int in 9:
			var a: float = PI * 0.5 * float(i) / 8.0
			pts.append(at + inward * (Vector2(r, r) - Vector2(sin(a), cos(a)) * r - (Vector2.ONE if i == 0 or i == 8 else Vector2.ZERO)))
		_overlay.draw_colored_polygon(pts, Ui.col("bg"))


func _draw_overlay() -> void:
	_draw_corners()
	var font: Font = get_theme_default_font()
	for l: Array in _labels:
		var at: Vector2 = l[0]
		var r: float = float(l[2])
		var fs: int = maxi(8, int(r * 1.25))
		_overlay.draw_string(font, at + Vector2(-r, fs * 0.36), str(int(l[1]) + 1), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Tokens.INK)
	var crate_cell: Vector2i = game.bal.crate_cell
	if game.board.chain_at(crate_cell) == MergeBoard.CRATE:
		var top: Vector3 = world(PantryStage.center_of(crate_cell), floor_y(crate_cell.y) + 0.42) + Vector3(0.33 + crate_shake(), 0, 0.05)
		var bp: Vector2 = _project(top)
		var glow: float = crate_glow / GLOW_TIME
		if glow > 0.0:
			_overlay.draw_circle(bp, _ppu * (0.16 + 0.12 * glow), Color(GOLD, 0.45 * glow))
		draw_crate_mark(_overlay, bp, _ppu * 0.15, font)
	if board.keyboard_active and board.has_focus():
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = palette.get("focus", Tokens.INK)
		sb.set_border_width_all(5)
		sb.set_corner_radius_all(16)
		_overlay.draw_style_box(sb, cell_rect(board.cursor).grow(4))
	_draw_tip()


func _draw_tip() -> void:
	if board.tip_kind == "" or board.tip_cells.is_empty() or board.dragging or board.held.x >= 0:
		return
	var u: float = _ppu
	var bob: float = 0.0 if Tokens.reduce_motion else sin(clock * 4.0) * u * 0.08
	var top_of: Callable = func(c: Vector2i) -> Vector2:
		return _project(world(PantryStage.center_of(c), floor_y(c.y) + _item_height(c) + 0.1))
	if board.tip_kind == Tips.CRATE:
		UiIcons.draw(_overlay, "pointer", top_of.call(board.tip_cells[0]) + Vector2(0, -u * 0.3 + bob), u * 0.5, Ui.col("primary"))
	elif board.tip_kind == Tips.MERGE and board.tip_cells.size() >= 2:
		var a: Vector2 = top_of.call(board.tip_cells[0])
		var b: Vector2 = top_of.call(board.tip_cells[1])
		if Tokens.reduce_motion:
			UiIcons.draw(_overlay, "pointer", a + Vector2(0, -u * 0.3), u * 0.45, Ui.col("primary"))
			UiIcons.draw(_overlay, "pointer", b + Vector2(0, -u * 0.3), u * 0.45, Ui.col("primary"))
			return
		var k: float = fmod(clock, 1.8) / 1.8
		var move: float = clampf((k - 0.15) / 0.6, 0.0, 1.0)
		var p: Vector2 = a.lerp(b, 1.0 - pow(1.0 - move, 2.0))
		var alpha: float = clampf(minf(k / 0.1, (1.0 - k) / 0.1), 0.0, 1.0)
		_overlay.draw_dashed_line(a, b, Color(Ui.col("primary"), 0.6 * alpha), 6.0, 14.0, true, true)
		UiIcons.draw(_overlay, "hand", p, u * 0.6, Color(Ui.col("primary"), alpha))


# For tests and the perf tool

func mesh_node_count() -> int:
	var n: int = 0
	for node: Node in _world.find_children("*", "GeometryInstance3D", true, false):
		if node is MeshInstance3D or node is MultiMeshInstance3D:
			n += 1
	return n


func material_count() -> int:
	var seen: Dictionary = {}
	for node: Node in _world.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = node as GeometryInstance3D
		if gi.material_override != null:
			seen[gi.material_override.get_instance_id()] = true
	return seen.size()


func force_sync() -> void:
	_sync()


func camera() -> Camera3D:
	return _cam
