extends Reference
class_name MeshUtils

# Shared mesh helpers for batching, mesh quantization and winding-safe boxes.
# Godot 3.6.3 stores mesh arrays as 32-bit floats, so quantization snaps the
# values to a 16-bit style grid before indexing. This makes the vertex data
# compact and removes duplicate vertices.

const POSITION_STEP := 1.0 / 64.0
const NORMAL_STEP := 1.0 / 127.0
const UV_STEP := 1.0 / 1024.0


static func quantize_position(value: Vector3) -> Vector3:
	return Vector3(
		round(value.x / POSITION_STEP) * POSITION_STEP,
		round(value.y / POSITION_STEP) * POSITION_STEP,
		round(value.z / POSITION_STEP) * POSITION_STEP
	)


static func quantize_normal(value: Vector3) -> Vector3:
	var snapped := Vector3(
		round(value.x / NORMAL_STEP) * NORMAL_STEP,
		round(value.y / NORMAL_STEP) * NORMAL_STEP,
		round(value.z / NORMAL_STEP) * NORMAL_STEP
	)
	if snapped.length_squared() < 0.0001:
		return Vector3.UP
	return snapped.normalized()


static func quantize_uv(value: Vector2) -> Vector2:
	return Vector2(
		round(value.x / UV_STEP) * UV_STEP,
		round(value.y / UV_STEP) * UV_STEP
	)


static func new_surface_tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color, xform: Transform) -> void:
	var transformed_normal := quantize_normal(xform.basis.xform(normal).normalized())
	var points := [a, b, c, a, c, d]
	var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]
	for index in range(6):
		st.add_normal(transformed_normal)
		st.add_uv(quantize_uv(uvs[index]))
		st.add_color(color)
		st.add_vertex(quantize_position(xform.xform(points[index])))


static func add_box(st: SurfaceTool, size: Vector3, xform: Transform, color: Color = Color(1, 1, 1, 1)) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	# +X
	_add_quad(st, Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(1, 0, 0), color, xform)
	# -X
	_add_quad(st, Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz), Vector3(-1, 0, 0), color, xform)
	# +Y
	_add_quad(st, Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3(0, 1, 0), color, xform)
	# -Y
	_add_quad(st, Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz), Vector3(0, -1, 0), color, xform)
	# +Z
	_add_quad(st, Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), Vector3(0, 0, 1), color, xform)
	# -Z
	_add_quad(st, Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(0, 0, -1), color, xform)


static func add_cylinder(st: SurfaceTool, radius: float, height: float, segments: int, xform: Transform, color: Color = Color(1, 1, 1, 1)) -> void:
	var half_height := height * 0.5
	var basis := xform.basis
	var top_normal := quantize_normal(basis.xform(Vector3.UP).normalized())
	var bottom_normal := quantize_normal(basis.xform(Vector3.DOWN).normalized())
	for i in range(segments):
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var radial0 := Vector3(cos(a0), 0.0, sin(a0))
		var radial1 := Vector3(cos(a1), 0.0, sin(a1))
		var b0 := radial0 * radius + Vector3.DOWN * half_height
		var b1 := radial1 * radius + Vector3.DOWN * half_height
		var t0 := radial0 * radius + Vector3.UP * half_height
		var t1 := radial1 * radius + Vector3.UP * half_height
		var n0 := quantize_normal(basis.xform(radial0).normalized())
		var n1 := quantize_normal(basis.xform(radial1).normalized())
		# Side quad: b1, b0, t0 and b1, t0, t1 (outward winding).
		var side_points := [b1, b0, t0, b1, t0, t1]
		var side_normals := [n1, n0, n0, n1, n0, n1]
		var side_uvs := [Vector2(1, 1), Vector2(0, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 0)]
		for k in range(6):
			st.add_normal(side_normals[k])
			st.add_uv(quantize_uv(side_uvs[k]))
			st.add_color(color)
			st.add_vertex(quantize_position(xform.xform(side_points[k])))
		# Top cap (+Y): center, t1, t0.
		st.add_normal(top_normal)
		st.add_uv(Vector2(0.5, 0.5))
		st.add_color(color)
		st.add_vertex(quantize_position(xform.xform(Vector3(0.0, half_height, 0.0))))
		st.add_normal(top_normal)
		st.add_uv(Vector2(0.5, 0.5))
		st.add_color(color)
		st.add_vertex(quantize_position(xform.xform(t1)))
		st.add_normal(top_normal)
		st.add_uv(Vector2(0.5, 0.5))
		st.add_color(color)
		st.add_vertex(quantize_position(xform.xform(t0)))
		# Bottom cap (-Y): center, b0, b1.
		st.add_normal(bottom_normal)
		st.add_uv(Vector2(0.5, 0.5))
		st.add_color(color)
		st.add_vertex(quantize_position(xform.xform(Vector3(0.0, -half_height, 0.0))))
		st.add_normal(bottom_normal)
		st.add_uv(Vector2(0.5, 0.5))
		st.add_color(color)
		st.add_vertex(quantize_position(xform.xform(b0)))
		st.add_normal(bottom_normal)
		st.add_uv(Vector2(0.5, 0.5))
		st.add_color(color)
		st.add_vertex(quantize_position(xform.xform(b1)))


