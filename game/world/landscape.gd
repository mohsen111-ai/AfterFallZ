## Roads and the horizon stay resident. Everything from
## individual plants to furnished buildings belongs to a streamed cell.
extends Node3D

const Geometry = preload("res://world/geometry.gd")
const Sites = preload("res://world/sites.gd")
const Survivor = preload("res://player/survivor.gd")
const Relief = preload("res://world/relief.gd")
const Atlas = preload("res://world/atlas.gd")
const Shelter = preload("res://world/shelter.gd")
const RADIUS := 2
const GRASS := [Color("95874e"), Color("727544"), Color("796c3d")]
const PINES := [Color("30463d"), Color("43533b"), Color("33433e")]

var rng := RandomNumberGenerator.new()
var ground := Geometry.new()
var active := {}
var _queue: Array[Vector2i] = []
var _building := Vector2i.ZERO
var _details: Array[Callable] = []
var _designs: Array[Node] = []
var _meshes: Dictionary = {}
var _last := Vector2i(10000, 10000)
var _horizon := Node3D.new()
var _trunk := CylinderShape3D.new()


func _ready() -> void:
	rng.seed = 4601
	_trunk.radius = .22
	_trunk.height = 3.4
	_road()
	_utility_lines()
	ground.bake(self, true, false)
	ground = Geometry.new()
	add_child(_horizon)
	_ridges()
	ground.bake(_horizon, true, false)
	ground = null
	for i in 8:
		var design := Shelter.new()
		design.build(i)
		_designs.append(design)
	_prepare_foliage()
	follow(Vector3.ZERO, true)


func _exit_tree() -> void:
	for design in _designs:
		design.free()
	_designs.clear()


func follow(p: Vector3, immediate := false) -> void:
	_horizon.position = Vector3(p.x, 0, p.z)
	var current := Atlas.cell_at(p)
	# A road runs along a cell boundary. Keep a margin to avoid repeatedly
	# loading the outer ring on every small change in steering.
	if not immediate:
		var from_center := Vector2(p.x, p.z) - (Vector2(_last) + Vector2(.5, .5)) * Atlas.CELL
		if absf(from_center.x) < 62:
			current.x = _last.x
		if absf(from_center.y) < 62:
			current.y = _last.y
	if current != _last:
		_last = current
		_queue.clear()
		var keep := {}
		for x in range(-RADIUS, RADIUS + 1):
			for z in range(-RADIUS, RADIUS + 1):
				var key := current + Vector2i(x, z)
				if not Rect2i(-5, -5, 10, 10).has_point(key):
					continue
				keep[key] = true
				if not active.has(key):
					_queue.append(key)
		for key in active.keys():
			if not keep.has(key):
				var cell: Node3D = active[key]
				remove_child(cell)
				cell.queue_free()
				active.erase(key)
				if key == _building:
					_details.clear()
		_queue.sort_custom(
			func(a, b): return a.distance_squared_to(current) < b.distance_squared_to(current)
		)
	# Fast travel and loading a saved run prepare the full neighborhood before play.
	# Only one distant cell is under construction at a time. Never force
	# terrain, houses, trees and all four meadow patches into a single frame.
	while not _queue.is_empty() or not _details.is_empty():
		if _details.is_empty():
			_building = _queue.pop_front()
			_fill(_building)
		else:
			var job: Callable = _details.pop_front()
			job.call()
		if not immediate:
			break


func _fill(key: Vector2i) -> void:
	var cell := Node3D.new()
	var start := Vector2(key) * Atlas.CELL
	cell.name = "Cell_%d_%d" % [key.x, key.y]
	cell.position = Vector3(start.x, 0, start.y)
	active[key] = cell
	var blocks := StaticBody3D.new()
	cell.add_child(blocks)
	Relief.build(cell, blocks, start)
	add_child(cell)
	var clearings: Array[Vector2] = [Vector2(118, -179) - start]
	_details.append(_build_sites.bind(cell, key, start, clearings))
	_details.append(_grove.bind(cell, key, blocks, start, clearings))
	for patch in 4:
		_details.append(_grass.bind(cell, start, clearings, patch))


func _build_sites(cell: Node3D, key: Vector2i, start: Vector2, clearings: Array[Vector2]) -> void:
	Sites.new().build(cell, key)
	_boundary(cell, key)
	for lot in Atlas.LOTS:
		var spot := Vector3(lot[0], 0, lot[1])
		var local := Vector2(spot.x, spot.z) - start
		if Rect2(-13, -13, 126, 126).has_point(local):
			clearings.append(local)
		if Atlas.cell_at(spot) != key:
			continue
		var code := "%d,%d" % [lot[0], lot[1]]
		var home: Node3D = _designs[7 if code in Survivor.CLEARED else lot[3]].duplicate()
		if code in ["18,-52", "-18,-73", "-44,-84", "-282,135", "319,-119", "134,156"]:
			var scene := Geometry.new()
			scene.fallen(
				["Male_Casual", "Female_Casual", "Male_LongSleeve"][int(abs(lot[1])) % 3],
				Vector3(.14, .054, 1.8),
				float(lot[0]) * .28
			)
			scene.bake(home, true, false, 36)
		home.position = spot - cell.position
		home.rotation.y = lot[2] * PI / 2
		home.set_meta("lot", "%d,%d/" % [lot[0], lot[1]])
		cell.add_child(home)


