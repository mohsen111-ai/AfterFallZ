## Scripted traversals use the actual player capsule, stairs and streamed floors.
extends SceneTree
const MAIN = preload("res://main.tscn")
var game
var failed := 0
var pack_id := ""
const Atlas = preload("res://world/atlas.gd")
const Survivor = preload("res://player/survivor.gd")


func _initialize() -> void:
	call_deferred("_check")


func expect(ok: bool, note: String) -> void:
	if not ok:
		printerr("FAIL: ", note)
		failed += 1
	else:
		print("PASS: ", note)


func _walk(home: Node3D, start: Vector3, end: Vector3) -> void:
	var player: CharacterBody3D = game.walker
	player.global_position = home.to_global(start + Vector3.UP * .065)
	player.velocity = Vector3.ZERO
	var travel := Vector3(0, 0, signf(end.z - start.z))
	for i in 206:
		var at := home.to_local(player.global_position)
		player.velocity = (
			home.global_basis * travel * (3.3 if absf(at.z - end.z) > .071 else 0.)
			+ Vector3.DOWN * .45
		)
		player.move_and_slide()
		await physics_frame
		if at.distance_to(end) < .12 and player.is_on_floor():
			break
	var finish := home.to_local(player.global_position)
	expect(
		finish.distance_to(end) < .19,
		"%s  %s to %s reached %s" % [home.get_meta("lot"), start, end, finish]
	)


func _drop_upstairs(house: Node3D) -> void:
	var player: CharacterBody3D = game.walker
	player.global_position = house.to_global(Vector3(1.47, 3.205, -2.81))
	player.global_basis = house.global_basis * Basis(Vector3.UP, PI)
	player.stop()
	game.run.bag["water"] = 1
	game.camp.begin("water", 1)
	pack_id = game.camp.confirm(player)
	expect(
		not pack_id.is_empty() and absf(game.run.camps[pack_id][1].y - 3.2) < .03,
		"Drop supplies upstairs"
	)


func _roof_test(house: Node3D, plan: int) -> void:
	var shell: MeshInstance3D = house.find_children("*", "MeshInstance3D", false, false)[0]
	var triangles := shell.mesh.generate_triangle_mesh()
	var ridge := triangles.intersect_segment(Vector3(.1, 12, 1), Vector3(.1, 2, 1))
	var eave := triangles.intersect_segment(Vector3(4.6, 12, 1), Vector3(4.6, 2, 1))
	expect(
		not ridge.is_empty() and not eave.is_empty() and ridge.position.y > eave.position.y + 1.,
		"Closed pitched roof on plan %d" % plan
	)


