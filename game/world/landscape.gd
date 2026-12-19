## Roads and the horizon stay resident. Everything from
## individual plants to furnished buildings belongs to a streamed cell.
extends Node3D

const Canopy = preload("res://world/canopy.gd")
const Stand = preload("res://world/stand.gd")
const Vehicles = preload("res://world/vehicles.gd")
const Fallen = preload("res://world/fallen.gd")
const Geometry = preload("res://world/geometry.gd")
const Sites = preload("res://world/sites.gd")
const Survivor = preload("res://player/survivor.gd")
const Relief = preload("res://world/relief.gd")
const Atlas = preload("res://world/atlas.gd")
const Residence = preload("res://world/residence.gd")
const Shelter = preload("res://world/shelter.gd")
const RADIUS := 2
const GRASS := [Color("95874e"), Color("727544"), Color("796c3d")]
const PINES := [Color("394f49"), Color("48573c"), Color("364a40")]

var fleet := Vehicles.new()
var rng := RandomNumberGenerator.new()
var ground := Geometry.new()
var active := {}
var _queue: Array[Vector2i] = []
var _retiring: Array[Vector2i] = []
var _building := Vector2i.ZERO
var _details: Array[Callable] = []
var _designs: Array[Node] = []
var _meshes: Dictionary = {}
var _casters: Dictionary = {}
var _skyline: ArrayMesh
var _forests: Dictionary[Vector2i, Canopy] = {}
var _viewer := Vector2.INF
var _last := Vector2i(10000, 10000)
var _horizon := Node3D.new()
var _plots: Dictionary = {}
var _chase := false
var _density := 1
var _distance := 1
var foliage := ShaderMaterial.new()
var _trunk := CylinderShape3D.new()


func _ready() -> void:
	add_child(fleet)
	rng.seed = 4601
	_trunk.radius = .22
	_trunk.height = 3.4
	_road()
	_utility_lines()
	ground.bake(self, true, false, 43)
	ground = Geometry.new()
	add_child(_horizon)
	_ridges()
	ground.bake(_horizon, true, false, 0, Relief.ranges())
	ground = null
	for i in 17:
		var design: Shelter = Residence.new() if i >= 11 else Shelter.new()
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
		fleet.sync(current)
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
		_retiring.clear()
		for key in active.keys():
			if not keep.has(key):
				if key == _building and not _details.is_empty():
					# Never leave a half-built cell available on reversal.
					_details.clear()
					_retiring.push_front(key)
				else:
					_retiring.append(key)
		_queue.sort_custom(
			func(a, b): return a.distance_squared_to(current) < b.distance_squared_to(current)
		)
	# Retire at most one stale cell per gameplay frame, even on diagonal
	# crossings. Reversing before the queue drains reuses complete cells.
	while not _retiring.is_empty():
		var key: Vector2i = _retiring.pop_front()
		var cell: Node3D = active[key]
		remove_child(cell)
		cell.queue_free()
		active.erase(key)
		_forests.erase(key)
		if not immediate:
			break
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

	var point := Vector2(p.x, p.z)
	if point.distance_squared_to(_viewer) >= 4. or immediate:
		_viewer = point
		for key in _forests:
			_forests[key].follow(point - Vector2(key) * Atlas.CELL, _branch_range())


func chase(offset: Vector3) -> void:
	var enabled := not offset.is_zero_approx()
	if enabled != _chase:
		_chase = enabled
		_viewer = Vector2.INF
		for forest in _forests.values():
			forest.set_chase(enabled)
	var direction := offset.normalized()
	foliage.set_shader_parameter(
		"chase", Vector4(direction.x, direction.y, direction.z, offset.length())
	)