func _grove(
	cell: Node3D, key: Vector2i, blocks: StaticBody3D, start: Vector2, clearings: Array[Vector2]
) -> void:
	rng.seed = hash(Vector3i(key.x, 4601, key.y))
	var trees: Array[Transform3D] = []
	var tints := PackedColorArray()
	var accents: Array[Transform3D] = []
	var brush: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	var rock_name := "rock_largeA" if rng.randf() < .5 else "stump_old"
	var species := "tree_oak_dark" if rng.randf() < .55 else "tree_detailed_fall"
	for i in 131:
		var local := Vector2(rng.randf(), rng.randf()) * Atlas.CELL
		if _reserved(start, local, clearings, 2.73):
			continue
		var y := Relief.height(start + local)
		if y < -.22:
			continue
		var pose := Transform3D(
			Basis(Vector3.UP, rng.randf_range(0, TAU)), Vector3(local.x, y - .055, local.y)
		)
		if i < 8:
			pose.basis = pose.basis.scaled(Vector3.ONE * rng.randf_range(4, 7))
			accents.append(pose)
		elif i < 16:
			pose.basis = pose.basis.scaled(Vector3.ONE * rng.randf_range(1.35, 2.63))
			rocks.append(pose)
			continue
		elif i < 36:
			pose.basis = pose.basis.scaled(Vector3.ONE * rng.randf_range(1.61, 3.8))
			brush.append(pose)
			continue
		else:
			pose.basis = pose.basis.scaled(Vector3.ONE * rng.randf_range(.62, 1.58))
			trees.append(pose)
			tints.append(PINES[i % 3] / Color("43533e"))
		# One physics body owns the whole grove, without a node per tree.
		var id := blocks.create_shape_owner(blocks)
		blocks.shape_owner_add_shape(id, _trunk)
		blocks.shape_owner_set_transform(
			id, Transform3D(Basis.IDENTITY, pose.origin + Vector3.UP * 1.7)
		)
	_batch(cell, "pine", trees, 218, tints)
	_batch(cell, species, accents, 207)
	_batch(cell, "plant_bushDetailed", brush, 117)
	_batch(cell, rock_name, rocks, 120)


func _reserved(start: Vector2, local: Vector2, sites: Array[Vector2], margin: float) -> bool:
	var point := start + local
	if Atlas.road_distance(point) < 5.12 + margin or Atlas.PAD.grow(margin).has_point(point):
		return true
	if margin > 2 and Atlas.STOP.has_point(point):
		return true
	if point.distance_squared_to(Vector2(-6.6, -15)) < 11:
		return true
	for site in sites:
		var d: Vector2 = (site - local).abs()
		if maxf(d.x, d.y) < 5.2 + margin * 2:
			return true
	return false


func _prepare_foliage() -> void:
	var tuft := Geometry.new()
	# Bake five tufts into each patch. A single transform places all 35 blades.
	for k in 5:
		var center := Vector3(rng.randf_range(-1.35, 1.35), 0, rng.randf_range(-1.35, 1.35))
		for i in 7:
			var root := Vector3(rng.randf_range(-.34, .34), -.023, rng.randf_range(-.34, .34))
			var edge := Vector3.RIGHT.rotated(Vector3.UP, i * 2.2) * .049
			tuft.tri(
				center + root - edge,
				center + root + edge,
				center + root * 1.48 + Vector3.UP * rng.randf_range(.2, .7),
				Color.WHITE.darkened(rng.randf() * .34)
			)
	_meshes["grass"] = tuft.mesh(true, true)
	_meshes["pine"] = _pine(Color("43533e"))
	for key in [
		"tree_oak_dark", "tree_detailed_fall", "plant_bushDetailed", "rock_largeA", "stump_old"
	]:
		var mesh: Mesh = Geometry.model(key)
		var material: StandardMaterial3D = _meshes.pine.surface_get_material(0).duplicate()
		material.albedo_color = Color("ac955f") if key == "tree_detailed_fall" else Color("899766")
		if key in ["rock_largeA", "stump_old"]:
			material.albedo_color = Color("ada997")
		mesh.surface_set_material(0, material)
		_meshes[key] = mesh
	for mesh in _meshes.values():
		var material: StandardMaterial3D = mesh.surface_get_material(0)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		material.disable_receive_shadows = true
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://world/reeds.gdshader")
	_meshes.grass.surface_set_material(0, shader)