func _check() -> void:
	game = MAIN.instantiate()
	root.add_child(game)
	game._command("start")
	game.set_process(false)
	game.set_physics_process(false)
	game.walker.set_physics_process(false)
	game.walker.set_process(false)
	game.infected.reset()
	for limit in game.Graphics.FPS:
		game._change("fps", limit)
		expect(Engine.max_fps == limit, "Cap %d" % limit)
	game._change("resolution", "75%")
	game._change("shadows", "OFF")
	game._change("aa", "MSAA 2X")
	game._change("foliage", "SPARSE")
	game._change("adaptive", true)
	game._save_settings()
	game.prefs.fps = 30
	game._load_settings()
	expect(
		(
			game.prefs.fps == 120
			and game.prefs.adaptive
			and is_equal_approx(root.scaling_3d_scale, .75)
			and not game.district.sunlight.shadow_enabled
			and root.msaa_3d == Viewport.MSAA_2X
		),
		"Independent overrides survive reload"
	)
	game._show("settings")
	game._command("graphics")
	expect(game.state == "graphics" and game.menu.visible, "Graphics controls open")
	game._command("back")
	expect(game.state == "settings", "Graphics returns to settings")
	game._change("quality", "HIGH")
	expect(
		game.prefs.aa == "PRESET" and game.district.sunlight.shadow_enabled,
		"Preset clears overrides"
	)
	game._change("resolution", "NATIVE")
	game._change("aa", "MSAA 4X")
	expect(game.Graphics.label(game.prefs) == "HIGH / CUSTOM", "Manual override is visible")
	game._command("graphics")
	for child in game.menu.get_children():
		if child is Button and child.get("caption") == "APPLY BALANCED 60":
			child.pressed.emit()
			break
	expect(
		(
			game.Graphics.label(game.prefs) == "BALANCED 60"
			and Engine.max_fps == 60
			and root.msaa_3d == Viewport.MSAA_DISABLED
			and game.district.sunlight.directional_shadow_max_distance == 26.
			and game.district.landscape._distance == 1
			and game.district.landscape._density == 1
			and game.prefs.textures == "FULL" and game.prefs.adaptive
		),
		"Balanced button applies the complete 60 FPS profile"
	)
	game.prefs.aa = "MSAA 4X"
	game._load_settings()
	expect(game.Graphics.label(game.prefs) == "BALANCED 60", "Balanced settings persist")
	game._command("back")
	game._change("quality", "HIGH")
	var scale = game.Graphics.new()
	var us := 1
	for i in 148:
		scale.sample(us, 60)
		us += 18100
	expect(scale.factor < 1., "Sustained 55 FPS activates adaptation at 60")
	scale.reset()
	for i in 301:
		scale.sample(us, 120)
		us += 20000
	expect(scale.factor < .93 and scale.factor >= .76, "Sustained overload scales down")
	for i in 2050:
		scale.sample(us, 120)
		us += 8310
	expect(is_equal_approx(scale.factor, 1.), "Stable headroom recovers")
	scale.reset(1224., 60)
	for i in 360:
		scale.sample(us, 120)
		us += 50000 if i == 18 else 16667
	expect(scale.factor == 1., "A single hitch and a 60 Hz display preserve resolution")
	for i in 180:
		scale.sample(us, 60)
		us += 22222
	expect(
		scale.factor < .76 and scale.factor * 1224. >= 639.99,
		"Persistent 45 FPS can pass the old native floor"
	)
	scale.reset(900., 60)
	for i in 17:
		scale.sample(us, 60)
		us += 50000
	expect(scale.factor < .9, "Sustained 20 FPS triggers a reduction in under a second")
	for i in 80:
		scale.sample(us, 60)
		us += 50000
	expect(is_equal_approx(scale.factor * 900., 640.), "Balanced 60 retains 640 lines")
	game._show("play")
	game.walker.set_physics_process(false)
	game.walker.set_process(false)
	game.district.landscape.follow(Vector3.ZERO, true)
	await physics_frame
	var layouts := {}
	var below := Vector3.ZERO
	for cell in game.district.landscape.active.values():
		for house in cell.get_children():
			if not house.has_meta("style") or house.get_meta("style") < 11:
				continue
			var id: int = house.get_meta("style")
			if layouts.has(id):
				continue
			layouts[id] = true
			if id in [12, 13, 14, 16]:
				_roof_test(house, id)
			if id in [13, 14]:
				var bay: Vector3 = house.to_global(Vector3(7.1, .05, 0.))
				expect(
					Atlas.sheltered(bay) and Atlas.surface_at(bay) == &"concrete",
					"Dry garage and concrete steps"
				)
			if id in [11, 12]:
				expect(
					not Atlas.sheltered(house.to_global(Vector3(.5, 3.21, 6.))),
					"Balcony exposed to weather"
				)
			var floors := {}
			var keys := {}
			for shape in house.get_child(0).get_children():
				if shape.has_meta("cache"):
					floors[floori(shape.position.y / 3.2)] = true
					keys[shape.get_meta("cache")] = true
				if shape.has_meta("field") and str(shape.get_meta("field")).ends_with("/Read note"):
					expect(
						preload("res://world/sites.gd").NOTES.has(
							shape.get_meta("field").get_slice("/", 0)
						),
						"Local letter has text"
					)
			expect(
				keys.size() == 5 and floors.size() == [3, 2, 2, 1, 2, 2][id - 11],
				"Searchable floors on plan %d" % id
			)
			if id in [11, 12, 13, 15]:
				await _walk(house, Vector3(3.91, 0, 3.73), Vector3(3.91, 3.2, -3.55))
				await _walk(house, Vector3(3.91, 3.2, -3.55), Vector3(3.91, 0, 3.73))
			if id == 11:
				_drop_upstairs(house)
				await _walk(house, Vector3(-3.91, 3.2, 3.73), Vector3(-3.91, 6.4, -3.55))
				await _walk(house, Vector3(-3.91, 6.4, -3.55), Vector3(-3.91, 3.2, 3.73))
			if id in [11, 12]:
				await _walk(house, Vector3(0, 3.2, 3.6), Vector3(0, 3.2, 6.13))
			if id == 16:
				await _walk(house, Vector3(-1.95, 0, -2.91), Vector3(-1.95, -2.64, 2.38))
				expect(game.Relief.water_depth(game.walker.position) == 0, "Dry cellar")
				below = game.walker.position
				expect(game._save_run(), "Save below ground")
				await _walk(house, Vector3(-1.95, -2.64, 2.38), Vector3(-1.95, 0, -2.87))
	expect(layouts.size() == 6, "All new plans visited")
	# Reload only after the sweep. Loading a save can evict any previously held cell.
	game.walker.position = below
	expect(game._save_run(), "Save all floors")
	game._begin(true)
	expect(game.walker.position.is_equal_approx(below), "Reload below ground")
	expect(
		game.run.camps.has(pack_id) and game.run.camps[pack_id][1].y > 3.19,
		"Saved pack stays upstairs"
	)
	var old := Survivor._read(Survivor.PATH)
	old.version = 7
	old.position = Vector3(-18, 0, -73)
	var f := FileAccess.open(Survivor.PATH, FileAccess.WRITE)
	f.store_var(old)
	f.close()
	var migrated := Survivor.new()
	expect(
		(
			migrated.restore()
			and migrated.needs_settle
			and migrated.position == old.position
			and migrated.camps.has(pack_id)
		),
		"Version 7 loads and requests a collision check"
	)
	game.queue_free()
	await process_frame
	OS.delay_msec(200)
	await process_frame
	await process_frame
	print("Renewal checks complete: %d failed" % failed)
	quit(1 if failed else 0)