func _branch_range() -> float:
	if _chase:
		return [15., 18., 21.][_distance]
	return [18., 23., 28.][_distance]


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
	Fallen.outdoors(cell, key)
	_boundary(cell, key)
	for lot in Atlas.LOTS:
		var spot := Vector3(lot[0], 0, lot[1])
		var local := Vector2(spot.x, spot.z) - start
		if Rect2(-16, -16, 132, 132).has_point(local):
			clearings.append(local)
			var footprint: int = Atlas.RENOVATED.get("%d,%d" % [lot[0], lot[1]], -1)
			if footprint in [12, 13, 14]:
				var wing := Vector2(4.25, 0).rotated(-lot[2] * PI / 2)
				clearings.append(local + wing)
				if footprint == 12:
					clearings.append(local - wing)
		if Atlas.cell_at(spot) != key:
			continue
		var code := "%d,%d" % [lot[0], lot[1]]
		var style: int = 7 if code in Survivor.CLEARED else lot[3]
		if (
			code
			in [
				"44,-84",
				"18,-146",
				"-282,135",
				"-18,416",
				"-205,315",
				"-17,54",
				"134,156",
				"-320,194",
				"280,380",
				"-44,-84",
				"18,86",
				"-46,-119",
				"423,-260"
			]
		):
			style += 8
		style = Atlas.RENOVATED.get(code, style)
		var home: Node3D = _designs[style].duplicate()
		home.set_meta("style", style)
		if Sites.NOTES.has(code):
			for part in home.get_child(0).get_children():
				if part.has_meta("field") and str(part.get_meta("field")).ends_with("/Read note"):
					part.set_meta("field", code + "/Read note")
		Fallen.indoors(home, code)
		home.position = spot - cell.position
		home.rotation.y = lot[2] * PI / 2
		home.set_meta("lot", "%d,%d/" % [lot[0], lot[1]])
		cell.add_child(home)


func _grove(
	cell: Node3D, key: Vector2i, blocks: StaticBody3D, start: Vector2, clearings: Array[Vector2]
) -> void:
	rng.seed = hash(Vector3i(key.x, 4601, key.y))
	# Mix local species in bands, leaving meadows between denser stands.
	var stand := int(rng.randi() % 3)
	var canopy: String = ["tree_oak_dark", "tree_detailed", "tree_oak_fall"][stand]
	var small_tree: String = ["tree_pineTallB_detailed", "tree_pineRoundC", "tree_pineDefaultB"][stand]
	var boulder: String = ["rock_largeD", "rock_tallB", "rock_largeA"][stand]
	var shrub: String = ["plant_bushLarge", "plant_bushDetailed", "grass_leafsLarge"][stand]
	var litter: String = ["log_large", "stump_oldTall", "stump_old"][stand]
	var sources := {}
	blocks.set_meta("sources", sources)
	# Nonblocking resource shapes share one query-only body per cell.
	var pickup := StaticBody3D.new()
	pickup.collision_layer = 4
	pickup.collision_mask = 0
	cell.add_child(pickup)
	var forage := {}
	pickup.set_meta("sources", forage)
	var groups := {}
	var shades := {}
	var trees := PackedVector2Array()
	var moisture := Relief.shore(start + Vector2(50, 50)) < 46
	if moisture:
		canopy = "tree_thin_dark"
	for i in 175:
		var local := Vector2(rng.randf(), rng.randf()) * Atlas.CELL
		var tree := i >= 60 and i < 165
		if _reserved(start, local, clearings, 2.5 if tree else 1.28):
			continue
		var at := start + local
		var y := Relief.height(at)
		if y < -.33:
			continue
		var density := _cover(at)
		var model := shrub
		var scale := rng.randf_range(1.6, 3.3)
		var tint := Color.WHITE
		if i >= 165:
			model = "fern"
			scale = rng.randf_range(.78, 1.7)
		elif tree:
			if (density < -.59 and i % 4 != 0) or (density < .0 and i % 3 == 0):
				continue
			if i % 7 == 0 or (density < -.32 and i % 4 == 0):
				model = canopy
				scale = rng.randf_range(4.53, 7.9)
			elif i % 5 == 0 or (density < .13 and i % 2 == 0):
				model = small_tree
				scale = rng.randf_range(3.3, 6.25)
			else:
				model = "pine"
				scale = rng.randf_range(.86, 1.37)
				tint = PINES[i % 3] / Color("43533e")
		elif i < 14:
			model = boulder
			scale = rng.randf_range(1.55, 3.85) if y > 2.1 else rng.randf_range(.64, 1.88)
		elif i < 21:
			model = litter
			scale = rng.randf_range(1.06, 2.16)
		elif i < 33:
			model = "rock_smallFlatC" if moisture or i % 3 else "flower_yellowA"
			scale = rng.randf_range(.9, 2.0)
		var turn := Basis(Vector3.UP, rng.randf_range(0, TAU))
		if not tree and (y > .0 or y < -.04):
			turn = _slope(at, y) * turn
		var root := Vector3(local.x, y - (.09 if tree else .018), local.y)
		if not groups.has(model):
			var instances: Array[Transform3D] = []
			groups[model] = instances
			shades[model] = PackedColorArray()
		groups[model].append(Transform3D(turn.scaled(Vector3.ONE * scale), root))
		var brightness := rng.randf_range(.78, 1.08)
		if tree:
			# Keep the collision trunk fixed while varying the width of the crown.
			var spread := .84 + .33 * absf(sin(i * 24.7))
			var last: Transform3D = groups[model][-1]
			last.basis = last.basis.scaled(Vector3(spread, 1, spread))
			groups[model][-1] = last
		shades[model].append(tint * Color(brightness, brightness, brightness * .98))
		var source := "g%d,%d,%d/" % [key.x, key.y, i]
		if tree:
			trees.append(local)
			var id := blocks.create_shape_owner(blocks)
			sources[id] = source + "wood"
			blocks.shape_owner_add_shape(id, _trunk)
			blocks.shape_owner_set_transform(
				id, Transform3D(Basis.IDENTITY, root + Vector3.UP * 1.7)
			)
		elif model == boulder and scale > 2.25:
			var size: Vector3 = _meshes[model].get_aabb().size * scale
			var rock := BoxShape3D.new()
			rock.size = size * Vector3(.64, .81, .64)
			var id := blocks.create_shape_owner(blocks)
			sources[id] = source + "stone"
			blocks.shape_owner_add_shape(id, rock)
			blocks.shape_owner_set_transform(
				id, Transform3D(turn, root + turn.y * rock.size.y * .5)
			)
		elif model == boulder or model == litter or model in ["rock_smallFlatC", "flower_yellowA"]:
			var id := pickup.create_shape_owner(pickup)
			var kind := (
				"wood" if model == litter else ("herb" if model == "flower_yellowA" else "stone")
			)
			forage[id] = source + kind
			var bounds: Vector3 = _meshes[model].get_aabb().size * scale
			var shape := BoxShape3D.new()
			shape.size = bounds.max(Vector3(.44, .32, .44))
			pickup.shape_owner_add_shape(id, shape)
			pickup.shape_owner_set_transform(
				id, Transform3D(turn, root + turn.y * shape.size.y * .5)
			)
	# The upload and canopy bake run a frame after the collision work.
	_details.push_front(_plant_grove.bind(cell, trees, groups, shades))


