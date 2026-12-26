class_name FoodSprites
extends RefCounted
## Painted foods from art/items, one 256x256 PNG per item, named by ItemArt.art_id. The flat icons draw
## them as they are; the 3D scenes stand them up as cut-outs that face the camera.
## An item without a picture falls back to its drawn shape and its clay model.

const FOLDER: String = "res://art/items/"
## Largest cut-out in world units. Taller ones would cover the food in the row behind.
const MAX_SIZE: Vector2 = Vector2(0.84, 0.76)
## Tap height of a cut-out on the board, as if it were a solid food filling its cell.
const TAP_HEIGHT: float = 0.42
## Pictures are unlit, so the dark theme takes a little off them.
const DARK_TINT: Color = Color(0.88, 0.86, 0.85)

static var _textures: Dictionary = {}
static var _flats: Dictionary = {}
static var _areas: Dictionary = {}


static func has(id: String) -> bool:
	return texture(id) != null


static func texture(id: String) -> Texture2D:
	if not _textures.has(id):
		var path: String = FOLDER + id + ".png"
		_textures[id] = load(path) if id != "" and ResourceLoader.exists(path) else null
	return _textures[id]


## The picture's outline in white, to tint for foods not made yet.
static func flat(id: String) -> Texture2D:
	if not _flats.has(id):
		var img: Image = texture(id).get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.clear_mipmaps()
		var data: PackedByteArray = img.get_data()
		for i: int in range(0, data.size(), 4):
			data[i] = 255
			data[i + 1] = 255
			data[i + 2] = 255
		img = Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)
		img.generate_mipmaps()
		_flats[id] = ImageTexture.create_from_image(img)
	return _flats[id]


## The part of the picture that is not empty, in pixels.
static func area(id: String) -> Rect2:
	if not _areas.has(id):
		_areas[id] = Rect2(texture(id).get_image().get_used_rect())
	return _areas[id]


## Size of a cut-out in world units.
static func world_size(id: String) -> Vector2:
	var used: Vector2 = area(id).size
	return used * minf(MAX_SIZE.x / used.x, MAX_SIZE.y / used.y)


## A cut-out facing a camera that looks down by pitch degrees. Its foot is on the floor at z = foot.
static func cutout(id: String, pitch: float, foot: float) -> ArrayMesh:
	var full: Vector2 = texture(id).get_size()
	var used: Rect2 = area(id)
	var span: Vector2 = world_size(id)
	var up: Vector3 = Vector3(0, cos(deg_to_rad(pitch)), -sin(deg_to_rad(pitch))) * span.y
	var base: Vector3 = Vector3(0, 0.012, foot)
	var side: Vector3 = Vector3(span.x * 0.5, 0, 0)
	var a: Vector2 = used.position / full
	var b: Vector2 = used.end / full
	var normal: Vector3 = Vector3(0, sin(deg_to_rad(pitch)), cos(deg_to_rad(pitch)))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([base - side + up, base + side + up, base + side, base - side])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([normal, normal, normal, normal])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Foot position that centres a cut-out in its cell on the board, kept on the cell's floor.
static func board_foot(id: String, pitch: float) -> float:
	return minf(0.4, world_size(id).y * 0.5 / sin(deg_to_rad(pitch)))


## Solid parts write depth, so a held food covers the ones behind it and edges stay soft.
static func material(id: String, dark: bool) -> StandardMaterial3D:
	return _material(texture(id), DARK_TINT if dark else Color.WHITE)


static func flat_material(id: String, col: Color) -> StandardMaterial3D:
	return _material(flat(id), col)


static func _material(tex: Texture2D, tint: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.albedo_texture = tex
	m.albedo_color = tint
	return m
