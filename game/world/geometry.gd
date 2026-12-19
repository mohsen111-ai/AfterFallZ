## Batches flat-shaded geometry into a single surface for each static group.
extends RefCounted

const VALLEY: MeshLibrary = preload("res://art/valley.res")
const KIT: MeshLibrary = preload("res://art/kenney.res")

static var _shadows: MeshLibrary

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


static func use_shadow_proxy(visible: MeshInstance3D, key: String) -> void:
	if _shadows == null:
		_shadows = load("res://art/shadows.res")
	var id := _shadows.find_item_by_name(key)
	if id < 0:
		push_warning("Missing shadow mesh for " + key)
		return
	var proxy := MeshInstance3D.new()
	proxy.mesh = _shadows.get_item_mesh(id)
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	proxy.visibility_range_end = minf(visible.visibility_range_end, 55.)
	visible.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible.add_child(proxy)


func append(other: RefCounted) -> void:
	_vertices.append_array(other._vertices)
	_normals.append_array(other._normals)
	_colors.append_array(other._colors)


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


# Baked falloff for furniture, ceiling beams and floorboards. Work runs
# once per reusable layout and gives the flashlight a darker backdrop.
func bake_indirect() -> void:
	for i in _vertices.size():
		var p := _vertices[i]
		var wall := smoothstep(3.68, 4.98, maxf(absf(p.x), absf(p.z)))
		var window := smoothstep(1.1, 4.6, absf(p.x)) * (1 - smoothstep(.25, 2.35, absf(p.z - 2.2)))
		var entrance := smoothstep(.1, 4.8, p.z) * (1 - smoothstep(.8, 4.6, absf(p.x)))
		var gain := .73 - .17 * wall + .25 * window + .26 * entrance
		gain -= .09 * (1 - smoothstep(.02, .5, p.y))
		_colors[i] *= Color(gain, gain * .98, gain * .96)


# Short ground cover in the nearby batch. Six folded leaves have a
# much smaller vertex cost than a full shrub at every sidewalk joint.
func sorrel(foot: Vector3, size: float, yaw: float) -> void:
	for j in 6:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, yaw + j * 2.4)
		var reach := size * (.17 + .055 * sin(yaw + 4.4 * j))
		var tip := foot + axis * reach + Vector3.UP * (size * .37 - reach * .93)
		var middle := foot.lerp(tip, .54) + Vector3.UP * (size * .064)
		var rib := axis.cross(Vector3.UP) * size * .039
		var leaf := Color("748040").darkened(.052 * j)
		tri(foot, middle - rib, tip, leaf)
		tri(foot, tip, middle + rib, leaf.lightened(.048))


# Tag each face with its atlas tile. Its metric UVs are projected in the
# shader, before instancing, so rotation never makes grain slide across a wall.
func _surface_tiles() -> PackedVector2Array:
	var uv := PackedVector2Array()
	uv.resize(_vertices.size())
	for i in range(0, _vertices.size(), 3):
		var c := _colors[i]
		var tile := Vector2.ZERO
		# Painted siding and plaster are dielectric even when blue or grey.
		var edge := (_vertices[i + 1] - _vertices[i]).cross(_vertices[i + 2] - _vertices[i])
		if edge.length_squared() > .86 and absf(_normals[i].y) < .1:
			tile = Vector2.RIGHT
		elif c.b >= c.r * .96 and c.g >= c.r * .945 and c.r < .53:
			tile = Vector2.DOWN
		elif c.g > c.r * 1.14 or (c.r > .58 and c.b < c.r * .44):
			tile = Vector2.ONE
		elif absf(c.r - c.b) < .112 or c.r > .65:
			tile = Vector2.RIGHT
		uv[i] = tile
		uv[i + 1] = tile
		uv[i + 2] = tile
	return uv


# Preserve every wall, roof and sill, but skip narrow trim at a distance.
# Keep the shadow caster separate so removing detail never opens holes
# in the camera depth pass or requires another visible draw.
func bake_shell(parent: Node3D, material: Material) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _surface_tiles()
	var coarse := PackedInt32Array()
	var shadow := PackedInt32Array()
	for i in range(0, _vertices.size(), 3):
		var area2 := (
			(_vertices[i + 1] - _vertices[i])
			. cross(_vertices[i + 2] - _vertices[i])
			. length_squared()
		)
		if area2 > .0049:
			for k in 3:
				coarse.append(i + k)
		if area2 > .055:
			for k in 3:
				shadow.append(i + k)
	var shell := ArrayMesh.new()
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(_vertices.size()))
	var lods := {}
	if coarse.size() > 0 and coarse.size() < _vertices.size():
		lods[.119] = coarse
	shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	var node := MeshInstance3D.new()
	node.mesh = shell
	node.material_override = material
	node.visibility_range_end = 168
	parent.add_child(node)
	if shadow.is_empty():
		return
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var simple := ArrayMesh.new()
	var proxy := MeshInstance3D.new()
	arrays[Mesh.ARRAY_INDEX] = shadow
	arrays[Mesh.ARRAY_TEX_UV] = null
	arrays[Mesh.ARRAY_NORMAL] = null
	arrays[Mesh.ARRAY_COLOR] = null
	simple.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	proxy.mesh = simple
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	proxy.visibility_range_end = 109
	node.add_child(proxy)


func mesh(lit := true, double_sided := false, textured := false) -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _vertices
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	if textured:
		data[Mesh.ARRAY_TEX_UV] = _surface_tiles()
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


func bake(
	parent: Node3D,
	lit := true,
	shadows := true,
	distance := 0.0,
	surface: Material = null,
	textured := false
) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh(lit, false, textured)
	node.material_override = surface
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
	stain(p + Vector3.UP * .006, .25)


func stain(center: Vector3, radius: float) -> void:
	var last := center + Vector3.RIGHT * radius
	for i in range(1, 15):
		var angle := TAU * i / 14
		var size := radius * (1 + .17 * sin(angle * 5.) + .09 * sin(angle * 3.))
		var point := center + Vector3(cos(angle), 0, sin(angle) * .72) * size
		tri(center, last, point, Color("4b2923"))
		last = point
	for i in 4:
		var at := center + Vector3(cos(i * 3.6) * 1.28, 0, sin(i * 3.6) * 1.17) * radius
		tri(at, at + Vector3(.04, 0, -.03), at + Vector3(.056, 0, .04), Color("552d24"))
