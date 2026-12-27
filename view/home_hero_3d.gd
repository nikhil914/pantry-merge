class_name HomeHero3D
extends MiniStage
## The home screen's crate: it bumps, the lid pops and a loaf hops out, then settles back in.

const LOOP: float = 2.6

var bal: MergeBalance
## Shorter once the home screen also shows Today's specials. The loaf hops lower to stay in view.
var compact: bool = false
var _crate: MeshInstance3D
var _lid: MeshInstance3D
var _loaf: MeshInstance3D
var _shadow: MeshInstance3D
## How high the loaf hops. A picture stands taller than the clay loaf, so it hops lower to stay in view.
var _hop: float = 1.1
var _t: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(0, 230 if compact else 420)
	_build(28.0, 5.6 if not compact else 6.4)
	_cam.position += Vector3(0, 0.5, 0)
	_plank(4.3, 1.7)
	var parts: Array[ArrayMesh] = FoodMeshes.crate(palette)
	_crate = _mesh(parts[0], Vector3(0, 0, 0))
	_lid = MeshInstance3D.new()
	_lid.mesh = parts[1]
	_lid.material_override = _mat
	_lid.position = FoodMeshes.LID_AT
	_crate.add_child(_lid)
	var grain: int = 0
	_loaf = _food(bal.chains[grain], mini(4, bal.chains[grain].tiers.size() - 1), Vector3(0.9, 0, 0.1))
	var side: MeshInstance3D = _food(bal.chains[1], mini(2, bal.chains[1].tiers.size() - 1), Vector3(-1.25, 0, 0.15))
	if not FoodSprites.has(ItemArt.art_id(bal.chains[1].title, mini(2, bal.chains[1].tiers.size() - 1))):
		side.rotation.y = 0.4
	_crate.scale = Vector3.ONE * 1.6
	_loaf.scale = Vector3.ONE * 1.5
	side.scale = Vector3.ONE * 1.4
	_blob(Vector3(0, 0, 0.05), 1.7)
	_blob(Vector3(-1.25, 0, 0.15), 1.2)
	_shadow = _blob(Vector3(1.25, 0, 0.15), 1.4)
	_hop = 0.5 if compact else 1.1
	if FoodSprites.has(ItemArt.art_id(bal.chains[grain].title, mini(4, bal.chains[grain].tiers.size() - 1))):
		_hop = 0.2 if compact else 0.65
	_pose(0.9)
	set_process(not Tokens.reduce_motion)


func _process(delta: float) -> void:
	_t = fmod(_t + delta, LOOP)
	_pose(_t / LOOP)


func _pose(k: float) -> void:
	var bump: float = clampf(k / 0.15, 0.0, 1.0)
	var sq: float = 1.0 - 0.1 * sin(PI * bump)
	_crate.scale = Vector3(1.6 / sqrt(sq), 1.6 * sq, 1.6 / sqrt(sq))
	_lid.rotation.x = -0.9 * sin(PI * clampf(k / 0.3, 0.0, 1.0))
	var hop: float = clampf((k - 0.08) / 0.4, 0.0, 1.0)
	var e: float = 1.0 - pow(1.0 - hop, 3.0)
	_loaf.position = Vector3(lerpf(0.0, 1.25, e), 0.5 * (1.0 - e) + _hop * sin(PI * hop), lerpf(0.0, 0.15, e))
	var land: float = clampf((k - 0.48) / 0.12, 0.0, 1.0)
	var s: float = 1.0 - 0.12 * sin(PI * land)
	_loaf.scale = Vector3(1.5 / sqrt(s), 1.5 * s, 1.5 / sqrt(s))
	_loaf.visible = k > 0.06
	var near: float = clampf(1.0 - _loaf.position.y * 0.6, 0.35, 1.0)
	_shadow.position = Vector3(_loaf.position.x, 0.006, 0.15)
	_shadow.scale = Vector3(1.4 * near, 1.0, 1.1 * near)
	_shadow.visible = _loaf.visible
