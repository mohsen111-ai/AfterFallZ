## Batches flat-shaded geometry into a single surface for each static group.
extends RefCounted

const VALLEY: MeshLibrary = preload("res://art/valley.res")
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
	var index := KIT.find_item_by_name(key)
	return (
		KIT.get_item_mesh(index)
		if index != -1
		else VALLEY.get_item_mesh(VALLEY.find_item_by_name(key))
	)


func stamp(key: String, foot: Vector3, scale_factor: float, yaw := 0.0) -> Vector3:
	var source := model(key)
	var arrays := source.surface_get_arrays(0)
	var turn := Basis(Vector3.UP, yaw)
	var pose := Transform3D(turn.scaled(Vector3.ONE * scale_factor), foot)
	_vertices.append_array(pose * arrays[Mesh.ARRAY_VERTEX])
	_normals.append_array(Transform3D(turn, Vector3.ZERO) * arrays[Mesh.ARRAY_NORMAL])
	_colors.append_array(arrays[Mesh.ARRAY_COLOR])
	return source.get_aabb().size * scale_factor


# Recognizable shapes and color coding for field supplies, including a steel
# medical case, a canvas pack, and a cooler secured by corner catches.
func supply(p: Vector3, yaw: float, key: String) -> Vector3:
	var basis := Basis(Vector3.UP, yaw)
	var medical := key in ["Medical case", "Emergency locker"]
	var canvas := key in ["Camp trunk", "Trail pack", "Driver’s satchel"]
	var steel := Color("374646")
	var white := Color("e0d5b9")
	var paint := Color("a33b30") if medical else (Color("626038") if canvas else Color("376975"))
	if key == "Produce crate":
		paint = Color("93632d")
	var w := .88 if canvas or medical else 1.13
	var h := .43 if canvas or medical else .59
	box(p + Vector3.UP * h * .5, Vector3(w, h, .54), paint, basis)
	box(p + Vector3.UP * (h - .07), Vector3(w + .03, .03, .58), steel, basis)
	box(
		p + Vector3.UP * h,
		Vector3(w + .035, .106, .59),
		paint.lightened(.14) if canvas else white,
		basis
	)
	for side in [-1, 1]:
		var at: Vector3 = p + basis.x * w * .34 * side
		box(at + Vector3.UP * (h - .09) + basis.z * .284, Vector3(.077, .204, .042), steel, basis)
		box(at + Vector3.UP * (h + .061), Vector3(.09, .02, .56), steel, basis)
		if canvas:
			box(
				at + Vector3.UP * h * .38 + basis.z * .31,
				Vector3(.23, .23, .13),
				paint.lightened(.12),
				basis
			)
	if medical:
		for dims in [Vector3(.07, .23, .02), Vector3(.23, .07, .02)]:
			box(p + basis.z * .277 + Vector3.UP * .185, dims, white, basis)
	else:
		box(p + basis.z * .28 + Vector3.UP * h * .48, Vector3(.3, .1, .04), steel, basis)
		box(p + basis.z * .31 + Vector3.UP * h * .48, Vector3(.22, .04, .028), white, basis)
	return Vector3(w, h + .065, .56)


func fallen(key: String, p: Vector3, yaw: float) -> void:
	stamp(key, p, 1, yaw)
	var center := p + Vector3.UP * .005
	for i in 9:
		var a := TAU * i / 9.0
		var b := TAU * (i + 1) / 9.0
		tri(
			center,
			center + Vector3(cos(a) * .44, 0, sin(a) * .32),
			center + Vector3(cos(b) * .44, 0, sin(b) * .32),
			Color("552e25")
		)
	for i in 5:
		var at := center + Vector3(cos(i * 3.6) * .56, 0, sin(i * 3.6) * .47)
		tri(at, at + Vector3(.04, 0, -.03), at + Vector3(.056, 0, .04), Color("552d24"))
