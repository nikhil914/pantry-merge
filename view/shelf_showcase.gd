class_name ShelfShowcase
extends MiniStage
## One family on a shelf plank in 3D: the items made so far on plates, the rest as dark shapes.

var chain: MergeChain
var found: Discovery
var chain_index: int = 0


func _ready() -> void:
	custom_minimum_size = Vector2(0, 190)
	var n: int = chain.tiers.size()
	_build(24.0, float(n) + 0.6)
	_plank(float(n) + 0.4, 1.0)
	var dark: StandardMaterial3D = StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(Ui.col("muted"), 1.0).darkened(0.35)
	var plate: ArrayMesh = _plate_mesh()
	for t: int in n:
		var x: float = float(t) - float(n - 1) * 0.5
		_mesh(plate, Vector3(x, 0, 0))
		var known: bool = found.has(chain_index, t)
		var mi: MeshInstance3D = _mesh(FoodMeshes.mesh(chain, t), Vector3(x, 0.03, 0), null if known else dark)
		mi.scale = Vector3.ONE * 0.95


func _plate_mesh() -> ArrayMesh:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	var plate: Color = palette.get("plate", Color("#fbf6ee"))
	var rim: Color = palette.get("rim", Color("#e3d6c3"))
	MeshKit.chamfer_cylinder(b, Transform3D.IDENTITY, 0.44, 0.03, 0.01, plate, 18)
	MeshKit.ring(b, Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0)), 0.42, 0.018, rim, 22, 4)
	return b.commit()
