## A shared low-resolution height field. Render meshes and physics exist only
## for the active neighborhood. The two triangles below also define height().
extends RefCounted

const Atlas = preload("res://world/atlas.gd")
const WATER := -.44
const WATER_SHADER = preload("res://world/water.gdshader")
const WIDTH := 201
const N := 20
static var _data := FileAccess.get_file_as_bytes("res://world/relief.bin")
static var _water := ShaderMaterial.new()
static var _soil := ShaderMaterial.new()
static var _rings: Array[Vector3] = []
static var _noise: ImageTexture
static var _house: ShaderMaterial
static var _patina := ShaderMaterial.new()
static var _ranges := ShaderMaterial.new()
static var _outer_grid := PackedInt32Array()
static var _soil_instances: Array[WeakRef] = []
static var _road := ShaderMaterial.new()


static func weathered() -> ShaderMaterial:
	_materials()
	return _patina


static func house() -> ShaderMaterial:
	_materials()
	return _house


static func ranges() -> ShaderMaterial:
	_materials()
	return _ranges


static func road() -> ShaderMaterial:
	_materials()
	return _road


static func grain() -> ImageTexture:
	_materials()
	return _noise


static func _surface_maps(mat: ShaderMaterial, key: String) -> void:
	mat.set_shader_parameter("surface_color", load("res://art/district/" + key + "_color.png"))
	mat.set_shader_parameter("relief_map", load("res://art/district/" + key + "_relief.png"))


static func surfaces(parameter: String, value: float) -> void:
	_materials()
	if _soil.get_shader_parameter(parameter) == value:
		return
	for mat in [_soil, _road, _house, _patina]:
		mat.set_shader_parameter(parameter, value)
	for i in range(_soil_instances.size() - 1, -1, -1):
		var soil = _soil_instances[i].get_ref()
		if soil == null:
			_soil_instances.remove_at(i)
		else:
			soil.set_shader_parameter(parameter, value)


static func _materials() -> void:
	if _noise:
		return
	var generator := FastNoiseLite.new()
	generator.seed = 1286
	generator.frequency = .063
	generator.fractal_octaves = 4
	var image := generator.get_seamless_image(128, 128)
	image.generate_mipmaps()
	_noise = ImageTexture.create_from_image(image)
	_patina.shader = preload("res://world/patina.gdshader")
	_patina.set_shader_parameter("grain", _noise)
	_surface_maps(_patina, "workshop")
	_house = _patina.duplicate()
	_house.set_shader_parameter("building", true)
	_ranges.shader = preload("res://world/ranges.gdshader")
	_ranges.set_shader_parameter("stone_noise", _noise)
	_road.shader = preload("res://world/pavement.gdshader")
	_road.set_shader_parameter("grain", _noise)
	_soil.shader = preload("res://world/soil.gdshader")
	_soil.set_shader_parameter("grain", _noise)
	_surface_maps(_road, "tarmac")
	_surface_maps(_soil, "loam")
	_water.shader = WATER_SHADER
	_water.set_shader_parameter("grain", _noise)


static func flooded(p: Vector3) -> bool:
	return absf(p.x - 102) < 7.5 and absf(p.z - 156) < 7.5


static func water_depth(p: Vector3) -> float:
	if Atlas.in_cellar(p):
		return 0.0
	return maxf(0.0, (.18 if flooded(p) else WATER) - p.y)


static func disturb(p: Vector3) -> void:
	_rings.push_front(Vector3(p.x, p.z, 0))
	if _rings.size() > 3:
		_rings.pop_back()


static func tick_water(delta: float, clear := false) -> void:
	if _rings.is_empty():
		return
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i].z += delta
		if clear or _rings[i].z >= 1.55:
			_rings.remove_at(i)
	for i in 3:
		var wave := _rings[i] if i < _rings.size() else Vector3(0, 0, 2)
		_water.set_shader_parameter("wake%d" % i, wave)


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


# Share one coarse index pattern between dry cells. Fan each 10 m square
# around its midpoint, retaining every vertex on all four cell borders.
# A neighboring tile can use either LOD without exposing a gap.
static func outer_grid() -> PackedInt32Array:
	if not _outer_grid.is_empty():
		return _outer_grid
	var stride := N + 1
	for z in range(0, N, 2):
		for x in range(0, N, 2):
			var a := x + z * stride
			var middle := a + stride + 1
			var edge := a
			var border := [z == 0, x == N - 2, z == N - 2, x == 0]
			var steps := [1, stride, -1, -stride]
			for j in 4:
				var delta: int = steps[j]
				if border[j]:
					_outer_grid.append_array(PackedInt32Array([middle, edge, edge + delta]))
					edge += delta
				else:
					delta *= 2
				_outer_grid.append_array(PackedInt32Array([middle, edge, edge + delta]))
				edge += delta
	return _outer_grid


