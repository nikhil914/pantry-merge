class_name MeshKit
extends RefCounted
## Builds the chunky clay shapes of the 3D board in code: rounded boxes, turned shapes (bowls, jars,
## cakes), balls and rings, each with its colour baked into the vertices so one material serves all.
## Units: one cell is 1.0 wide, y is up, the front of the shelf is +z.

## Scales the steps round every curve, for lighter meshes on the lower graphics levels.
static var detail: float = 1.0
const CLAY: Shader = preload("res://view/clay.gdshader")


## The board's one material. tint dims it, for the crate when it is empty.
static func clay(tint: Color = Color.WHITE) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = CLAY
	m.set_shader_parameter("tint", tint)
	return m


## The same paint with a soft shine, for glazes, jars, fruit and china. Clay reads alpha as roughness.
static func satin(c: Color, roughness: float = 0.42) -> Color:
	return Color(c, roughness)


class Builder:
	extends RefCounted
	var verts: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	func vertex(p: Vector3, n: Vector3, c: Color) -> int:
		verts.append(p)
		normals.append(n)
		colors.append(c)
		return verts.size() - 1

	## Adds a triangle, turned so it faces the way its vertex normals point.
	func tri(a: int, b: int, c: int) -> void:
		var face: Vector3 = (verts[b] - verts[a]).cross(verts[c] - verts[a])
		if face.length_squared() < 0.000000000001:
			return
		var n: Vector3 = normals[a] + normals[b] + normals[c]
		if face.dot(n) > 0.0:
			indices.append_array([a, c, b])
		else:
			indices.append_array([a, b, c])

	func quad(a: int, b: int, c: int, d: int) -> void:
		tri(a, b, c)
		tri(a, c, d)

	func triangle_count() -> int:
		return indices.size() / 3

	## Drops faces that look straight down. The cameras always look from above, so nobody sees them.
	func drop_undersides() -> void:
		var kept: PackedInt32Array = PackedInt32Array()
		for i: int in range(0, indices.size(), 3):
			var n: Vector3 = normals[indices[i]] + normals[indices[i + 1]] + normals[indices[i + 2]]
			if n.normalized().y > -0.95:
				kept.append_array([indices[i], indices[i + 1], indices[i + 2]])
		indices = kept

	## Bakes soft shade into the colours: warm and dark at the foot and underneath, a little brighter on top.
	func ambient_occlusion(from: int = 0, strength: float = 0.34) -> void:
		if verts.size() <= from:
			return
		var lo: float = INF
		var hi: float = -INF
		for i: int in range(from, verts.size()):
			lo = minf(lo, verts[i].y)
			hi = maxf(hi, verts[i].y)
		var span: float = maxf(0.001, (hi - lo) * 0.55)
		for i: int in range(from, verts.size()):
			var k: float = clampf((verts[i].y - lo) / span, 0.0, 1.0)
			var shade: float = lerpf(1.0 - strength, 1.0, k * k * (3.0 - 2.0 * k)) * lerpf(0.86, 1.0, normals[i].y * 0.5 + 0.5)
			var c: Color = colors[i]
			var warm: float = 1.0 - shade
			var top: float = 0.06 * k * maxf(0.0, normals[i].y)
			colors[i] = Color(lerpf(c.r * (shade + warm * 0.22), 1.0, top), lerpf(c.g * shade, 1.0, top), lerpf(c.b * (shade - warm * 0.12), 1.0, top), c.a)

	func commit(mesh: ArrayMesh = null) -> ArrayMesh:
		var out: ArrayMesh = mesh if mesh != null else ArrayMesh.new()
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return out


## Lifts a colour a little, because shading darkens everything on the board.
static func lift(c: Color, amount: float = 0.1) -> Color:
	return c.lerp(Color.WHITE, amount)


## Rounded box centred on xf.origin. bevel is the corner radius, segments the steps round each edge.
static func rounded_box(b: Builder, xf: Transform3D, size: Vector3, bevel: float, col: Color, segments: int = 2) -> void:
	var h: Vector3 = size * 0.5
	var r: float = minf(bevel, minf(h.x, minf(h.y, h.z)))
	var s: int = maxi(1, segments if detail >= 0.9 else segments - 1)
	var axes: Array[PackedFloat32Array] = [_rounded_axis(h.x, r, s), _rounded_axis(h.y, r, s), _rounded_axis(h.z, r, s)]
	var inner: Vector3 = h - Vector3(r, r, r)
	for axis: int in 3:
		for sgn: float in [-1.0, 1.0]:
			var u_axis: int = (axis + 1) % 3
			var v_axis: int = (axis + 2) % 3
			var us: PackedFloat32Array = axes[u_axis]
			var vs: PackedFloat32Array = axes[v_axis]
			var start: int = b.verts.size()
			for vi: int in vs.size():
				for ui: int in us.size():
					var p: Vector3 = Vector3.ZERO
					p[axis] = h[axis] * sgn
					p[u_axis] = us[ui]
					p[v_axis] = vs[vi]
					var core: Vector3 = p.clamp(-inner, inner)
					var n: Vector3 = p - core
					if n.length_squared() < 0.0000001:
						n = Vector3.ZERO
						n[axis] = sgn
					n = n.normalized()
					var pos: Vector3 = core + n * r
					b.vertex(xf * pos, (xf.basis * n).normalized(), col)
			var row: int = us.size()
			for vi: int in vs.size() - 1:
				for ui: int in us.size() - 1:
					var a: int = start + vi * row + ui
					b.quad(a, a + 1, a + row + 1, a + row)