static func finish(st: SurfaceTool, material: Material, quantize_index: bool = true) -> ArrayMesh:
	st.generate_tangents()
	if quantize_index:
		st.index()
	st.set_material(material)
	return st.commit()


static func append_mesh_surface(st: SurfaceTool, mesh: Mesh, surface: int, xform: Transform, color_override = null) -> int:
	if mesh == null or surface < 0 or surface >= mesh.get_surface_count():
		return 0
	if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
		return 0
	var arrays = mesh.surface_get_arrays(surface)
	if arrays == null or arrays.size() <= Mesh.ARRAY_VERTEX:
		return 0
	var vertices = arrays[Mesh.ARRAY_VERTEX]
	if vertices == null or vertices.size() == 0:
		return 0
	var normals = arrays[Mesh.ARRAY_NORMAL] if arrays.size() > Mesh.ARRAY_NORMAL else null
	var uvs = arrays[Mesh.ARRAY_TEX_UV] if arrays.size() > Mesh.ARRAY_TEX_UV else null
	var colors = arrays[Mesh.ARRAY_COLOR] if arrays.size() > Mesh.ARRAY_COLOR else null
	var indices = arrays[Mesh.ARRAY_INDEX] if arrays.size() > Mesh.ARRAY_INDEX else null
	var has_indices: bool = indices != null and indices.size() > 0
	var count: int = indices.size() if has_indices else vertices.size()
	var basis := xform.basis
	for step in range(count):
		var vertex_index := int(indices[step]) if has_indices else step
		var vertex: Vector3 = vertices[vertex_index]
		var normal := Vector3.UP
		if normals != null and vertex_index < normals.size():
			normal = normals[vertex_index]
		var uv := Vector2.ZERO
		if uvs != null and vertex_index < uvs.size():
			uv = uvs[vertex_index]
		var color := Color(1, 1, 1, 1)
		if colors != null and vertex_index < colors.size():
			color = colors[vertex_index]
		if color_override != null:
			color = color_override
		st.add_normal(quantize_normal(basis.xform(normal).normalized()))
		st.add_uv(quantize_uv(uv))
		st.add_color(color)
		st.add_vertex(quantize_position(xform.xform(vertex)))
	return count


static func make_vertex_color_material(roughness: float = 0.9, metallic: float = 0.0) -> SpatialMaterial:
	var material := SpatialMaterial.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = roughness
	material.metallic = metallic
	return material


static func make_standard_material(color: Color, roughness: float = 0.85, metallic: float = 0.0) -> SpatialMaterial:
	var material := SpatialMaterial.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material
