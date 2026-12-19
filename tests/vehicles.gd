## Real physics and touch input in the same isolated test profile as smoke.gd.
extends SceneTree

const MAIN = preload("res://main.tscn")
const Survivor = preload("res://player/survivor.gd")
const Garage = preload("res://motor/garage.gd")

var game
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if ok:
		print("PASS: ", message)
	else:
		failures += 1
		printerr("FAIL: ", message)


func _frames(count: int) -> void:
	for frame in count:
		await physics_frame


func _tap(at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 3
		event.position = at
		event.pressed = pressed
		root.push_input(event, true)


func _face(at: Vector3) -> void:
	game.walker.camera.look_at(at)
	game.walker.rotation.y = game.walker.camera.rotation.y


func _visit(p: Vector3, at: Vector3) -> void:
	game.district.landscape.follow(p, true)
	game.walker.position = p
	game.walker.stop()
	_face(at)
	await _frames(23)


func _pack_tap(rect: Rect2) -> void:
	_tap(game.pack._offset() + rect.get_center())


func _service(rect: Rect2) -> void:
	_tap(game.service._offset() + rect.get_center())


func _drive_button(key: String, pressed: bool, index := 1) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.pressed = pressed
	touch.position = game.road.center(key)
	root.push_input(touch, true)


func _mechanics() -> void:
	var run := Survivor.new()
	var fleet := run.garage
	var car: Dictionary = fleet.cars[0]
	_check(
		(
			fleet.cars.size() == 8
			and fleet.fault(0) == ""
			and fleet.fault(1) == "Battery broken"
			and fleet.fault(3) == "Empty tank"
		),
		"The eight vehicles have independent starting conditions"
	)
	run.receive("scrap", 3)
	fleet.repair(1, 1, run)
	_check(
		fleet.cars[1].parts[1] == 0 and run.bag.scrap == 3,
		"Repair requires a tool kit and preserves scrap on failure"
	)
	run.equipped.tools = 12
	fleet.repair(1, 1, run)
	_check(
		fleet.fault(1) == "" and run.equipped.tools == 11 and run.bag.scrap == 2,
		"Repair uses one scrap and one charge"
	)
	car.parts[1] = 90.0
	fleet.exchange(0, 1, run, false)
	_check(
		fleet.fault(0) == "Battery missing" and run.bag.get("battery") == 1,
		"A salvaged battery disables the donor vehicle"
	)
	fleet.exchange(1, 1, run, true)
	_check(
		fleet.cars[1].parts[1] == 75 and not run.bag.has("battery"),
		"Fit the salvaged part once in a second vehicle"
	)
	fleet.repair(0, 1, run)
	_check(car.parts[1] < 0 and run.bag.scrap == 2, "Missing parts require replacements")
	car.parts[1] = 90.0
	run.bag = {"water": 24}
	car.parts[0] = 90.0
	fleet.exchange(0, 0, run, false)
	_check(
		car.parts[0] == 90 and run.equipped.tools == 9,
		"Full bag blocks part removal without tool wear"
	)
	run.bag = {"fuel": 1}
	fleet.fill(3, run, false)
	_check(
		fleet.cars[3].fuel == 5 and run.bag.is_empty(),
		"Use one five-litre fuel can away from the pumps"
	)
	fleet.fill(0, run, false)
	_check(car.fuel == 6.0, "Unpowered pumps do not refill nearby cars")
	fleet.fill(0, run, true)
	_check(car.fuel == 20.0, "Restoring power enables the Mercy Pass pumps")
	fleet.fill(3, run, true)
	_check(fleet.cars[3].fuel == 5.0, "Pump range is limited to the forecourt")
	var speed := fleet.top_speed(0)
	run.bag = {"scrap": 3}
	var cargo := {"water": 95}
	fleet.modify(0, 0, run, cargo)
	_check(
		fleet.load_limit(0) == 68000 and fleet.top_speed(0) < speed and run.bag.is_empty(),
		"Roof rack trades speed for more cargo room"
	)
	fleet.modify(0, 0, run, cargo)
	_check(
		car.mods == Garage.RACK and run.equipped.tools == 8, "Cannot remove rack while overloaded"
	)
	cargo.clear()
	fleet.modify(0, 0, run, cargo)
	_check(
		car.mods == 0 and run.bag.scrap == 3 and fleet.load_limit(0) == 44000,
		"Removing an upgrade restores its scrap and original limits"
	)
	car.parts.fill(90.0)
	fleet.impact(0, 15)
	var normal: float = car.parts[6]
	car.mods = Garage.GUARD | Garage.ARMOR
	car.parts.fill(90.0)
	fleet.impact(0, 15)
	_check(
		car.parts[6] > normal and car.parts[6] < 90 and car.parts[4] < 90,
		"Armor and brush guard reduce impact wear"
	)
	car.mods = Garage.SPARE
	car.parts[2] = 1.0
	fleet.wear(0, .1, true)
	_check(car.parts[2] == 60 and car.mods == 0, "A flat consumes the mounted spare once")
	car.parts[2] = 1.0
	fleet.wear(0, .1, true)
	_check(fleet.fault(0) == "Wheels & tires broken", "Second flat stops the vehicle")
	car.parts[2] = 90.0
	car.fuel = 20.0
	fleet.wear(0, 1, true)
	var rough_fuel: float = car.fuel
	car.mods = Garage.TRAIL
	car.fuel = 20.0
	fleet.wear(0, 1, true)
	_check(car.fuel > rough_fuel, "Trail kit reduces off-road consumption")


func _forecourt() -> void:
	var run = game.run
	var s = game.service
	await _visit(Vector3(8.1, .05, -1), Vector3(8.1, 1, -3.3))
	_check(game._focused.begins_with("pump"), "Pump is reachable on foot")
	_tap(game.hud.center("use"))
	_tap(game.hud.center("use"))
	_check(run.bag.get("fuel") == 1, "Hand-pump supplies are limited per day")
	await _visit(Vector3(8, .03, 9.35), Vector3(8, .68, 6.7))
	_tap(game.hud.center("use"))
	_check(
		game.state == "service" and s.id == 0 and run.garage.cars[0].seen,
		"Touch the pickup to open its service screen and mark it on the map"
	)
	_service(s.REFUEL)
	_check(
		run.garage.cars[0].fuel == 11 and not run.bag.has("fuel"), "Refuel from the service panel"
	)
	_service(s.SALVAGE)
	run.equipped.tools = 12
	_service(s.tab_rect(2))
	_tap(s._offset() + s.row_rect(1).get_center() + Vector2(205, 0))
	_check(
		run.garage.cars[0].mods == Garage.GUARD and run.equipped.tools == 11,
		"Fitting a guard updates the physical pickup"
	)
	run.receive("water", 4)
	_service(s.CARGO)
	_pack_tap(game.pack._row_rect(0, false))
	var key := Garage.cargo_key(0)
	_check(
		run.opened.get(key) == {"water": 4} and run.bag.is_empty(),
		"Stow a stack in the trunk by touch"
	)
	_pack_tap(game.pack.CLOSE)
	await _frames(4)
	_tap(game.hud.center("use"))
	_service(s.DRIVE)
	_check(
		(
			run.garage.driver == 0
			and game.road.visible
			and not game.hud.visible
			and game.drive.camera.current
			and game.walker.collision_layer == 0
		),
		"Enter the pickup with the chase camera and driving controls"
	)
	_tap(game.road.center("lights"))
	await _frames(3)
	_check(
		game.drive.lamp.visible and game.drive.motor.playing,
		"Headlights and generated engine loop are active"
	)
	_drive_button("gas", true)
	_drive_button("left", true, 2)
	await _frames(45)
	var car: Dictionary = run.garage.cars[0]
	_check(
		(
			game.drive.speed > 3
			and car.pos.distance_to(Garage.PARKED[0][1]) > 1
			and car.yaw > -1.05
			and car.fuel < 11
			and game.drive.roll != 0
		),
		"Accelerate and steer together, rotate the wheels and burn fuel"
	)
	var fittings = game.drive._accessories
	_check(
		(
			fittings != null
			and not fittings.basis.is_equal_approx(Basis.IDENTITY)
			and fittings.basis.is_equal_approx(game.drive._wheels.get_shader_parameter("tilt"))
		),
		"Fitted accessories follow the body in a turn"
	)
	_tap(game.road.center("exit"))
	_check(run.garage.driver == 0, "Exit is blocked while moving")
	_tap(game.road.center("pause"))
	var stopped: Vector3 = car.pos
	var remaining: float = car.fuel
	await _frames(17)
	_check(
		(
			game.state == "pause"
			and car.pos == stopped
			and car.fuel == remaining
			and not game.drive.motor.playing
		),
		"Pause freezes the car and engine"
	)
	game._command("resume")
	_check(game.road.controls() == Vector2.ZERO, "Pause clears all held pedals")
	game._command("pause")
	game._command("title")
	game._command("continue")
	await _frames(4)
	run = game.run
	car = run.garage.cars[0]
	_check(
		(
			run.garage.driver == 0
			and car.pos.is_equal_approx(stopped)
			and is_equal_approx(car.fuel, remaining)
			and car.mods == Garage.GUARD
			and run.opened[key].water == 4
			and game.drive.speed == 0
			and game.drive.lamp.visible
		),
		"Continue restores seat, cargo, accessories, lights, fuel and position at rest"
	)
	_drive_button("reverse", true)
	await _frames(27)
	_check(game.drive.speed < -1 and game.drive.gear == 0, "Reverse gear is available")
	_drive_button("reverse", false)
	_drive_button("brake", true)
	await _frames(24)
	_drive_button("brake", false)
	_check(game.drive.speed == 0, "The brake holds zero speed")
	_tap(game.road.center("exit"))
	await _frames(4)
	_check(
		(
			run.garage.driver < 0
			and game.walker.collision_layer == 1
			and game.walker.camera.current
			and game.walker.position.distance_to(car.pos) > 1.5
		),
		"Leave the vehicle with a clear standing position and walking controls"
	)
	var fleet = game.district.landscape.fleet
	fleet.sync(Vector2i(-5, -5))
	_check(not fleet.active.has(0), "Distant vehicle bodies unload")
	fleet.sync(Vector2i(0, 0))
	_check(
		fleet.active[0].position.is_equal_approx(car.pos),
		"The parked pickup streams back at its saved position"
	)


func _stage(point: Vector3, yaw: float) -> void:
	game._command("start")
	var car: Dictionary = game.run.garage.cars[0]
	car.pos = point
	car.yaw = yaw
	game.district.landscape.follow(point, true)
	game.district.landscape.fleet.reset(game.run.garage, point)
	game._show("service")
	game.service.open(game.run, 0)
	_service(game.service.DRIVE)
	await _frames(4)


func _contacts() -> void:
	await _stage(Vector3(-2.6, 0, -32), PI)
	var actor = game.infected.active[0]
	var anchor: Vector3 = actor.anchor
	var car: Dictionary = game.run.garage.cars[0]
	var gloves: int = game.run.gloves
	_drive_button("gas", true)
	await _frames(178)
	_drive_button("gas", false)
	_check(
		(
			game.run.wounds.get(anchor, 0) == Survivor.RESILIENCE
			and actor.collision_layer == 0
			and game.run.gloves == gloves
		),
		"A road collision downs the patrol without consuming equipment"
	)
	_check(
		car.pos.z < -54 and game.drive.speed > 12 and game.drive.warning == "",
		"An infected contact does not stop the pickup or produce a road warning"
	)
	_check(
		(
			game.drive.camera.fov > 62
			and game.drive.motor._asphalt.playing
			and not game.drive.motor._gravel.playing
		),
		"The camera opens up and road noise follows speed"
	)
	game._command("pause")
	_check(not game.drive.motor._asphalt.playing, "Pause silences the tire layer")
	game._command("title")
	game._command("continue")
	await _frames(8)
	_check(
		game.run.wounds.get(anchor, 0) == Survivor.RESILIENCE and not game.infected.active.has(0),
		"Continue remembers the road encounter"
	)
	await _stage(Vector3(-2.6, 0, -43), PI)
	actor = game.infected.active[0]
	actor.position = Vector3(-2.6, .03, -46.1)
	_drive_button("gas", true)
	await _frames(26)
	_drive_button("gas", false)
	_check(
		(
			actor.state == actor.State.STAGGER
			and not game.run.wounds.has(actor.anchor)
			and game.drive.speed > 1
		),
		"A parking-speed nudge pushes the patrol aside"
	)
	await _stage(Vector3(-2.6, 0, -39), 0)
	actor = game.infected.active[0]
	actor.position = Vector3(-2.6, .03, -44.5)
	_drive_button("reverse", true)
	await _frames(80)
	_drive_button("reverse", false)
	_check(
		game.run.wounds.get(actor.anchor, 0) == 3 and game.drive.speed < -4,
		"One reversing contact counts once while the bumper overlaps a patrol"
	)
	await _stage(Vector3(24, 0, 3), PI / 2)
	_drive_button("gas", true)
	await _frames(90)
	_drive_button("gas", false)
	var stop: Vector3 = game.run.garage.cars[0].pos
	_check(game.drive.speed == 0 and stop.x < 28, "The terrain exception preserves solid trees")
	_drive_button("reverse", true)
	await _frames(66)
	_drive_button("reverse", false)
	_check(game.run.garage.cars[0].pos.x < stop.x - 2, "Reverse away from a tree off road")
	await _stage(Vector3(24, 0, 0), PI / 2)
	car = game.run.garage.cars[0]
	_drive_button("gas", true)
	await _frames(145)
	_drive_button("gas", false)
	_check(
		(
			car.pos.x > 36
			and car.pos.y > 1
			and game.drive.rough
			and game.drive.motor._gravel.playing
			and game.drive.motor._asphalt.playing
			and game.drive.motor._gravel.volume_db < game.drive.motor._asphalt.volume_db - 6
		),
		"Climb the hillside east of the pumps with suspension and loose-surface audio"
	)


func _route() -> void:
	# Start on the forecourt and cross the apron into the open hillside.
	await _stage(Vector3(20, 0, 0), PI / 2)
	var highway: float = game.run.garage.top_speed(0)
	game.drive.speed = highway
	_drive_button("gas", true)
	await _frames(15)
	_check(
		game.drive.rough and game.drive._loose > 0 and game.drive._loose < .35
		and game.drive.speed > highway - .3,
		"Leaving pavement blends tire contact without a speed step"
	)
	await _frames(47)
	_drive_button("gas", false)
	_check(
		is_equal_approx(game.drive._loose, 1.) and game.drive.gear == 3
		and game.drive.speed >= highway * .90 and game.drive.speed < highway,
		"Full throttle on grass keeps third gear and at least 90% of road speed"
	)
	await _stage(Vector3(-222, 0, 175), PI / 2.0)
	var car: Dictionary = game.run.garage.cars[0]
	_drive_button("gas", true)
	await _frames(565)
	_drive_button("gas", false)
	_check(
		(
			car.pos.x > -100
			and absf(car.pos.y) < .05
			and game.drive.speed > 17
			and game.drive.gear == 3
		),
		"Drive across the bridge at speed and stream two cell boundaries"
	)
	_check(
		car.km > .12 and car.fuel < 5.62 and game.district.landscape.fleet.active.has(0),
		"Mileage, fuel and the active vehicle follow the crossing"
	)
	car.fuel = .00001
	await _frames(120)
	_check(
		car.fuel == 0 and game.drive.speed == 0 and not game.drive.motor.playing,
		"Fuel starvation stops the car and sound"
	)
	await _stage(Vector3(14, 0, 6), PI)
	car = game.run.garage.cars[0]
	var old: float = car.parts[6]
	_drive_button("gas", true)
	await _frames(192)
	_check(
		car.pos.z > -10 and car.parts[6] < old and game.drive.speed == 0,
		"Service shop collision stops travel and damages bodywork"
	)
	_drive_button("gas", false)
	_check(game.drive.warning.is_empty(), "A solid impact does not flash a blocked banner")
	var stopped: Vector3 = car.pos
	_drive_button("reverse", true)
	await _frames(70)
	_drive_button("reverse", false)
	_check(car.pos.z > stopped.z + 2, "The pickup can back away from a solid impact")
	await _stage(Vector3(236, 0, -248), -PI / 2)
	_drive_button("gas", true)
	await _frames(144)
	_check(
		game.run.garage.cars[0].pos.x > 229 and game.drive.speed == 0,
		"Deep lake water stops entry at the shore"
	)
	_drive_button("gas", false)
	stopped = game.run.garage.cars[0].pos
	_drive_button("reverse", true)
	await _frames(70)
	_drive_button("reverse", false)
	_check(game.run.garage.cars[0].pos.x > stopped.x + 2, "Reverse uphill from a lakeshore stop")
	await _stage(Vector3(0, 0, 489), 0)
	_drive_button("gas", true)
	await _frames(180)
	_check(
		game.run.garage.cars[0].pos.z < 497 and game.drive.speed == 0,
		"A vehicle cannot cross the district boundary"
	)
	_drive_button("gas", false)


func _controls() -> void:
	game._command("pause")
	game._command("settings")
	game._command("driving_layout")
	var hud = game.road
	var previous: Dictionary = game.prefs.layout.duplicate()
	var start: Vector2 = hud.center("gas")
	var target := start + Vector2(-115, -84)
	_drive_button("gas", true)
	var drag := InputEventScreenDrag.new()
	drag.position = target
	drag.relative = target - start
	drag.index = 1
	root.push_input(drag, true)
	_drive_button("gas", false)
	_check(
		hud.center("gas").distance_to(target) < 1 and game.prefs.layout == previous,
		"Move a pedal without changing the walking layout"
	)
	_tap(Vector2(653, 42))
	game.prefs.driving_layout.clear()
	game._load_settings()
	_check(
		game.state == "settings" and hud.center("gas").distance_to(target) < 1,
		"Driving layout is persisted"
	)
	game._command("driving_layout")
	_tap(Vector2(113, 42))
	_check(hud.center("gas") == start, "Reset the driving controls separately")
	_tap(Vector2(653, 42))
	game._back()
	game._command("resume")


func _fleet() -> void:
	for id in 4:
		game._command("start")
		var fleet = game.district.landscape.fleet
		var car: Dictionary = game.run.garage.cars[id]
		car.pos = Vector3(1.8, 0, -20)
		car.yaw = PI
		await _visit(car.pos + Vector3(2.6, .05, 0), car.pos + Vector3.UP * .92)
		fleet.reset(game.run.garage, car.pos)
		await _frames(5)
		_tap(game.hud.center("use"))
		var service = game.service
		_check(game.state == "service" and service.id == id, "Inspect " + Garage.name_of(id))
		if id > 0:
			_service(service.DRIVE)
			_check(
				game.state == "service" and game.run.garage.driver == -1,
				"A damaged or empty " + Garage.name_of(id) + " cannot depart"
			)
			game.run.equipped.tools = 2
			game.run.bag = {"scrap": 1, "fuel": 1}
			if id == 3:
				_service(service.REFUEL)
			else:
				_tap(service._offset() + service.row_rect(id).get_center() + Vector2(209, 0))
		_service(service.DRIVE)
		if not game.road.visible:
			_check(false, "Drive " + Garage.name_of(id))
			continue
		var model = fleet.active[id].get_node("Vehicle")
		var mesh: Mesh = model.find_children("*", "MeshInstance3D", true, false)[0].mesh
		var data: Array = mesh.surface_get_arrays(0)
		var mask: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var valid := mask.size() > 100 and indices.size() > 300
		var moving := 0
		if valid:
			for i in range(0, indices.size(), 3):
				var rotates := mask[indices[i]].x > .5
				if rotates:
					moving += 1
				if (
					(mask[indices[i + 1]].x > .5) != rotates
					or (mask[indices[i + 2]].x > .5) != rotates
				):
					valid = false
					break
		_check(
			valid and moving > 200 and moving < indices.size() / 4,
			"Complete wheel triangles on " + Garage.name_of(id)
		)
		_drive_button("gas", true)
		await _frames(70)
		_drive_button("gas", false)
		_check(
			game.drive.speed > 4 and car.pos.z < -22 and car.km > 0,
			"Road test " + Garage.name_of(id)
		)
		_drive_button("brake", true)
		await _frames(40)
		_drive_button("brake", false)
		_tap(game.road.center("exit"))
		_check(game.run.garage.driver < 0, "Leave " + Garage.name_of(id))


func _saves() -> void:
	var data := Survivor._read(Survivor.PATH)
	data.version = 5
	data.erase("cars")
	data.erase("driver")
	data.erase("headlights")
	data.bag = {"wood": 5, "scrap": 4}
	var file := FileAccess.open(Survivor.PATH, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	var loaded := Survivor.new()
	_check(
		(
			loaded.restore()
			and loaded.garage.driver == -1
			and loaded.garage.cars.size() == 8
			and loaded.bag == data.bag
		),
		"Version 0.4 saves migrate without losing inventory"
	)
	loaded.save()
	loaded.save()
	data = Survivor._read(Survivor.PATH)
	data.cars[0].fuel = -1.0
	file = FileAccess.open(Survivor.PATH, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	_check(
		(
			Survivor._read(Survivor.PATH).is_empty()
			and loaded.restore()
			and loaded.garage.cars[0].fuel == 6
		),
		"Corrupt vehicle state recovers from the backup"
	)


func _run() -> void:
	_mechanics()
	game = MAIN.instantiate()
	root.add_child(game)
	game._command("start")
	_controls()
	await _forecourt()
	await _fleet()
	await _contacts()
	await _route()
	_saves()
	game.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	print("Vehicle checks complete: ", failures, " failed")
	quit(1 if failures else 0)
