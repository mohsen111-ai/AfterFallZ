## Batches flat-shaded geometry into a single surface for each static group.
extends RefCounted

const KIT: MeshLibrary = preload("res://art/kenney.res")

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	_vertices.append(a)
	_vertices.append(b)
	_vertices.append(c)
	for i in 3:
		_normals.append(n)
		_colors.append(color)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	tri(a, b, c, color)
	tri(c, d, a, color)


func box(center: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	var x := basis.x * size.x * 0.5
	var y := basis.y * size.y * 0.5
	var z := basis.z * size.z * 0.5
	for axes in [[x, y, z], [z, x, y], [y, z, x]]:
		var u: Vector3 = axes[0]
		var v: Vector3 = axes[1]
		var w: Vector3 = axes[2]
		var front := center + w
		var back := center - w
		quad(front - u - v, front - u + v, front + u + v, front + u - v, color)
		quad(back + u - v, back + u + v, back - u + v, back - u - v, color)


func beam(a: Vector3, b: Vector3, radius: float, color: Color, top := -1.0, sides := 6) -> void:
	if top < 0:
		top = radius
	var axis := (b - a).normalized()
	var arm := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP).normalized()
	for i in sides:
		var u := arm.rotated(axis, i * TAU / sides)
		var v := arm.rotated(axis, (i + 1) * TAU / sides)
		quad(a + u * radius, b + u * top, b + v * top, a + v * radius, color)
		tri(b, b + v * top, b + u * top, color)
		tri(a, a + u * radius, a + v * radius, color)


func mesh(lit := true, double_sided := false) -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _vertices
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.94
	if not lit:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if double_sided:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.surface_set_material(0, material)
	return surface


func bake(parent: Node3D, lit := true, shadows := true, distance := 0.0) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh(lit)
	node.visibility_range_end = distance
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


# Static props share the same vertex-color surface as the building interior.
static func model(key: String) -> Mesh:
	return KIT.get_item_mesh(KIT.find_item_by_name(key))


func stamp(key: String, foot: Vector3, scale_factor: float, yaw := 0.0) -> Vector3:
	var source := model(key)
	var arrays := source.surface_get_arrays(0)
	var turn := Basis(Vector3.UP, yaw)
	var pose := Transform3D(turn.scaled(Vector3.ONE * scale_factor), foot)
	_vertices.append_array(pose * arrays[Mesh.ARRAY_VERTEX])
	_normals.append_array(Transform3D(turn, Vector3.ZERO) * arrays[Mesh.ARRAY_NORMAL])
	_colors.append_array(arrays[Mesh.ARRAY_COLOR])
	return source.get_aabb().size * scale_factor