static func build(cell: Node3D, body: StaticBody3D, start: Vector2) -> void:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var base := int((start.x + 500) / 5) + int((start.y + 500) / 5) * WIDTH
	var water_indices := PackedInt32Array()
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
			if x == N or z == N or start + Vector2(x, z) * 5 == Atlas.CELLAR.position:
				continue
			var a := x + z * (N + 1)
			var tile := PackedInt32Array([a, a + 1, a + N + 2, a, a + N + 2, a + N + 1])
			indices.append_array(tile)
			if (
				y < WATER
				or _read(i + 1) < WATER
				or _read(i + WIDTH) < WATER
				or _read(i + WIDTH + 1) < WATER
			):
				water_indices.append_array(tile)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	var lods := {}
	if water_indices.is_empty() and indices.size() == N * N * 6:
		lods[.27] = outer_grid()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	_materials()
	mesh.surface_set_material(0, _soil)
	var plot := MeshInstance3D.new()
	plot.name = "Terrain"
	plot.mesh = mesh
	plot.visibility_range_end = 244
	plot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cell.add_child(plot)
	var ground := CollisionShape3D.new()
	# Use CPU data while it is still available. Reading the just-uploaded
	# vertex buffer back from the renderer can serialize a streaming frame.
	var faces := PackedVector3Array()
	faces.resize(indices.size())
	for i in indices.size():
		faces[i] = vertices[indices[i]]
	var surface := ConcavePolygonShape3D.new()
	surface.set_faces(faces)
	ground.shape = surface
	body.add_child(ground)
	# Drive samples this exact surface at each wheel. Trees and rocks
	# share the body, so only this one shape may be skipped by the hull.
	body.set_meta("terrain_shape", ground)
	if not water_indices.is_empty():
		# Reuse the diagonals of the lake bed. Interpolating depth in UV.x
		# keeps the foam on the shoreline, also across streamed cell seams.
		var depth := PackedVector2Array()
		for i in vertices.size():
			depth.append(Vector2(WATER - vertices[i].y, 0.0))
			vertices[i].y = WATER
			normals[i] = Vector3.UP
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_INDEX] = water_indices
		arrays[Mesh.ARRAY_COLOR] = null
		arrays[Mesh.ARRAY_TEX_UV] = depth
		var basin := ArrayMesh.new()
		basin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_surface(cell, Vector3.ZERO, basin)


# One small single-channel shade map per streamed cell. The unpainted
# outside texels keep the two sides of every tile seam identical.
static func shade_grove(cell: Node3D, trees: PackedVector2Array) -> void:
	# One byte per texel avoids converting thousands of Color objects as
	# each new grove streams in.
	var pixels := PackedByteArray()
	pixels.resize(64 * 64)
	for point in trees:
		var p := point * .64 - Vector2(.5, .5)
		var center := Vector2i(p.round())
		for z in range(maxi(1, center.y - 2), mini(63, center.y + 3)):
			for x in range(maxi(1, center.x - 2), mini(63, center.x + 3)):
				var d := p.distance_squared_to(Vector2(x, z))
				var value := roundi(255. * (1.0 - smoothstep(.0, 5.4, d)))
				var k := z * 64 + x
				pixels[k] = maxi(value, pixels[k])
	var shade := Image.create_from_data(64, 64, false, Image.FORMAT_R8, pixels)
	var material := _soil.duplicate() as ShaderMaterial
	if _soil_instances.size() > 48:
		_soil_instances = _soil_instances.filter(func(ref): return ref.get_ref() != null)
	_soil_instances.append(weakref(material))
	material.set_shader_parameter("canopy", ImageTexture.create_from_image(shade))
	cell.get_node("Terrain").material_override = material


static func water(parent: Node3D, p: Vector3, size: Vector2) -> void:
	var surface := PlaneMesh.new()
	surface.size = size
	_surface(parent, p, surface)


static func _surface(parent: Node3D, p: Vector3, surface: Mesh) -> void:
	_materials()
	var tile := MeshInstance3D.new()
	tile.material_override = _water
	tile.mesh = surface
	tile.visibility_range_end = 244
	tile.position = p
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(tile)
