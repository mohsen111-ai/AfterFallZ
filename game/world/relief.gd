## A shared low-resolution height field. Render meshes and physics exist only
## for the active neighborhood. The two triangles below also define height().
extends RefCounted

const WATER := -.44
const WATER_SHADER = preload("res://world/water.gdshader")
const WIDTH := 201
const N := 20
static var _data := FileAccess.get_file_as_bytes("res://world/relief.bin")
static var _water := ShaderMaterial.new()
static var _soil := StandardMaterial3D.new()


static func river_x(z: float) -> float:
	return -162 + 15 * sin(z * .023) + 6 * cos(z * .054)


static func shore(p: Vector2) -> float:
	var river := absf(p.x - river_x(p.y)) - 9
	var lake := (Vector2(p.x - 171, (p.y + 248) * 1.25)).length() - 58
	return minf(
		minf(lake, river),
		minf(
			p.distance_to(Vector2(78, -36)) - 17,
			Vector2(p.x - 105, (p.y - 293) * .85).length() - 25
		)
	)


static func _read(i: int) -> float:
	return _data.decode_s16(2 * i) * .01


static func height(p: Vector2) -> float:
	var at := ((p + Vector2(500, 500)) * .2).clamp(Vector2.ZERO, Vector2(199.9999, 199.9999))
	var x := int(at.x)
	var z := int(at.y)
	var i := x + WIDTH * z
	var u := at.x - x
	var v := at.y - z
	var a := _read(i)
	var d := _read(i + WIDTH + 1)
	if u > v:
		return a * (1 - u) + _read(i + 1) * (u - v) + d * v
	return a * (1 - v) + _read(i + WIDTH) * (v - u) + d * u


static func build(cell: Node3D, body: StaticBody3D, start: Vector2) -> void:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var base := int((start.x + 500) / 5) + int((start.y + 500) / 5) * WIDTH
	var wet := false
	for z in N + 1:
		for x in N + 1:
			var i := base + x + z * WIDTH
			var y := _read(i)
			vertices.append(Vector3(x * 5, y, z * 5))
			var dx := _read(maxi(0, i - 1)) - _read(mini(WIDTH * WIDTH - 1, i + 1))
			var dz := _read(maxi(0, i - WIDTH)) - _read(mini(WIDTH * WIDTH - 1, i + WIDTH))
			normals.append(Vector3(dx, 10, dz).normalized())
			var tone := Color("7c694c").lerp(Color("526043"), smoothstep(.0, 6, y))
			if y < -.1:
				tone = Color("958460")
			elif absf(dx) + absf(dz) > 4.9:
				tone = Color("726b61")
			colors.append(tone.darkened(.14 * absf(sin(i * 7.03))))
			wet = wet or y < WATER
			if x == N or z == N:
				continue
			var a := x + z * (N + 1)
			indices.append_array(PackedInt32Array([a, a + 1, a + N + 2, a, a + N + 2, a + N + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if not _soil.vertex_color_use_as_albedo:
		_soil.vertex_color_use_as_albedo = true
		_soil.vertex_color_is_srgb = true
		_soil.roughness = 1
	mesh.surface_set_material(0, _soil)
	var plot := MeshInstance3D.new()
	plot.mesh = mesh
	plot.visibility_range_end = 244
	plot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cell.add_child(plot)
	var ground := CollisionShape3D.new()
	ground.shape = mesh.create_trimesh_shape()
	body.add_child(ground)
	if wet:
		water(cell, Vector3(50, WATER, 50), Vector2(100, 100))


static func water(parent: Node3D, p: Vector3, size: Vector2) -> void:
	if not _water.shader:
		_water.shader = WATER_SHADER
	var tile := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = size
	surface.material = _water
	tile.mesh = surface
	tile.visibility_range_end = 244
	tile.position = p
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(tile)