static func _rounded_axis(half: float, r: float, s: int) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	for i: int in s + 1:
		out.append(-half + r - r * cos(PI * 0.5 * float(i) / float(s)))
	for i: int in s + 1:
		out.append(half - r + r * cos(PI * 0.5 * float(s - i) / float(s)))
	return out


## Surface of revolution round the y axis. profile holds (radius, height) points from bottom to top.
## Repeat a point to keep a sharp edge there.
## span below a full turn leaves a gap, starting at angle from (0 is right, a quarter turn is the front).
static func lathe(b: Builder, xf: Transform3D, profile: PackedVector2Array, col: Color, sides_full: int = 14, from: float = 0.0, span: float = TAU) -> void:
	var n_pts: int = profile.size()
	if n_pts < 2:
		return
	var sides: int = steps(sides_full, span)
	var pn: PackedVector2Array = PackedVector2Array()
	for i: int in n_pts:
		var acc: Vector2 = Vector2.ZERO
		if i > 0:
			acc += _seg_normal(profile[i - 1], profile[i])
		if i < n_pts - 1:
			var nxt: Vector2 = _seg_normal(profile[i], profile[i + 1])
			if i > 0 and profile[i - 1].distance_to(profile[i]) < 0.00001:
				acc = Vector2.ZERO
			if i < n_pts - 1 and profile[i].distance_to(profile[i + 1]) < 0.00001:
				nxt = Vector2.ZERO
			acc += nxt
		pn.append(acc.normalized() if acc.length_squared() > 0.0 else Vector2(0, 1))
	var start: int = b.verts.size()
	for i: int in n_pts:
		for k: int in sides + 1:
			var a: float = from + span * float(k) / float(sides)
			var dir: Vector3 = Vector3(cos(a), 0.0, sin(a))
			var p: Vector3 = dir * profile[i].x + Vector3(0, profile[i].y, 0)
			var n: Vector3 = dir * pn[i].x + Vector3(0, pn[i].y, 0)
			b.vertex(xf * p, (xf.basis * n).normalized(), col)
	var row: int = sides + 1
	for i: int in n_pts - 1:
		if profile[i].distance_to(profile[i + 1]) < 0.00001:
			continue
		for k: int in sides:
			var a: int = start + i * row + k
			b.quad(a, a + 1, a + row + 1, a + row)


## Steps round part of a circle at the current detail.
static func steps(full: int, span: float = TAU) -> int:
	return maxi(3, int(round(float(full) * detail * span / TAU)))


## Cylinder with a slice missing, for cakes and cheese. cut colours the two cut faces.
static func sliced_cylinder(b: Builder, xf: Transform3D, radius: float, height: float, chamfer: float, col: Color, cut: Color, sides: int, from: float, span: float) -> void:
	var c: float = minf(chamfer, height * 0.5)
	var outline: PackedVector2Array = PackedVector2Array([Vector2(radius, 0), Vector2(radius, height - c), Vector2(radius - c, height), Vector2(0, height)])
	lathe(b, xf, outline, col, sides, from, span)
	for end: int in 2:
		var a: float = from + span * float(end)
		var dir: Vector3 = Vector3(cos(a), 0.0, sin(a))
		var n: Vector3 = (xf.basis * (Vector3(-sin(a), 0.0, cos(a)) * (1.0 if end == 1 else -1.0))).normalized()
		var hub: int = b.vertex(xf * Vector3.ZERO, n, cut)
		var prev: int = -1
		for p: Vector2 in outline:
			var v: int = b.vertex(xf * (dir * p.x + Vector3(0, p.y, 0)), n, cut)
			if prev >= 0:
				b.tri(hub, prev, v)
			prev = v


static func _seg_normal(a: Vector2, c: Vector2) -> Vector2:
	var t: Vector2 = c - a
	if t.length_squared() < 0.0000001:
		return Vector2.ZERO
	return Vector2(t.y, -t.x).normalized()


## Cylinder with softened rims.
static func chamfer_cylinder(b: Builder, xf: Transform3D, radius: float, height: float, chamfer: float, col: Color, sides: int = 14) -> void:
	var c: float = minf(chamfer, minf(radius, height * 0.5))
	var pts: PackedVector2Array = PackedVector2Array([
		Vector2(0, 0), Vector2(radius - c, 0), Vector2(radius - c * 0.3, c * 0.3), Vector2(radius, c),
		Vector2(radius, height - c), Vector2(radius - c * 0.3, height - c * 0.3), Vector2(radius - c, height), Vector2(0, height)])
	lathe(b, xf, pts, col, sides)