func _plant_grove(
	cell: Node3D, trees: PackedVector2Array, groups: Dictionary, shades: Dictionary
) -> void:
	Relief.shade_grove(cell, trees)
	var forest := Canopy.new()
	var key := Atlas.cell_at(cell.position)
	for model in groups:
		if _casters.has(model):
			forest.include(_meshes[model], groups[model], shades[model])
			_shadow(cell, model, groups[model])
			continue
		var reach := 84.
		if model in ["rock_smallFlatC", "flower_yellowA"]:
			reach = 65
		_batch(cell, model, groups[model], reach, shades[model])
	forest.finish(_skyline)
	if _chase:
		forest.set_chase(true)
	_forests[key] = forest
	_adjust_batch(forest)
	cell.add_child(forest)
	if _viewer.is_finite():
		forest.follow(_viewer - Vector2(key) * Atlas.CELL, _branch_range())


static func _cover(p: Vector2) -> float:
	return (
		.62 * sin(p.x * .044 + p.y * .017)
		+ .41 * cos(p.y * .079 - p.x * .02)
		+ .22 * sin(p.x * .17 + p.y * .09)
	)


static func _slope(p: Vector2, y: float) -> Basis:
	var dx := Relief.height(p + Vector2.RIGHT) - y
	var dz := Relief.height(p + Vector2.DOWN) - y
	return Basis(Quaternion(Vector3.UP, Vector3(-dx, 1, -dz).normalized()))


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
			var edge := Vector3.RIGHT.rotated(Vector3.UP, i * 2.2) * (.063 if k % 2 else .082)
			var height := rng.randf_range(.24, .79)
			var tone := Color.WHITE.darkened(rng.randf() * .34)
			if k == 0:
				# A low rosette among the tall dry seed heads.
				var tip := center + edge.cross(Vector3.UP) * 6.2 + Vector3.UP * height * .5
				var spine := center.lerp(tip, .54) + Vector3.UP * .149
				var leaf := tone * Color("93ac74")
				tuft.tri(center, spine - edge, tip, leaf)
				tuft.tri(center, tip, spine + edge, leaf.darkened(.17))
			else:
				tuft.tri(
					center + root - edge,
					center + root + edge,
					center + root * 1.76 + Vector3.UP * height,
					tone
				)
	# Retain a few blades per clump on the outer patches.
	var blades := tuft.mesh(true, true).surface_get_arrays(0)
	var indices := PackedInt32Array()
	for i in range(14, 42, 2):
		for j in 3:
			indices.append(3 * i + j)
	blades[Mesh.ARRAY_INDEX] = PackedInt32Array(range(tuft._vertices.size()))
	var meadow := ArrayMesh.new()
	meadow.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, blades, [], {.042: indices})
	_meshes["grass"] = meadow
	foliage.shader = preload("res://world/stand.gdshader")
	foliage.set_shader_parameter("foliage", preload("res://art/district/botany.png"))
	foliage.set_shader_parameter("bark", preload("res://art/district/workshop_color.png"))
	_skyline = Stand.new().skyline(foliage)
	_meshes["pine"] = Stand.new().tree("pine", 10., foliage)
	_meshes["fern"] = Stand.new().fern(foliage)
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://world/stone.gdshader")
	stone.set_shader_parameter("loam", preload("res://art/district/loam_color.png"))
	stone.set_shader_parameter("relief", preload("res://art/district/loam_relief.png"))
	for key in [
		"tree_oak_dark",
		"plant_bushDetailed",
		"rock_largeA",
		"stump_old",
		"rock_largeD",
		"rock_tallB",
		"rock_smallFlatC",
		"log_large",
		"tree_pineTallB_detailed",
		"tree_pineRoundC",
		"tree_pineDefaultB",
		"tree_thin_dark",
		"tree_detailed",
		"tree_oak_fall",
		"plant_bushLarge",
		"grass_leafsLarge",
		"flower_yellowA",
		"stump_oldTall"
	]:
		if key.begins_with("stump"):
			_meshes[key] = Stand.new().snag(key.ends_with("Tall"), foliage)
			continue
		var mesh: Mesh = Geometry.model(key)
		if key.begins_with("rock"):
			# Keep the original resource proxy and its bounds, including
			# independent collision for rocks that block a vehicle.
			var data := mesh.surface_get_arrays(0)
			data[Mesh.ARRAY_COLOR] = null
			var outcrop := ArrayMesh.new()
			outcrop.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
			outcrop.surface_set_material(0, stone)
			_meshes[key] = outcrop
			continue
		if key.begins_with("tree_"):
			_meshes[key] = Stand.new().tree(key, mesh.get_aabb().size.y, foliage)
			continue
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.albedo_color = Color("b29675") if key.ends_with("_fall") else Color("8a9d78")
		if key == "log_large":
			material.albedo_color = Color("ada997")
		mesh.surface_set_material(0, material)
		_meshes[key] = mesh
	for key in _meshes:
		if key == "pine" or key.begins_with("tree_"):
			_casters[key] = _crown(key)
			var height: float = _meshes[key].get_meta("profile").y
			_meshes[key].set_meta("chase_mesh", Stand.new().tree(key, height, foliage, true))
	for mesh in _meshes.values():
		var material := mesh.surface_get_material(0) as StandardMaterial3D
		if not material:
			continue
		material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		material.disable_receive_shadows = true
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://world/reeds.gdshader")
	_meshes.grass.surface_set_material(0, shader)


