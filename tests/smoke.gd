## Run through tools/test.sh, which isolates user data from real player settings.
extends SceneTree

const MAIN = preload("res://main.tscn")

var failures := 0
var game


func _initialize() -> void:
	call_deferred("_run")


func _expect(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", description)
	else:
		print("PASS: ", description)


func _touch(id: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _drag(id: int, point: Vector2, offset: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = point
	event.relative = offset
	root.push_input(event, true)


func _click(caption: String) -> void:
	for child in game.menu.get_children():
		if child is Button and child.get("caption") == caption:
			var pos: Vector2 = child.get_global_rect().get_center()
			var motion := InputEventMouseMotion.new()
			motion.position = pos
			root.push_input(motion, true)
			for pressed in [true, false]:
				var event := InputEventMouseButton.new()
				event.button_index = MOUSE_BUTTON_LEFT
				event.pressed = pressed
				event.position = pos
				root.push_input(event, true)
			return
	_expect(false, "Missing button " + caption)


# Steer by the same input vector as the thumbstick. No teleports between panels.
func _walk_to(point: Vector2) -> bool:
	for tick in 240:
		var pos: Vector3 = game.walker.position
		var offset := Vector3(point.x - pos.x, 0, point.y - pos.z)
		if offset.length() < .32:
			game.walker.move_stick = Vector2.ZERO
			return true
		var local: Vector3 = game.walker.basis.inverse() * offset
		game.walker.move_stick = Vector2(local.x, local.z).limit_length()
		await physics_frame
	printerr("Route blocked at ", game.walker.position, " walking to ", point)
	return false


func _dispose_scene() -> void:
	game.queue_free()
	await process_frame
	# The audio mixer runs on real time even under --fixed-fps.
	OS.delay_msec(100)
	await process_frame
	await process_frame


func _check_rendering() -> void:
	game._change("quality", "HIGH")
	var sun: DirectionalLight3D = game.district.sunlight
	_expect(
		(
			sun.shadow_enabled
			and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL
			and sun.directional_shadow_fade_start < 1.0
		),
		"Shadows fade without switching cascades"
	)
	_expect(
		(
			is_equal_approx(game.scale_for("HIGH", 1224, 30) * 1224, 960.0)
			and is_equal_approx(game.scale_for("HIGH", 1224) * 1224, 900.0)
			and is_equal_approx(game.scale_for("HIGH", 1224, 90) * 1224, 864.0)
			and is_equal_approx(game.scale_for("HIGH", 1224, 120) * 1224, 800.0)
			and is_equal_approx(game.scale_for("MEDIUM", 1224) * 1224, 800.0)
			and is_equal_approx(game.scale_for("LOW", 1224) * 1224, 640.0)
			and is_equal_approx(game.scale_for("HIGH", 720), 1.0)
		),
		"3D resolution bounded on high density screens"
	)
	game._change("fps", 60)
	_expect(root.msaa_3d == Viewport.MSAA_DISABLED, "High 60 avoids multisample overhead")
	game._change("aa", "FXAA")
	game._change("fps", 120)
	_expect(
		root.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA
		and root.msaa_3d == Viewport.MSAA_DISABLED,
		"Manual FXAA survives frame limit changes"
	)
	game._change("quality", "MEDIUM")
	_expect(
		root.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED and root.msaa_3d == Viewport.MSAA_DISABLED and sun.shadow_enabled,
		"Medium keeps shadows without MSAA"
	)
	game._change("fps", 30)
	_expect(Engine.max_fps == 30, "30 FPS cap")
	game._change("fps", 60)
	_expect(Engine.max_fps == 60, "60 FPS cap")

	# Simulate a 50 ms stall, then enough frames to age it out of the five-second window.
	var hud = game.hud
	hud._measure(1)
	hud._measure(50001)
	var now := 50001
	for i in 99:
		now += 16667
		hud._measure(now)
	_expect(is_equal_approx(hud.low_fps(hud._frame_times), 20.0), "1% low captures a brief stall")
	for i in 210:
		now += 16667
		hud._measure(now)
	_expect(roundi(hud.low_fps(hud._frame_times)) == 60, "Old frame spikes expire")


func _check_steps() -> void:
	var samples := {
		&"water": Vector3(78, -1.2, -36),
		&"asphalt": Vector3(0, 0, 0),
		&"concrete": Vector3(8, 0, 3),
		&"gravel": Vector3(-4.75, 0, 0),
		&"grass": Vector3(-7, 0, 0),
		&"wood": Vector3(-17, 0, -45)
	}
	var hashes := {}
	for surface in samples:
		game.walker.step.emit(samples[surface])
		var first: AudioStreamWAV = game.sound._steps.stream
		var variants: Array = game.sound._bank._clips[surface]
		game.walker.step.emit(samples[surface])
		var second: AudioStreamWAV = game.sound._steps.stream
		_expect(
			first in variants and second in variants and first != second,
			"Different steps on " + str(surface)
		)
		for clip in variants:
			if not clip.data.is_empty():
				hashes[hash(clip.data)] = true
	_expect(hashes.size() == 30, "Distinct samples for all six surfaces")


func _tap(pos: Vector2) -> void:
	_touch(6, pos, true)
	_touch(6, pos, false)


func _check_district() -> void:
	var land = game.district.landscape
	_expect(land.active.size() == 25, "Only the 5 by 5 neighborhood is loaded")
	var path := [Vector2(5.6, -22), Vector2(0, -36), Vector2(-7, -45), Vector2(-14.2, -45)]
	for point in path:
		if not await _walk_to(point):
			_expect(false, "Walk past former roadblock and through front door")
			return
	_expect(true, "Walk past former roadblock and through front door")
	for frame in 16:
		await physics_frame
	var target := Vector3(-13.16, .32, -42.72)
	game.walker.camera.look_at(target)
	game.walker.rotation.y = game.walker.camera.rotation.y
	for frame in 3:
		await physics_frame
	var key := "-17,-45/Supply crate"
	_expect(game._focused == key, "Aim at a supply crate in a streamed house")
	_tap(game.hud.center("use"))
	await process_frame
	_expect(game.state == "pack" and game.pack.key == key, "Touch opens the selected container")
	if game.state != "pack":
		return
	var offset: Vector2 = game.pack._offset()
	var initial: Dictionary = game.run.opened[key].duplicate()
	var stats: Vector3 = game.run.vitals
	for i in 10:
		await physics_frame
	_expect(game.run.vitals == stats, "Backpack pauses needs")
	_tap(offset + Vector2(660, 169))
	_expect(game.run.opened[key].size() == initial.size() - 1, "Take one stack")
	_tap(offset + game.pack.ALL.get_center())
	_expect(
		game.run.opened[key].is_empty() and game.run.bag == initial,
		"Take all preserves item counts"
	)
	_tap(offset + game.pack.CLOSE.get_center())
	_tap(game.hud.center("pack"))
	_expect(game.state == "pack" and game.pack.key == "", "Backpack button opens district map")
	game.run.vitals = Vector3(40, 40, 40)
	var before: Vector3 = game.run.vitals
	_tap(offset + Vector2(220, 201))
	_expect(game.run.vitals != before and game.run.bag != initial, "Use one consumable by touch")
	_tap(offset + game.pack.CHART.get_center() + Vector2(89.6, 44.8))
	_expect(game.run.marker.is_equal_approx(Vector2(200, 100)), "Map pin uses district coordinates")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_expect(
		(
			game.state == "play"
			and Vector2(game.hud.goal.x, game.hud.goal.z).is_equal_approx(Vector2(200, 100))
		),
		"Back returns to the pinned route"
	)
	var saved_pos: Vector3 = game.walker.position
	var saved_bag: Dictionary = game.run.bag.duplicate()
	var saved_vitals: Vector3 = game.run.vitals
	game._back()
	_click("SAVE GAME")
	_expect(game.state == "play", "Save button returns to play")
	await _dispose_scene()
	game = MAIN.instantiate()
	root.add_child(game)
	await process_frame
	_click("CONTINUE")
	_expect(
		(
			game.walker.position.is_equal_approx(saved_pos)
			and game.run.bag == saved_bag
			and game.hud.completed == 3
			and game.run.vitals.is_equal_approx(saved_vitals)
			and game.run.marker.is_equal_approx(Vector2(200, 100))
		),
		"Recreate game from disk with position, inventory, vitals, panels and marker"
	)
	land = game.district.landscape
	var old: Node = land.active[Vector2i(-1, -1)]
	land.follow(Vector3(496, 0, 496), true)
	_expect(
		not old.is_inside_tree() and land.active.size() == 9,
		"Far buildings unload and corner is bounded"
	)
	land.follow(saved_pos, true)
	_expect(
		land.active[Vector2i(-1, -1)] != old and game.run.search(key).is_empty(),
		"Unloaded crate stays empty after reload"
	)
	game.walker.position = Vector3(-11.35, 0, -42.72)
	game.walker.stop()
	game.walker.camera.look_at(target)
	for frame in 3:
		await physics_frame
	_expect(game.walker.search_target() == "", "No searching through walls")
	game.walker.position = saved_pos
	game.walker.stop()
	var profile = game.Survivor.new()
	var second = game.Survivor.new()
	second.world_seed = profile.world_seed
	_expect(profile.search(key) == second.search(key), "Deterministic loot per world and container")
	profile.vitals = Vector3(90, 30, 35)
	profile.advance(10, true)
	_expect(
		profile.vitals.y < 30 and profile.vitals.z < 35 and profile.vitals.x == 90,
		"Food and water drain before health"
	)
	profile.vitals = Vector3(90, 0, 0)
	profile.advance(10, false)
	_expect(profile.vitals.x < 90, "Exhausted needs drain health")
	profile.bag = {"water": 1, "beans": 1, "bandage": 1}
	_expect(
		(
			profile.use("water")
			and profile.use("beans")
			and profile.use("bandage")
			and profile.bag.is_empty()
			and profile.vitals.x == 100
			and not profile.use("water")
		),
		"Consume, heal and prevent double use"
	)
	_expect(profile.save() and profile.save(), "Rotating save and backup")
	var damaged := FileAccess.open(profile.PATH, FileAccess.WRITE)
	damaged.store_string("bad")
	damaged.close()
	_expect(
		second.restore() and second.world_seed == profile.world_seed,
		"Recover from interrupted save"
	)
	game._save_run()


func _check_balance() -> void:
	var idle = game.Survivor.new()
	var active = game.Survivor.new()
	var sprint = game.Survivor.new()
	idle.advance(600, false, false)
	active.advance(600, false)
	sprint.advance(600, true)
	_expect(
		(
			idle.vitals.y > 67
			and idle.vitals.z > 58
			and active.vitals.z > 50
			and sprint.vitals.z < active.vitals.z
		),
		"Ten minutes idle, walking and sprinting have distinct costs"
	)
	active.advance(2280, false)
	_expect(is_equal_approx(active.hours, 41.0), "A day lasts 48 real minutes")
	var total := 0
	var maximum := 0
	var clinics := 0
	for seed_id in 500:
		var profile = game.Survivor.new()
		profile.world_seed = seed_id * 135863
		var count := 0
		for box in [
			"Nightstand", "Refrigerator", "Kitchen drawers", "Writing desk", "Supply crate"
		]:
			var stack: Dictionary = profile.search("44,-84/" + box)

			for quantity in stack.values():
				total += int(quantity)
				count += int(quantity)
		maximum = maxi(maximum, count)
		clinics += int(profile.search("18,-77/Medical case").get("bandage", 0))
	print(
		"500 furnished homes, mean items ",
		total / 500.0,
		", max supplies ",
		maximum,
		", clinic hits ",
		clinics
	)
	_expect(
		total in range(140, 201) and maximum == 1 and clinics == 500,
		"Scarce supplies and medicine in the right places"
	)
	var empty := 0
	for code in active.CLEARED:
		if active.search(code + "/Nightstand").is_empty():
			empty += 1
	_expect(empty == 6, "Picked-over houses stay empty")

	var order_ok := true
	var one_per_site := true
	var slots := [
		"Refrigerator",
		"Writing desk",
		"Nightstand",
		"Supply crate",
		"Kitchen drawers",
		"Produce crate",
		"Medical case",
		"Parcel bin",
		"Store cabinet",
		"Front desk",
		"Camp trunk"
	]
	for lot in game.PassScene.Atlas.LOTS:
		var address := "%d,%d/" % [lot[0], lot[1]]
		var same = game.Survivor.new()
		same.world_seed = active.world_seed
		var stock := 0
		for i in slots.size():
			same.search(address + slots[-1 - i])
			for qty in active.search(address + slots[i]).values():
				stock += qty
		for slot in slots:
			order_ok = order_ok and same.search(address + slot) == active.search(address + slot)
		one_per_site = one_per_site and stock <= 1
	_expect(
		one_per_site and active.search("-17,-45/Supply crate") == {"water": 1},
		"Each fresh address has at most one item, including the starter home"
	)
	_expect(order_ok, "Search order never changes the loot layout")
	var special_max := 0
	for key in active.SPECIAL:
		var amount := 0
		for qty in active.search(key).values():
			amount += qty
		special_max = maxi(special_max, amount)
	_expect(special_max == 1, "Each special cache has one item")


func _visit(p: Vector3, target: Vector3) -> void:
	game.district.landscape.follow(p, true)
	game.walker.position = p
	game.walker.stop()
	game.walker.camera.look_at(target)
	game.walker.rotation.y = game.walker.camera.rotation.y
	for i in 6:
		await physics_frame


func _check_valley() -> void:
	_check_balance()
	var hill := Vector2(-246, 42)
	var legacy := {
		"version": 1,
		"hp": Vector3(85, 66, 60),
		"seed": 77,
		"panels": 3,
		"arrived": true,
		"scavenged": true,
		"marker": Vector2(22, -85),
		"angles": Vector2.ZERO,
		"position": Vector3(hill.x, 0, hill.y),
		"bag": {"bandage": 40},
		"opened": {"-17,-45/Supply crate": {}}
	}
	var file := FileAccess.open(game.Survivor.PATH, FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	game._command("continue")
	for i in 5:
		await physics_frame
	var height: float = game.Relief.height(hill)
	_expect(
		height > 1 and absf(game.walker.position.y - height) < .12,
		"A flat-world save lands on the new hill"
	)
	_expect(
		(
			game.run.bag == legacy.bag
			and game.run.opened == legacy.opened
			and game.hud.completed == 3
			and game.run.marker == legacy.marker
		),
		"Old saves preserve stock, searches, route and power"
	)
	_tap(game.hud.center("flashlight"))
	_tap(game.hud.center("crouch"))
	_expect(
		game.walker.torch.visible and game.walker.crouched, "Touch flashlight and crouch controls"
	)
	game._command("pack")
	var frozen: float = game.run.hours
	_tap(game.pack._offset() + Vector2(58, 192))
	await process_frame
	_expect(
		(
			game.pack.inspected == "bandage"
			and game.run.bag == legacy.bag
			and game.run.hours == frozen
		),
		"Inspect an item without using it or advancing time"
	)
	game._back()
	game.run.hours = 22
	game._save_run()
	var check = game.Survivor.new()
	_expect(
		check.restore() and check.hours == 22 and check.flashlight and check.crouched,
		"New save remembers time, stance and flashlight"
	)
	_tap(game.hud.center("crouch"))
	for i in 12:
		await physics_frame
	var weather = game.district.weather
	weather.refresh(22, 1.0, true)
	_expect(
		weather.Relief.road().get_shader_parameter("rain") > .95, "Wet pavement follows a rainstorm"
	)
	_expect(
		weather.daylight < .1 and weather.rain > .95 and weather._lamps[0].visible,
		"Rain and tower-powered lamps at night"
	)
	_expect(
		(
			weather.Relief.house().get_shader_parameter("sunlight") == 0.0
			and weather.Relief.ranges().get_shader_parameter("mist") > .6
		),
		"Rain obscures the ridges and no sun patch remains at night"
	)
	weather._room_light(Vector3(-17, 1, -45))
	var evening: float = weather._bounce.light_energy
	weather.refresh(17, 1.0, true)
	weather._room_light(Vector3(-17, 1, -45))
	_expect(
		weather._bounce.visible and weather._bounce.light_energy > evening,
		"Indoor lighting tracks daylight"
	)
	var gate: Dictionary = game.Home.gate(0)
	gate.opened = false
	weather._room_light(Vector3(-17, 1, -45), gate)
	_expect(
		(
			not weather._bounce.visible
			and weather._skylight.visible
			and weather.Relief.house().get_shader_parameter("shutter").is_equal_approx(
				Vector2(gate.at.x, gate.at.z)
			)
		),
		"An intact closed shutter blocks entrance light but keeps the side window lit"
	)
	gate.hp = 0
	weather._room_light(Vector3(-17, 1, -45), gate)
	_expect(
		(
			weather._bounce.visible
			and weather.Relief.house().get_shader_parameter("sunlight") > .9
			and weather.Relief.house().get_shader_parameter("shutter").x > 500
		),
		"A breached shutter admits sun again"
	)
	weather._room_light(Vector3(0, 1, 0))
	_expect(not weather._skylight.visible, "Indoor lights switch off away from homes")
	_expect(
		weather.daylight > .9 and weather.forecast == "Clear" and not weather._lamps[0].visible,
		"Clear afternoon and automatic lights"
	)
	_expect(
		weather.Relief.road().get_shader_parameter("rain") == 0.0,
		"Clearing weather dries the pavement"
	)
	await _visit(Vector3(9.3, .05, -9.47), Vector3(9.3, 2.12, -11.47))
	_tap(game.hud.center("use"))
	_expect(
		game.state == "pack" and game.pack.key == "dispatch/Read note",
		"Read the evacuation order at the service shop"
	)
	if game.state == "pack":
		game._back()
	await _visit(Vector3(-17.64, .05, -42.14), Vector3(-18.31, 1.93, -40.33))
	_tap(game.hud.center("use"))
	_expect(
		game.state == "pack" and game.pack.key == "atlas/Read note",
		"Follow Mara’s message to the map inside the red house"
	)
	if game.state == "pack":
		game._back()
	await _visit(Vector3(2.1, 0, -53), Vector3(2.1, 1.33, -54.94))
	_expect(
		game._focused == "bus/Read note" and game.run.discovered.has("Last convoy"),
		"Discover the bus and focus its note"
	)
	_tap(game.hud.center("use"))
	_expect(
		game.state == "pack" and game.pack.key == "bus/Read note", "Read the driver's log by touch"
	)
	if game.state == "pack":
		game._back()
	await _visit(Vector3(-19.0, .05, -48.42), Vector3(-20.53, .31, -48.42))
	# Let the convoy patrol check sight again after entering the shelter.
	for frame in 16:
		await physics_frame
	_expect(game._focused.begins_with("rest/"), "Bedroom has a usable bed")
	_tap(game.hud.center("use"))
	_expect(
		(
			absf(fposmod(game.run.hours, 24) - 6.5) < .01
			and not game.walker.torch.visible
			and not game.run.sleep()
		),
		"Sleep to dawn and prevent daytime skipping"
	)
	await _visit(Vector3(78, -1.21, -36), Vector3(80, 1, -36))
	_expect(game.walker.wading and game.walker.is_on_floor(), "Pond is shallow and walkable")
	var deck := true
	for z in game.PassScene.Atlas.STREETS:
		var x: float = game.Relief.river_x(z)
		await _visit(Vector3(x, .01, z), Vector3(x + 1, 1.5, z))
		deck = deck and absf(game.walker.position.y) < .03 and game.walker.is_on_floor()
	_expect(deck, "All four crossings have solid decks")
	legacy.position = Vector3(2.2, 0, -61)
	file = FileAccess.open(game.Survivor.PATH, FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	game._command("continue")
	for i in 6:
		await physics_frame
	var displacement: float = legacy.position.distance_to(game.walker.position)
	_expect(
		displacement > 1.65 and displacement < 8 and game.walker.is_on_floor(),
		"A legacy position inside the new bus moves to safe ground nearby"
	)

	legacy.merge(
		{
			"hours": 20.0,
			"discoveries": {"Mill Pond": true},
			"stamina": 0.0,
			"flashlight": false,
			"crouched": false
		}
	)
	legacy.version = 2
	legacy.position = Vector3(300, 0, 300)
	legacy.opened = {"18,-52/Refrigerator": {"juice": 2}}
	file = FileAccess.open(game.Survivor.PATH, FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	game._command("continue")
	_expect(
		game.run.hours == 20 and game.run.opened == legacy.opened and game.run.bag == legacy.bag,
		"Version 0.2.1 keeps inventory and opened containers"
	)
	await _check_travel()


func _check_travel() -> void:
	var walker = game.walker
	walker.move_stick = Vector2.UP
	for frame in 1600:
		await physics_frame
	_expect(
		walker.running and walker.position.z < 139 and walker.velocity.length() > 6.0,
		"Sustained sprint past the old exhaustion point"
	)
	walker.jump_requested = true
	for frame in 4:
		await physics_frame
	_expect(walker.velocity.y > 0, "Jump immediately after sprinting")
	await _visit(Vector3(234, 0, -248), Vector3(223, 1, -248))
	var transition := false
	var swimming := false
	var wet_audio := false
	var above := true
	walker.move_stick = Vector2.UP
	for frame in 429:
		await physics_frame
		transition = transition or walker.wading
		swimming = swimming or walker.swimming
		above = above and walker.camera.global_position.y > game.Relief.WATER + .18
		wet_audio = wet_audio or game.sound._water.stream != null
	print("Lake test ", walker.position, " floating ", walker.swimming)
	_expect(
		transition and swimming and walker.swimming and above,
		"Enter Lake Gray, wade, float and keep the camera above water"
	)
	_expect(
		wet_audio and not game.Relief._rings.is_empty(),
		"Swimming produces sound and visible ripples"
	)
	walker.move_stick = Vector2.ZERO
	for frame in 124:
		await physics_frame
	_expect(game.Relief._rings.is_empty() and walker.swimming, "Wake fades at rest")
	walker.move_stick = Vector2.DOWN
	for frame in 540:
		await physics_frame
	_expect(
		(
			walker.position.x > 232
			and not walker.swimming
			and not walker.wading
			and walker.is_on_floor()
		),
		"Swim back to dry land without getting stuck"
	)
	walker.move_stick = Vector2.ZERO


func _check_infected() -> void:
	game._command("start")
	var group = game.infected
	var walker = game.walker
	var states = group.Roamer.State
	await _visit(walker.SPAWN, Vector3(0, 1.5, -20))
	_expect(group.active.is_empty(), "Mercy Pass starts outside the patrols")
	await _visit(Vector3(-2.6, .03, -45), Vector3(-2.6, 1.3, -57))
	walker.set_crouch(true)
	for frame in 25:
		await physics_frame
	if not group.active.has(0):
		_expect(false, "Convoy patrol loaded")
		return
	var actor = group.active[0]
	_expect(actor.state == states.PATROL, "Crouch out of sight at the edge of the convoy")
	game._footstep(walker.position)
	_expect(actor.state == states.PATROL, "Crouched footsteps stay quiet")
	walker.set_crouch(false)
	walker.running = true
	game._footstep(walker.position)
	_expect(actor.state == states.INVESTIGATE, "A sprint draws the infected to the sound")
	for frame in 24:
		await physics_frame
	_expect(actor.state == states.CHASE, "A visible player attracts a pursuing walker")
	actor.position = Vector3(2.4, .03, -66.3)
	walker.position = Vector3(2.4, .03, -56)
	walker.stop()
	_expect(not actor.exposed(walker), "The bus blocks the infected's view")
	for frame in 20:
		await physics_frame
	_expect(actor.state == states.INVESTIGATE, "Losing sight leaves a last known position")

	group.reset()
	await _visit(Vector3(-2.6, .03, -49), Vector3(-2.6, 1.35, -57))
	for frame in 340:
		await physics_frame
		if group.target and group.target.state == states.SWING:
			break
	if group.target == null:
		_expect(false, "Convoy walker reaches shove distance")
		return
	actor = group.target
	_expect(actor.state == states.SWING and game.run.vitals.x == 100, "Attack has a windup")
	game._command("pack")
	var pose: float = actor._animation.current_animation_position
	for frame in 60:
		await physics_frame
	_expect(
		game.run.vitals.x == 100 and pose == actor._animation.current_animation_position,
		"Backpack pauses the attack and its animation"
	)
	game._back()
	var before: Vector3 = actor.position
	_tap(game.hud.center("use"))
	_expect(actor.state == states.STAGGER and group.cooldown > 0, "Touch shove cancels the swing")
	for frame in 50:
		await physics_frame
	_expect(
		actor.position.distance_to(before) > .85 and game.run.vitals.x == 100,
		"Shove opens an escape route without taking damage"
	)
	for frame in 210:
		await physics_frame
		if actor.state == states.SWING:
			break
	_expect(actor.state == states.SWING, "Walker recovers and tries again")
	walker.move_stick = Vector2.DOWN
	for frame in 25:
		await physics_frame
	walker.move_stick = Vector2.ZERO
	for frame in 30:
		await physics_frame
	_expect(actor.state == states.RECOVER and game.run.vitals.x == 100, "Backing up dodges the hit")
	for frame in 340:
		await physics_frame
		if game.run.vitals.x < 100:
			break
	_expect(game.run.vitals.x == 88, "One landed swing costs twelve health")
	game._command("pause")
	game._command("title")
	_expect(group.active.is_empty(), "Returning to the title retires every patrol")
	game._command("continue")
	_expect(game.run.vitals.x == 88, "Damage survives Continue")
	for frame in 8:
		await physics_frame
	_expect(
		group.active.has(0) and group.active[0].position.distance_to(walker.position) > 3.0,
		"Continue leaves room to escape near a patrol"
	)
	await _visit(Vector3(-1, .03, -123), Vector3(-2, 1.25, -139))
	for frame in 30:
		await physics_frame
	_expect(
		group.active.has(4) and group.active[4]._animation.current_animation == "ZombieRun",
		"Fast infected run toward the player north of the market"
	)
	await _visit(Vector3(300, .03, -100), Vector3(300, 1.3, -80))
	for frame in 23:
		await physics_frame
	_expect(
		group.active.has(6) and not group.active.has(4) and group.get_child_count() <= group.LIMIT,
		"Changing towns recycles nearby bodies within the active limit"
	)
	group.reset()
	game.run.vitals.x = 10
	await _visit(Vector3(-2.6, .03, -49), Vector3(-2.6, 1.35, -57))
	for frame in 390:
		await physics_frame
		if game.run.vitals.x == 50:
			break
	_expect(
		(
			game.run.vitals.x == 50
			and walker.position.distance_to(walker.SPAWN) < .2
			and group.active.is_empty()
		),
		"Collapse returns the player to a safe Mercy Pass"
	)


func _run() -> void:
	game = MAIN.instantiate()
	root.add_child(game)
	await process_frame
	_expect(game.state == "title" and game.vista.current, "Main menu loads")
	_click("SETTINGS")
	await process_frame
	_expect(game.state == "settings", "Button navigation")
	_click("CREDITS")
	await process_frame
	_expect(game.state == "credits", "Engine and font notices")
	game._back()
	_check_rendering()
	game._change("sensitivity", 1.25)
	game._change("pitch_scale", .65)
	game._change("quality", "LOW")
	_expect(
		not game.district.sunlight.shadow_enabled and root.scaling_3d_scale < .7,
		"Low quality preset"
	)
	game._change("stats", true)
	_click("EDIT TOUCH LAYOUT")
	var pack_pos: Vector2 = game.hud.center("pack")
	game.prefs.layout["pause"] = pack_pos / game.hud.size
	_expect(
		game.hud.center("pack").distance_to(pack_pos) > 85, "Pack avoids a moved legacy control"
	)
	game.prefs.layout.erase("pause")
	var pause: Vector2 = game.hud.center("pause")
	var delta := Vector2(-20, 112)
	_touch(0, pause, true)
	_drag(0, pause + delta, delta)
	_touch(0, pause + delta, false)
	_expect(
		game.hud.center("pause").distance_to(pause + delta) < 1, "Pause can move out of toolbar"
	)
	var start: Vector2 = game.hud.center("jump")
	var shift := Vector2(-45, 15)
	_touch(0, start, true)
	_drag(0, start + shift, shift)
	_touch(0, start + shift, false)
	_expect(game.hud.center("jump").distance_to(start + shift) < 1, "Touch repositioning")
	_touch(1, Vector2(game.hud.size.x * .5 + 292, 58), true)
	_touch(1, Vector2(game.hud.size.x * .5 + 292, 58), false)
	_expect(game.state == "settings", "Layout done")
	_click("DONE")
	_click("START GAME")
	for i in 10:
		await physics_frame
	_expect(
		game.state == "play" and game.walker.camera.current and game.walker.is_on_floor(),
		"Spawn and ground collision"
	)
	_check_steps()
	game._command("use")
	_expect(game.hud.completed == 0, "Out of range interaction rejected")
	var spawn: Vector3 = game.walker.position
	var yaw: float = game.walker.rotation.y
	var stick: Vector2 = game.hud.center("move")
	_touch(1, stick, true)
	_drag(1, stick + Vector2.UP * 80, Vector2.UP * 80)
	_touch(2, Vector2(900, 310), true)
	_drag(2, Vector2(945, 330), Vector2(45, 20))
	var look: Vector3 = game.walker.camera.rotation
	_expect(
		(
			is_equal_approx(look.y, yaw - 45 * .0038 * 1.25)
			and is_equal_approx(look.x, -20 * .0038 * 1.25 * .65)
		),
		"Immediate touch look with independent vertical sensitivity"
	)
	for i in 15:
		await physics_frame
	_expect(
		game.walker.position.distance_to(spawn) > .5 and game.walker.rotation.y != yaw,
		"Simultaneous walk and look"
	)
	_touch(2, Vector2(945, 330), false)
	_expect(game.walker.move_stick.length() > .9, "Independent finger release")
	_touch(3, game.hud.center("jump"), true)
	_touch(3, game.hud.center("jump"), false)
	for i in 4:
		await physics_frame
	_expect(game.walker.position.y > .1, "Jump")
	_expect(game.walker.camera.rotation.is_equal_approx(look), "Camera stops turning at release")
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_expect(
		game.state == "pause" and game.walker.move_stick == Vector2.ZERO,
		"Suspend clears held movement"
	)
	var paused_position: Vector3 = game.walker.position
	for i in 3:
		await physics_frame
	_expect(game.walker.position == paused_position, "Physics paused")
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_click("RESUME")
	_expect(
		game.state == "play" and game.hud._frame_times.is_empty(), "Resume clears frame history"
	)
	var route := [
		[Vector2(4, 3.4)],
		[Vector2(10.7, -.6), Vector2(11.6, -9.6), Vector2(13.4, -10.05)],
		[Vector2(5.6, -9.6), Vector2(5.6, -22.3), Vector2(8.9, -23)]
	]
	for i in route.size():
		var reached := true
		for point in route[i]:
			if not await _walk_to(point):
				reached = false
				break
		_expect(reached, "Walk to panel %d" % (i + 1))
		for j in 3:
			await physics_frame
		_touch(2, game.hud.center("use"), true)
		_touch(2, game.hud.center("use"), false)
		_expect(game.hud.completed == i + 1, "Power panel %d" % (i + 1))
	await _check_district()
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_expect(game.state == "pause", "Android back opens pause")
	_click("MAIN MENU")
	_click("CONTINUE")
	_expect(game.hud.completed == 3 and game.state == "play", "Saved panels and continued run")
	game._back()
	_click("MAIN MENU")
	_click("NEW GAME")
	_click("REPLACE SAVE")
	_expect(
		game.hud.completed == 0 and game.walker.position == game.walker.SPAWN,
		"Restart resets the test route"
	)
	_expect(
		game.walker.camera.global_position.is_equal_approx(
			game.walker.global_position + game.walker.EYE
		),
		"Restart resets camera interpolation"
	)
	await _dispose_scene()
	game = MAIN.instantiate()
	root.add_child(game)
	_expect(
		(
			game.prefs.stats
			and game.walker.sensitivity == 1.25
			and game.walker.pitch_scale == .65
			and game.hud.center("jump").distance_to(start + shift) < 1
		),
		"Preferences survive reload"
	)
	await _check_valley()
	await _check_infected()
	await _dispose_scene()
	print("AfterFallZ checks complete: ", failures, " failed")
	quit(1 if failures else 0)
