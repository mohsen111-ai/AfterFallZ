## Run with AFZ_REPORT and a disposable XDG_DATA_HOME. Stage the fleet on Highway 17.
extends SceneTree

const MAIN = preload("res://main.tscn")
var game
var folder := OS.get_environment("AFZ_REPORT")


func _initialize() -> void:
	call_deferred("_capture")


func _snap(key: String) -> void:
	game.service.queue_redraw()
	game.road.queue_redraw()
	for frame in 4:
		await RenderingServer.frame_post_draw
	var path := folder.path_join("v50-" + key + ".webp")
	if root.get_texture().get_image().save_webp(path, true, .94) != OK:
		quit(1)
	print(key, " ", game.state, " ", game.walker.position, " ", game.drive.warning)
	# Resume scene changes outside the render-server callback.
	await process_frame


func _capture() -> void:
	if not DirAccess.dir_exists_absolute(folder):
		quit(1)
		return
	game = MAIN.instantiate()
	root.add_child(game)
	Input.emulate_touch_from_mouse = true
	game._change("quality", "HIGH")
	game._change("stats", false)
	game._command("start")
	game._show("driving_layout")
	await _snap("layout")
	game._show("play")
	var run = game.run
	run.equipped.tools = 10
	run.bag = {"scrap": 12, "fuel": 1, "water": 2}
	run.opened[game.Garage.cargo_key(0)] = {"wood": 14, "scrap": 9, "fuel": 2, "beans": 5}
	var service = game.service
	game._show("service")
	service.open(run, 0)
	await _snap("service")
	service._tap(service.tab_rect(1).get_center())
	await _snap("parts")
	service._tap(service.tab_rect(2).get_center())
	for i in [0, 1, 2, 4]:
		service._tap(service.row_rect(i).get_center() + Vector2(205, 0))
	await _snap("upgrade")
	service._tap(service.CARGO.get_center())
	await _snap("cargo")
	game._back()
	for i in 4:
		var car: Dictionary = run.garage.cars[i]
		car.fuel = 14.8
		car.pos = Vector3(1.73, 0, -20)
		car.yaw = PI
		car.parts.fill(91.0)
		if i == 2:
			car.mods = 63
		run.hours = 20.6 if i == 3 else 17.4
		game.district.weather.refresh(run.hours, 1, true)
		var fleet = game.district.landscape.fleet
		fleet.reset(run.garage, car.pos)
		game._show("service")
		service.open(run, i)
		game._motoring("drive")
		game.drive.speed = 11.9
		if i == 3:
			game._motoring("lights")
		else:
			game.drive.look(Vector2([0, 355, -357][i], -55))
		await _snap(["drive", "doutrive", "bokaroo", "lights"][i])
		game.drive.speed = 0
		game._motoring("exit")
		car.pos = game.Garage.PARKED[i][1]
	game.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	print("Vehicle gallery complete")
	quit()