func _grass(cell: Node3D, start: Vector2, sites: Array[Vector2], patch: int) -> void:
	var poses: Array[Transform3D] = []
	var colors := PackedColorArray()
	var base := Vector2(patch % 2, patch >> 1) * 50
	for i in 118:
		var local := base + Vector2(rng.randf(), rng.randf()) * 50
		if _reserved(start, local, sites, 1.18):
			continue
		var y := Relief.height(start + local)
		var cover := _cover(start + local)
		if y < -.56 or (cover > .68 and i % 2 == 0):
			continue
		var bank := y < -.07
		var point := Vector3(local.x, y - .045, local.y)
		var basis := Basis(Vector3.UP, i).scaled(Vector3.ONE * rng.randf_range(.68, 1.16))
		if bank:
			basis = basis.scaled(Vector3(1, 1.87, 1))
		if y > .01 or bank:
			basis = _slope(start + local, y) * basis
		poses.append(Transform3D(basis, point))
		var tone: Color = Color("696f3d") if bank else GRASS[i % 3]
		colors.append(tone.lerp(Color("b99556"), smoothstep(.0, .85, -cover) * .47))
	_batch(cell, "grass", poses, 61, colors)


# Closed shadow hull, with a thinner trunk below the crown. Keep the
# underside because short evening shadows can be seen from uphill.
func _crown(key: String) -> ArrayMesh:
	var silhouette := Geometry.new()
	var size: Vector3 = _meshes[key].get_aabb().size
	var conifer := key == "pine" or key.begins_with("tree_pine")
	var base := .24 if conifer else .38
	if "Tall" in key:
		base = .34
	var foot := Vector3.UP * size.y * base
	var top := Vector3.UP * size.y
	var shoulder := foot.lerp(top, .18 if conifer else .55)
	var radius := size.y * .022
	for i in 3:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 3.) * radius
		var b := a.rotated(Vector3.UP, TAU / 3.)
		silhouette.quad(a, foot + a, foot + b, b, Color.WHITE)
	for i in 4:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * PI / 2.)
		var b := a.rotated(Vector3.UP, PI / 2.)
		var left := shoulder + a * size * .42
		var right := shoulder + b * size * .42
		silhouette.tri(top, right, left, Color.WHITE)
		silhouette.tri(foot, left, right, Color.WHITE)
	return silhouette.mesh()