## Ball, squashed or stretched by scale.
static func ball(b: Builder, xf: Transform3D, radius: float, col: Color, scale: Vector3 = Vector3.ONE, rings: int = 6, sides: int = 10) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in rings + 1:
		var a: float = -PI * 0.5 + PI * float(i) / float(rings)
		pts.append(Vector2(cos(a) * radius, sin(a) * radius))
	var sx: Transform3D = xf * Transform3D(Basis.from_scale(scale), Vector3.ZERO)
	var start: int = b.verts.size()
	lathe(b, sx, pts, col, sides)
	# A non-uniform scale bends normals; take them from the ellipsoid instead.
	if scale != Vector3.ONE:
		var inv: Transform3D = sx.affine_inverse()
		var nb: Basis = sx.basis.inverse().transposed()
		for i: int in range(start, b.verts.size()):
			var local: Vector3 = inv * b.verts[i]
			if local.length_squared() > 0.0:
				b.normals[i] = (nb * local.normalized()).normalized()


## Capsule lying along x.
static func pill(b: Builder, xf: Transform3D, radius: float, length: float, col: Color, sides: int = 10) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var half: float = maxf(0.0, length * 0.5 - radius)
	for i: int in 5:
		var a: float = -PI * 0.5 + PI * 0.5 * float(i) / 4.0
		pts.append(Vector2(cos(a) * radius, -half + sin(a) * radius))
	for i: int in 5:
		var a: float = PI * 0.5 * float(i) / 4.0
		pts.append(Vector2(cos(a) * radius, half + sin(a) * radius))
	var turn: Transform3D = xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3.ZERO)
	lathe(b, turn, pts, col, sides)


## Ring lying flat, centred on xf.origin.
static func ring(b: Builder, xf: Transform3D, radius: float, thickness: float, col: Color, sides_full: int = 16, around: int = 6) -> void:
	var start: int = b.verts.size()
	var sides: int = steps(sides_full)
	for i: int in sides + 1:
		var a: float = TAU * float(i) / float(sides)
		var dir: Vector3 = Vector3(cos(a), 0.0, sin(a))
		for k: int in around + 1:
			var t: float = TAU * float(k) / float(around)
			var n: Vector3 = dir * cos(t) + Vector3(0, sin(t), 0)
			b.vertex(xf * (dir * radius + n * thickness), (xf.basis * n).normalized(), col)
	var row: int = around + 1
	for i: int in sides:
		for k: int in around:
			var a: int = start + i * row + k
			b.quad(a, a + 1, a + row + 1, a + row)


## Flat prism from a polygon outline (x, z), from y = 0 to height.
static func prism(b: Builder, xf: Transform3D, outline: PackedVector2Array, height: float, col: Color) -> void:
	var n: int = outline.size()
	if n < 3:
		return
	var top_c: int = b.vertex(xf * Vector3(0, height, 0), (xf.basis * Vector3.UP).normalized(), col)
	var top: Array[int] = []
	for p: Vector2 in outline:
		top.append(b.vertex(xf * Vector3(p.x, height, p.y), (xf.basis * Vector3.UP).normalized(), col))
	for i: int in n:
		b.tri(top_c, top[i], top[(i + 1) % n])
	for i: int in n:
		var p0: Vector2 = outline[i]
		var p1: Vector2 = outline[(i + 1) % n]
		var side: Vector2 = (p1 - p0)
		var nrm: Vector3 = (xf.basis * Vector3(side.y, 0, -side.x)).normalized()
		var mid: Vector2 = (p0 + p1) * 0.5
		if Vector2(nrm.x, nrm.z).dot(mid) < 0.0:
			nrm = -nrm
		var a: int = b.vertex(xf * Vector3(p0.x, 0, p0.y), nrm, col)
		var c: int = b.vertex(xf * Vector3(p1.x, 0, p1.y), nrm, col)
		var d: int = b.vertex(xf * Vector3(p1.x, height, p1.y), nrm, col)
		var e: int = b.vertex(xf * Vector3(p0.x, height, p0.y), nrm, col)
		b.quad(a, c, d, e)


## Soft round shadow quad, one unit wide. The material gives it the fading texture.
static func blob_shadow_quad() -> ArrayMesh:
	var b: Builder = Builder.new()
	var c: Color = Color.WHITE
	var p: Array[int] = [
		b.vertex(Vector3(-0.5, 0, -0.5), Vector3.UP, c), b.vertex(Vector3(0.5, 0, -0.5), Vector3.UP, c),
		b.vertex(Vector3(0.5, 0, 0.5), Vector3.UP, c), b.vertex(Vector3(-0.5, 0, 0.5), Vector3.UP, c)]
	b.quad(p[0], p[1], p[2], p[3])
	var mesh: ArrayMesh = ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b.verts
	arrays[Mesh.ARRAY_NORMAL] = b.normals
	arrays[Mesh.ARRAY_COLOR] = b.colors
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_INDEX] = b.indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Radial fade texture for blob shadows and soft pads.
static func radial_texture(size_px: int = 64) -> GradientTexture2D:
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.55, Color(1, 1, 1, 0.65))
	var t: GradientTexture2D = GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = size_px
	t.height = size_px
	return t