func _grass(cell: Node3D, start: Vector2, sites: Array[Vector2], patch: int) -> void:
	var poses: Array[Transform3D] = []
	var colors := PackedColorArray()
	var base := Vector2(patch % 2, patch >> 1) * 50
	for i in 96:
		var local := base + Vector2(rng.randf(), rng.randf()) * 50
		if _reserved(start, local, sites, 1.18):
			continue
		var y := Relief.height(start + local)
		if y < -.35 or (y > 1.25 and i % 2 == 0):
			continue
		var point := Vector3(local.x, y - .04, local.y)
		var basis := Basis(Vector3.UP, i).scaled(Vector3.ONE * rng.randf_range(.47, 1.21))
		if y > .01 or y < -.04:
			var at := local + start
			var dx := Relief.height(at + Vector2.RIGHT) - y
			var dz := Relief.height(at + Vector2.DOWN) - y
			basis = Basis(Quaternion(Vector3.UP, Vector3(-dx, 1, -dz).normalized())) * basis
		poses.append(Transform3D(basis, point))
		colors.append(GRASS[i % 3])
	_batch(cell, "grass", poses, 61, colors)


func _batch(
	parent: Node, key: String, poses: Array[Transform3D], reach: float, tints := PackedColorArray()
) -> void:
	if poses.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = _meshes[key]
	batch.use_colors = not tints.is_empty()
	batch.instance_count = poses.size()
	for i in poses.size():
		batch.set_instance_transform(i, poses[i])
		if batch.use_colors:
			batch.set_instance_color(i, tints[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = reach
	parent.add_child(node)


func _boundary(cell: Node3D, key: Vector2i) -> void:
	for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if Rect2i(-5, -5, 10, 10).has_point(key + dir):
			continue
		var fence := Geometry.new()
		var along := Vector3(-dir.y, 0, dir.x)
		var normal := Vector3(dir.x, 0, dir.y)
		var p := Vector3(50, 0, 50) + normal * 49.93
		var last := Vector3.ZERO
		for i in range(-50, 51, 5):
			var foot := p + along * i
			foot.y = Relief.height(Vector2(foot.x + cell.position.x, foot.z + cell.position.z))
			fence.box(foot + Vector3.UP, Vector3(.23, 2.5, .23), Color("574334"))
			if i > -50:
				for y in [.56, 1.58]:
					fence.beam(
						last + Vector3.UP * y, foot + Vector3.UP * y, .14, Color("85674c"), .14, 4
					)
			last = foot
		fence.bake(cell, true, true, 180)


func _road() -> void:
	for x in Atlas.HIGHWAYS:
		_strip(Vector3(x, 0, 0), false)
	for z in Atlas.STREETS:
		_strip(Vector3(0, 0, z), true)
	var pad := Atlas.PAD.get_center()
	ground.box(
		Vector3(pad.x, -.05, pad.y),
		Vector3(Atlas.PAD.size.x, .1, Atlas.PAD.size.y),
		Color("807768")
	)
	for side in [-1, 1]:
		for line in [Vector2(3.85, .095), Vector2(.145, .098)]:
			var x: float = side * line.x
			var w: float = line.y * .5
			var shade := Color("bbb39d") if line.x > 1 else Color("d39938")
			for ends in [
				Vector2(-500, -355),
				Vector2(-345, -105),
				Vector2(-95, 170),
				Vector2(180, 395),
				Vector2(405, 500)
			]:
				ground.quad(
					Vector3(x - w, .004, ends.x),
					Vector3(x + w, .004, ends.x),
					Vector3(x + w, .004, ends.y),
					Vector3(x - w, .004, ends.y),
					shade
				)
	# Chipped paint, old tar repairs and loose roadside stone.
	for i in 750:
		var x := rng.randf_range(-4.2, 4.2)
		var z := rng.randf_range(-39, 39)
		if i % 4 == 0:
			x = rng.randf_range(-.35, .35)
		var w := rng.randf_range(.015, .35)
		ground.tri(
			Vector3(x, .007, z),
			Vector3(x + w, .007, z + .02),
			Vector3(x + w * .6, .007, z + w),
			Color("494848") if i % 3 else Color("393a3b")
		)
	for i in 39:
		var p := Vector3(rng.randf_range(-4, 4), .009, rng.randf_range(-29, 28))
		for j in 6:
			var q := p + Vector3(rng.randf_range(-.15, .45), 0, rng.randf_range(-.28, .28))
			var edge := (q - p).normalized().cross(Vector3.UP) * .012
			ground.quad(p - edge, q - edge, q + edge, p + edge, Color("292926"))
			p = q
	for i in 1000:
		var side := -1 if i % 2 else 1
		var p := Vector3(side * rng.randf_range(4.1, 6.4), .004, rng.randf_range(-36, 36))
		var s := rng.randf_range(.02, .18)
		var color := Color("69604e").lightened(rng.randf_range(0, .24))
		var offset := Vector3.RIGHT.rotated(Vector3.UP, i) * s * .57
		var peak := p + Vector3.UP * s * .24
		for j in 3:
			var next := offset.rotated(Vector3.UP, -TAU / 3)
			ground.tri(peak, p + offset, p + next, color)
			offset = next


func _strip(center: Vector3, east: bool) -> void:
	var basis := Basis(Vector3.UP, PI / 2 if east else 0)
	var height := .002 if east else 0.0
	ground.box(
		center + Vector3.UP * (-.05 + height), Vector3(10.5, .085, 1000), Color("8c8067"), basis
	)
	ground.box(
		center + Vector3.UP * (-.05 + height), Vector3(8.5, .1, 1000), Color("47484a"), basis
	)
	if east or center.x != 0:
		for i in range(-495, 500, 10):
			var p := center + basis.z * i
			if east and abs(p.x - round(p.x / 300) * 300) < 7:
				continue
			ground.box(p + Vector3.UP * .004, Vector3(.13, .002, 4.68), Color("ccaa60"), basis)


func _ridges() -> void:
	for layer in 3:
		var count := 100
		var points: Array[Vector3] = []
		var radius := 205.0 + layer * 32.0
		for i in count:
			var a := TAU * i / count
			var elevation := (
				0.06 + layer * .065 + .056 * sin(5 * a + layer) + rng.randf_range(-.024, .06)
			)
			var dir := Vector3(cos(a), 0, sin(a))
			# Keep a saddle in the mountains at sunset.
			elevation *= 1.0 - .6 * pow(maxf(0.0, dir.dot(Vector3(.18, 0, -.984))), 42)
			points.append(dir * radius + Vector3.UP * radius * elevation)
		for i in count:
			var a := points[i]
			var b := points[(i + 1) % count]
			var c := Vector3(a.x * .94, -2, a.z * .94)
			var d := Vector3(b.x * .94, -2, b.z * .94)
			var stone := Color("354349").lightened(.055 * layer)
			ground.tri(a, b, c, stone.lightened(rng.randf_range(0, .06)))
			ground.tri(c, b, d, stone.darkened(.06))


func _utility_lines() -> void:
	var props := Geometry.new()
	for i in range(-5, 5):
		var foot := Vector3(-5.6, 0, i * 14 + 3)
		props.beam(foot, foot + Vector3.UP * 8, .145, Color("4a3729"), .102)
		for h in [7.6, 6.8]:
			props.box(foot + Vector3.UP * h, Vector3(2.8, .13, .16), Color("493628"))
		for x in [-1.15, -.45, .45, 1.15]:
			var p := foot + Vector3(x, 7.72, 0)
			props.box(p, Vector3(.09, .24, .09), Color("798481"))
			var last := p
			for j in range(1, 9):
				var next := p + Vector3(0, -sin(j * PI / 8) * (.61 + x * .12), j * 14.0 / 8)
				props.beam(last, next, .018, Color("202328"), .018, 3)
				last = next
	props.bake(self)


func _pine(leaves: Color) -> Mesh:
	var pine := Geometry.new()
	pine.beam(Vector3.ZERO, Vector3.UP * 3, .2, Color("48342b"), .14, 4)
	for i in 5:
		var radius := 2.5 - i * .435
		var center := Vector3.UP * (1.55 + 1.6 * i)
		var top := center + Vector3.UP * (3.6 - i * .275)
		for side in 8:
			var a := i * .65 + side * TAU / 8
			var b := a + TAU / 8
			var rim_a := Vector3(cos(a), 0, sin(a)) * radius
			var rim_b := Vector3(cos(b), 0, sin(b)) * radius
			if side % 2:
				rim_a = rim_a * .8 + Vector3.UP * .31
			else:
				rim_b = rim_b * .8 + Vector3.UP * .31
			pine.tri(top, center + rim_a, center + rim_b, leaves.lightened(i * .034))
	# A subdued, irregular contact patch remains visible on Low.
	for i in 7:
		var a := TAU * i / 7.0
		var b := TAU * (i + 1) / 7.0
		pine.tri(
			Vector3.ZERO,
			Vector3(cos(a) * 1.18, 0, sin(a) * .81),
			Vector3(cos(b) * 1.18, 0, sin(b) * .81),
			Color("4a412d")
		)
	return pine.mesh()