func _shadow(parent: Node, key: String, poses: Array[Transform3D]) -> void:
	var shadow := MultiMeshInstance3D.new()
	var stand := MultiMesh.new()
	stand.transform_format = MultiMesh.TRANSFORM_3D
	stand.mesh = _casters[key]
	stand.instance_count = poses.size()
	for i in poses.size():
		stand.set_instance_transform(i, poses[i])
	shadow.multimesh = stand
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow.visibility_range_end = 126
	parent.add_child(shadow)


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
	if key == "grass":
		node.set_meta("tufts", poses)
		var cell := Atlas.cell_at(parent.position)
		if _plots.has(cell):
			_trim(node, _plots[cell])
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("reach", reach)
	node.set_meta(
		"cover",
		key in ["grass", "fern", "plant_bushDetailed", "plant_bushLarge", "grass_leafsLarge"]
	)
	_adjust_batch(node)
	parent.add_child(node)


func _adjust_batch(node: MultiMeshInstance3D) -> void:
	var factor: float = [.7, .86, 1.][_distance]
	var reach: float = node.get_meta("reach")
	if node.get_meta("cover"):
		node.multimesh.visible_instance_count = ceili(
			node.multimesh.instance_count * [.43, .74, 1.][_density]
		)
		factor *= [.65, .82, 1.][_density]
	node.visibility_range_end = reach * factor


func detail(density: int, distance: int) -> void:
	if _density == density and _distance == distance:
		return
	_density = density
	_distance = distance
	_viewer = Vector2.INF
	for cell in active.values():
		for node in cell.get_children():
			if node is MultiMeshInstance3D and node.has_meta("reach"):
				_adjust_batch(node)


# Keep grass deterministic. Hide only the clumps that can intersect a floor.
# Removing the last foundation restores the original transforms and colors.
func update_plots(parts: Dictionary) -> void:
	var next: Dictionary = {}
	for part in parts.values():
		if part.kind != "deck":
			continue
		var origin: Vector3 = part.at
		var low := Atlas.cell_at(origin - Vector3(4, 0, 4))
		var high := Atlas.cell_at(origin + Vector3(4, 0, 4))
		for x in range(low.x, high.x + 1):
			for z in range(low.y, high.y + 1):
				var cell := Vector2i(x, z)
				if not next.has(cell):
					next[cell] = PackedVector2Array()
				next[cell].append(Vector2(origin.x, origin.z) - Vector2(cell) * Atlas.CELL)
	for cell in active:
		if _plots.get(cell) == next.get(cell):
			continue
		for node in active[cell].get_children():
			if node.has_meta("tufts"):
				_trim(node, next.get(cell, PackedVector2Array()))
	_plots = next


