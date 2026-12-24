class_name MiniStage
extends SubViewportContainer
## A small 3D scene for menus (the home hero, the recipe shelf), lit like the board.
## It renders only while on screen.

var palette: Dictionary = {}
var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _mat: StandardMaterial3D
var _soft: StandardMaterial3D


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build(pitch_deg: float, view_width: float) -> void:
	if palette.is_empty():
		palette = Collection.palette(Collection.DEFAULTS, Tokens.dark)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	_world = Node3D.new()
	_vp.add_child(_world)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_cam.size = view_width
	_cam.rotation = Vector3(-deg_to_rad(pitch_deg), 0, 0)
	_cam.position = _cam.basis.z * 10.0
	_vp.add_child(_cam)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	_world.add_child(sun)
	sun.look_at_from_position(Vector3(-4.5, 8.0, 5.5), Vector3.ZERO, Vector3.UP)
	sun.light_color = Color("#fff1dc")
	sun.light_energy = 1.25 if Tokens.dark else 1.5
	var we: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff6ea")
	env.ambient_light_energy = 0.34 if Tokens.dark else 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	_world.add_child(we)
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true
	_mat.roughness = 0.72
	_mat.metallic_specular = 0.4
	_mat.rim_enabled = true
	_mat.rim = 0.3
	_mat.rim_tint = 0.5


func _mesh(m: Mesh, at: Vector3, mat: Material = null) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat if mat != null else _mat
	mi.position = at
	_world.add_child(mi)
	return mi


## Soft round shadow under something standing on the plank.
func _blob(at: Vector3, width: float, strength: float = 0.4) -> MeshInstance3D:
	if _soft == null:
		_soft = StandardMaterial3D.new()
		_soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_soft.albedo_texture = MeshKit.radial_texture()
		_soft.albedo_color = Color(0.14, 0.08, 0.04, strength)
	var mi: MeshInstance3D = _mesh(MeshKit.blob_shadow_quad(), at + Vector3(0, 0.006, 0), _soft)
	mi.scale = Vector3(width, 1.0, width * 0.85)
	return mi


func _plank(width: float, depth: float) -> MeshInstance3D:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.rounded_box(b, Transform3D(Basis.IDENTITY, Vector3(0, -0.06, 0)), Vector3(width, 0.12, depth), 0.04, palette.get("wood", Color("#c99a66")), 1)
	b.ambient_occlusion(0, 0.15)
	return _mesh(b.commit(), Vector3.ZERO)
