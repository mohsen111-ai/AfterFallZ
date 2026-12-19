## Exercise the complete grid, including roads on chunk seams and every entrance.
extends SceneTree

const MAIN = preload("res://main.tscn")
const Atlas = preload("res://world/atlas.gd")

var failed := false


func _initialize() -> void:
	call_deferred("_check")


func _require(ok: bool, description: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", description)


# Sweep the entire patrol path with a standing body as its cell loads.
func _check_routes(game, key: Vector2i) -> void:
	for route in game.infected.routes:
		if Atlas.cell_at(route[0]) != key:
			continue
		var shape := CapsuleShape3D.new()
		shape.height = 1.73
		shape.radius = .33
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = shape
		var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
		for end in [route[0], route[1]]:
			query.transform.origin = end + Vector3.UP * .94
			_require(space.intersect_shape(query, 1).is_empty(), "Patrol spawn fits at " + str(end))
		query.transform.origin = route[0] + Vector3.UP * .94
		query.motion = route[1] - route[0]
		var sweep := space.cast_motion(query)
		_require(sweep[0] == 1, "Clear infected route from " + str(route[0]))


# These are tests of the visible triangles. Physics already had solid walls
# even when the upper and lower sections were missing from the screen.
func _check_shells(land) -> void:
	for style in land._designs.size():
		if style == 6:
			continue
		var home: Node3D = land._designs[style]
		var shell: MeshInstance3D = home.find_children("*", "MeshInstance3D", false, false)[0]
		var triangles := shell.mesh.generate_triangle_mesh()
		for side in [-1, 1]:
			var through: Vector3 = Vector3.RIGHT * side * .3
			for z in [-3.1, .6, 4.2]:
				for y in [.72, 2.22, 2.92]:
					var at := Vector3(5 * side, y, z)
					_require(
						not triangles.intersect_segment(at - through, at + through).is_empty(),
						"Style %d is missing the wall at %s" % [style, at]
					)
			var glass := Vector3(5 * side, 2.17, 1.61)
			_require(
				triangles.intersect_segment(glass - through, glass + through).is_empty(),
				"Side window remains open in style %d" % style
			)
	# Check for a raised market, west clinic stairwell and central clock tower.
	for sample in [Vector3(3, 0, 5.8), Vector3(4, -3.3, 7.6), Vector3(5, 0, 8.6)]:
		var shell: MeshInstance3D = (
			land._designs[int(sample.x)].find_children("*", "MeshInstance3D", false, false)[0]
		)
		var surface := shell.mesh.generate_triangle_mesh()
		var sight := Vector3(sample.y, sample.z, 0)
		_require(
			not (
				surface
				. intersect_segment(sight + Vector3.BACK * 10, sight + Vector3.FORWARD * 10)
				. is_empty()
			),
			"Raised skyline on design %d" % int(sample.x)
		)
		_require(
			surface.intersect_segment(Vector3(0, 1.6, 8), Vector3(0, 1.6, 4)).is_empty(),
			"The shop entrance stays open"
		)
	var pine: TriangleMesh = land._meshes.pine.generate_triangle_mesh()
	for i in 8:
		var p := Vector3(.73, 0, .09).rotated(Vector3.UP, i * TAU / 8)
		var hit := pine.intersect_segment(p + Vector3.UP * 2, p + Vector3.UP * 3.1)
		_require(not hit.is_empty() and hit.normal.y < 0, "Pine canopy covers sector %d" % i)
	_require(
		not pine.intersect_segment(Vector3(.4, 3.1, 0), Vector3(0, 3.1, 0)).is_empty(),
		"Trunk reaches inside the lowest branches"
	)


func _check_shadow(model: MeshInstance3D) -> void:
	var proxy := model.get_child(0) as MeshInstance3D
	_require(
		(
			model.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			and proxy != null
			and proxy.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			and proxy.mesh.get_faces().size() < model.mesh.get_faces().size()
			and proxy.mesh.get_aabb().size.length() > model.mesh.get_aabb().size.length() * .8
		),
		"Reduced shadow geometry at " + str(model.get_path())
	)


func _check_slots(forest) -> void:
	var count := 0
	for group in forest._members.size():
		var members: Array = forest._members[group]
		for slot in members.size():
			var id: int = members[slot]
			var expected: int = forest._types[id] if forest._selected[id] else forest._near.size()
			_require(group == expected and forest._slots[id] == slot, "Unique tree batch slot")
			count += 1
	_require(count == forest._poses.size(), "Every tree has a batch slot")


func _detail(land) -> void:
	var stand = land._forests[Vector2i.ZERO]
	var anchor: Vector3 = stand._poses[0].origin
	var point := Vector2(anchor.x, anchor.z)
	stand.follow(point, 28.)
	_require(stand._selected[0] == 1, "A nearby tree has full limbs")
	stand.follow(point + Vector2.RIGHT * 30., 28.)
	_require(stand._selected[0] == 1, "A tree at the detail boundary retains its limbs")
	stand.follow(point + Vector2.RIGHT * 34., 28.)
	_require(stand._selected[0] == 0, "A remote tree returns to the skyline batch")
	stand.follow(point + Vector2.RIGHT * 26., 28.)
	_require(stand._selected[0] == 1, "Driving back restores the tree")
	stand.follow(point + Vector2.RIGHT * 26., 18.)
	_require(stand._selected[0] == 0, "A setting change works at rest")
	_check_slots(stand)
	var model = stand._near[0].mesh
	land.chase(Vector3(1, -3, 4))
	_require(stand._near[0].mesh != model, "Vehicle switches to chase foliage")
	land.chase(Vector3.ZERO)
	_require(stand._near[0].mesh == model, "Exit restores full foliage")
	for hull in land._casters.values():
		_require(hull.get_faces().size() <= 14 * 3, "Lightweight tree shadow")
	var grid := preload("res://world/relief.gd").outer_grid()
	var area := 0
	for i in range(0, grid.size(), 3):
		var a := Vector2(grid[i] % 21, floori(grid[i] / 21.))
		var b := Vector2(grid[i + 1] % 21, floori(grid[i + 1] / 21.))
		var c := Vector2(grid[i + 2] % 21, floori(grid[i + 2] / 21.))
		var twice := (b - a).cross(c - a)
		_require(twice > 0., "Terrain faces upwards")
		area += int(twice)
	_require(area == 800, "Coarse terrain covers a complete cell")
	for i in 21:
		for edge in [i, 420 + i, i * 21, i * 21 + 20]:
			_require(grid.has(edge), "All shared edge samples remain in distant terrain")


func _check() -> void:
	var game = MAIN.instantiate()
	root.add_child(game)
	var land = game.district.landscape
	_check_shells(land)
	_detail(land)
	var visited := {}
	var outfits := {}
	var people := 0
	var fleet := {}
	var styles := {}
	var letters := {}
	var species := {}
	var entries := 0
	var camps := 0
	var peak := 0
	var peak_nodes := 0
	var timings: Array[int] = []
	land.follow(Vector3(-450, 0, -450), true)
	for row in 10:
		for col in 10:
			var x := (9 - col) if row % 2 else col
			var center := Vector3(x * 100 - 450, 0, row * 100 - 450)
			for i in 40:
				var start := Time.get_ticks_usec()
				land.follow(center)
				var elapsed := Time.get_ticks_usec() - start
				if elapsed > 100:
					timings.append(elapsed)
				await process_frame
				if land._queue.is_empty() and land._details.is_empty() and land._retiring.is_empty():
					break
			peak = maxi(peak, land.active.size())
			peak_nodes = maxi(peak_nodes, get_node_count())
			var key := Atlas.cell_at(center)
			_require(
				land._queue.is_empty() and land._details.is_empty() and land.active.has(key),
				"Stream center %s" % key
			)
			visited[key] = true
			_require(land._forests.size() == land.active.size(), "Forest cells match streamed terrain")
			var forest = land._forests[key]
			_check_slots(forest)
			var visible: int = forest.multimesh.visible_instance_count
			for batch in forest._near:
				visible += batch.visible_instance_count
			_require(visible == forest._poses.size(), "One render instance per tree at " + str(key))
			_check_routes(game, key)
			var district_cell: Node3D = land.active[key]
			for person in district_cell.find_children("*", "MeshInstance3D", true, false):
				if person.has_meta("fallen"):
					_check_shadow(person)
					people += 1
					outfits[person.get_meta("fallen")] = true
			for id in land.fleet.garage.cars.size():
				var record: Dictionary = land.fleet.garage.cars[id]
				if Atlas.cell_at(record.pos) == key:
					_require(land.fleet.active.has(id), "Vehicle streams into its current cell")
					var site: StaticBody3D = land.fleet.active[id]
					var meshes = site.find_children("*", "MeshInstance3D", true, false)
					meshes = meshes.filter(
						func(node):
							return (
								node.mesh is ArrayMesh
								and (
									node.cast_shadow
									!= GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
								)
							)
					)
					if meshes.size() == 1:
						_check_shadow(meshes[0])
					_require(
						meshes.size() == 1 and meshes[0].mesh.get_aabb().size.z > 3.7,
						"Vehicle has a full size mesh"
					)
					fleet[land.fleet.Garage.name_of(id)] = true
			for site in district_cell.get_children():
				if (
					site is MultiMeshInstance3D
					and site.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				):
					species[site.multimesh.mesh] = true
				if site.has_meta("style"):
					styles[site.get_meta("style")] = true
				if not site.has_meta("lot"):
					continue
				# A house has a clear opening up the center. The tents are props.
				var base: Vector3 = site.global_position
				var forward: Vector3 = site.global_basis.z
				var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
				var ray := PhysicsRayQueryParameters3D.create(
					base + forward * 7.8 + Vector3.UP,
					base + forward * 3.4 + Vector3.UP,
					1,
					[game.walker.get_rid()]
				)
				_require(
					space.intersect_ray(ray).is_empty(), "Open path at " + site.get_meta("lot")
				)
				var body: StaticBody3D = site.get_child(0)
				var containers := {}
				for shape in body.get_children():
					if (
						shape.has_meta("field")
						and str(shape.get_meta("field")).ends_with("/Read note")
					):
						var key_name: String = shape.get_meta("field").get_slice("/", 0)
						_require(
							preload("res://world/sites.gd").NOTES.has(key_name),
							"Letter text at " + key_name
						)
						letters[key_name] = true
					if shape.has_meta("cache"):
						var name: String = shape.get_meta("cache")
						_require(
							not containers.has(name),
							"Distinct cache keys at " + site.get_meta("lot")
						)
						containers[name] = true
				var address: String = site.get_meta("lot").trim_suffix("/")
				if Atlas.GUARDED.has(address):
					var reward: Array = Atlas.GUARDED[address]
					_require(containers.has(reward[0]), "Searchable guarded cache at " + address)
				if containers.has("Camp trunk"):
					camps += 1
				else:
					_require(
						(
							(containers.has("Refrigerator") and containers.size() == 5)
							or (
								containers.is_empty()
								and site.get_meta("lot").trim_suffix("/") in game.Survivor.CLEARED
							)
						),
						"Container layout at " + site.get_meta("lot")
					)
					entries += 1
	print(
		"Vehicle models ",
		fleet.size(),
		", trees ",
		species.size(),
		", layouts ",
		styles.size(),
		", survivors ",
		people,
		", variations ",
		outfits.size()
	)
	_require(fleet.size() == 4 and species.size() >= 7, "Vehicle and tree variety")
	_require(letters.size() == 16, "Each rebuilt address has a distinct letter")
	_require(styles.size() == 17, "All original layouts and six new floor plans appear")
	_require(people == 40 and outfits.size() == 16, "All fallen survivor placements and variations")
	_require(visited.size() == 100 and peak <= 25, "District coverage and memory bounds")
	_require(entries == 36 and camps == 8, "All authored sites present exactly once")
	land.follow(Vector3(1, 0, 1), true)
	# Reverse course before a grove has finished. Discard its pending jobs.
	land.follow(Vector3(150, 0, 1))
	_require(not land._details.is_empty(), "Distant vegetation streams separately")
	_require(land._retiring.size() == 4, "Only one of five cells retires on crossing")
	_require(land.active.size() == 25, "Retirement and admission stay within the cell budget")
	land.follow(Vector3(1, 0, 1), true)
	_require(
		land._details.is_empty() and land._retiring.is_empty() and land.active.size() == 25,
		"Canceled work leaves a complete neighborhood"
	)
	var original = land.active.duplicate()
	for i in [-3, 2, -2, 4, -5]:
		land.follow(Vector3(i, 0, -i))
	_require(land.active == original, "Steering across highway center does not churn chunks")
	print(
		(
			"District sweep: %d cells, %d buildings, %d camps, %d cells and %d nodes at peak"
			% [visited.size(), entries, camps, peak, peak_nodes]
		)
	)
	timings.sort()
	if timings.size() > 0:
		print(
			(
				"Streaming time in microseconds, p50/p95/max: %d/%d/%d"
				% [timings[timings.size() >> 1], timings[floori(timings.size() * .95)], timings[-1]]
			)
		)
	game.queue_free()
	await process_frame
	OS.delay_msec(120)
	await process_frame
	if not failed:
		print("District sweep complete")
	quit(1 if failed else 0)