func _trim(node: MultiMeshInstance3D, centers: PackedVector2Array) -> void:
	var poses: Array = node.get_meta("tufts")
	var hidden: Dictionary = node.get_meta("hidden", {})
	for i in hidden:
		node.multimesh.set_instance_transform(i, poses[i])
	hidden.clear()
	for i in poses.size():
		var pose: Transform3D = poses[i]
		var p := Vector2(pose.origin.x, pose.origin.z)
		for center in centers:
			var d: Vector2 = (p - center).abs()
			if maxf(d.x, d.y) < 3.7:
				pose.origin.y -= 4
				node.multimesh.set_instance_transform(i, pose)
				hidden[i] = true
				break
	node.set_meta("hidden", hidden)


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
	# Stripes on both sides of the Alder Creek junction.
	for end in [-1, 1]:
		for i in 12:
			var foot := Vector3(-3.61 + i * .654, .008, -100 + end * 6.52)
			ground.quad(
				foot,
				foot + Vector3.RIGHT * .39,
				foot + Vector3(.39, 0, 1.42),
				foot + Vector3.BACK * 1.42,
				Color("b8b19c")
			)
	# Keep small surface details out of the district-wide road mesh.
	ground.bake(self, true, false, 0, Relief.road())
	ground = Geometry.new()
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
		# Keep the original random sequence and discard subpixel chips.
		if s < .101:
			continue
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
			var line := p + Vector3.UP * .005
			var w := basis.x * .065
			var along := basis.z * 2.34
			ground.quad(
				line - w - along,
				line + w - along,
				line + w + along,
				line - w + along,
				Color("ccaa60")
			)


func _ridges() -> void:
	# Stagger the faces of three mountain chains. The high chain has
	# split, snow-lit tops, the near one a ragged fringe of spruce.
	for layer in 3:
		var count := 144
		var points: Array[Vector3] = []
		var radius := 205.0 + layer * 31.0
		for i in count:
			var a := TAU * i / count + layer * .156
			var dir := Vector3(cos(a), 0, sin(a))
			var relief := .04 * sin(5 * a + layer) + .021 * cos(11 * a + layer * 3.2)
			var height := .068 + layer * .094 + relief + rng.randf_range(-.014, .018 + layer * .009)
			height += layer * (.025 * sin(a * 4.) + .015 * sin(a * 17.) + .007 * cos(a * 31.))
			height *= 1.0 - .62 * pow(maxf(0.0, dir.dot(Vector3(.18, 0, -.984))), 42)
			points.append(dir * radius + Vector3.UP * radius * height)
		for i in count:
			var a := points[i]
			var b := points[(i + 1) % count]
			var c := Vector3(a.x * .92, -9, a.z * .92)
			var d := Vector3(b.x * .92, -9, b.z * .92)
			var stone := Color(layer * .5, rng.randf_range(.15, .94), 0)
			var spur := c.lerp(d, rng.randf_range(-.52, 1.38)) * .956
			spur.y = maxf(-7, minf(a.y, b.y) * rng.randf_range(.33, .76))
			ground.tri(a, spur, c, stone)
			ground.tri(c, spur, d, stone)
			ground.tri(d, spur, b, stone)
			if layer == 2 and minf(a.y, b.y) > 63:
				var snow := Color(1, stone.g, .86)
				var cleft := a.lerp(spur, rng.randf_range(.13, .56))
				ground.tri(a, b, cleft, snow)
				ground.tri(cleft, b, spur, stone)
			else:
				ground.tri(a, b, spur, stone)
			if layer == 0:
				for j in 5:
					var root := a.lerp(b, (j + .5) / 5.) - Vector3.UP * .48
					var edge := (b - a) * .117
					ground.tri(
						root - edge,
						root + edge,
						root + Vector3.UP * rng.randf_range(1.6, 5.1),
						stone
					)


func _utility_lines() -> void:
	var props := Geometry.new()
	var wires := Geometry.new()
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
				var cable := Color("202328")
				var x_edge := Vector3.RIGHT * .018
				var y_edge := Vector3.UP * .018
				wires.quad(last - x_edge, last + x_edge, next + x_edge, next - x_edge, cable)
				wires.quad(last - y_edge, last + y_edge, next + y_edge, next - y_edge, cable)
				last = next
	props.bake(self, true, true, 190)
	var cable_run := MeshInstance3D.new()
	cable_run.mesh = wires.mesh(true, true)
	cable_run.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cable_run.visibility_range_end = 156
	add_child(cable_run)
