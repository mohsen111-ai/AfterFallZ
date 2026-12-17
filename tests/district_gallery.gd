## Fixed-location visual checks for the same route under several skies.
extends SceneTree
const MAIN = preload("res://main.tscn")
const VIEWS := [
	["flats", Vector3(-2, 1.68, -65.7), Vector3(-17.2, 4.24, -74.5), 17.65],
	["manor", Vector3(-36.5, 1.72, -99.41), Vector3(-44, 3.2, -84), 17.8],
	["landing", Vector3(-21.6, 4.83, -74.8), Vector3(-16., 4.61, -72.5), 17.26],
	["flatroom", Vector3(-18, 1.63, -74), Vector3(-16.45, 1.37, -68), 17.18],
	["flight", Vector3(-14., 1.67, -76.28), Vector3(-19.14, 2.63, -76.68), 17.63],
	["attic", Vector3(46.22, 4.8, -115.07), Vector3(43., 5.05, -122.08), 16.76],
	["radio", Vector3(-21.47, 4.78, -74.52), Vector3(-22.35, 4.43, -72.18), 16.97],
	["balcony", Vector3(-12.6, 4.83, -70.1), Vector3(-1.9, 4.09, -87.2), 17.81],
	["freight", Vector3(39.2, 1.73, -99.22), Vector3(43.8, 3.11, -85.), 17.45],
	["loft", Vector3(48.6, 1.73, -104.7), Vector3(46., 3.04, -119), 17.51],
	["studio", Vector3(-40.2, 1.69, -104), Vector3(-46.2, 2.69, -119), 17.26],
	["table", Vector3(-44.17, 1.62, -87.82), Vector3(-41.3, 1.24, -84.27), 17.51],
	["cellar", Vector3(15.66, -1.04, -52.49), Vector3(19.82, -1.42, -51.13), 22.1],
	["woods", Vector3(36, 0, 12), Vector3(51, 0, 28), 17.1],
	["canopy", Vector3(47.39, 0, 40), Vector3(47.4, 0, 34), 17.25],
	["pine", Vector3(47.39, 0, 40), Vector3(47.41, 10.68, 34.), 17.42],
	["timber", Vector3(61., 0, 31.), Vector3(38., 0, 24.), 16.86],
	["ridge", Vector3(63, 0, 44), Vector3(12, 0, -14), 17.63],
	["trail", Vector3(-57, 0, -39), Vector3(-98, 0, -56), 17.51],
	["dawn", Vector3(-.2, 1.61, -84.4), Vector3(-16.84, 3.33, -110), 27.98],
	["rain", Vector3(-1.6, 1.6, 12.45), Vector3(8.2, 1.89, -4.), 37.67],
	["night", Vector3(-1.6, 1.6, 12.45), Vector3(8.2, 1.89, -4.), 22.2],
	["road", Vector3(1.2, 1.62, -37.82), Vector3(-7, 2.28, -72), 17.85],
	["hill", Vector3(-65, 0, -54), Vector3(-33, 0, -65), 17.5],
	["pond", Vector3(65, 0, -21), Vector3(82, 0, -37), 17.13],
	["route", Vector3(.25, 1.64, 13.1), Vector3(7.3, 2.03, -4), 17.55]
]
var game
var folder := OS.get_environment("AFZ_REPORT")


func _initialize() -> void:
	call_deferred("_route")


func _capture(label: String) -> void:
	for frame in 3:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var counts := Vector3(
		root.get_render_info(
			Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME
		),
		root.get_render_info(
			Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME
		),
		root.get_render_info(
			Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME
		)
	)
	print(label, " ", counts)
	if image.save_webp(folder.path_join(label + ".webp"), true, .95) != OK:
		quit(1)
	await process_frame


func _route() -> void:
	if not DirAccess.dir_exists_absolute(folder):
		quit(1)
		return
	game = MAIN.instantiate()
	root.add_child(game)
	game._change(
		"quality",
		OS.get_environment("AFZ_QUALITY") if OS.has_environment("AFZ_QUALITY") else "HIGH"
	)
	game._command("start")
	game.set_process(false)
	game.set_physics_process(false)
	var walker = game.walker
	walker.set_process(false)
	walker.set_physics_process(false)
	game.hud.hide()
	for view in VIEWS:
		if (
			OS.has_environment("AFZ_ONLY")
			and not view[0] in OS.get_environment("AFZ_ONLY").split(",")
		):
			continue
		walker.torch.visible = view[0] == "cellar"
		var eye: Vector3 = view[1]
		var target: Vector3 = view[2]
		if eye.y == 0:
			eye.y = game.Relief.height(Vector2(eye.x, eye.z)) + 1.63
			target.y = eye.y
		walker.position = eye - Vector3.UP * 1.63
		walker.stop()
		walker.camera.look_at(target)
		game.infected.reset()
		game.district.landscape.follow(walker.position, true)
		game.run.hours = view[3]
		game.district.update_lights(3 if view[3] > 20 else 0)
		game.district.weather.tick(
			1, game.run.hours, eye, game.PassScene.Atlas.sheltered(walker.position), 1, view[3] > 20
		)
		# Let the physics and animation pools settle after teleportation.
		for frame in 19 if view[0] == "table" else 3:
			await physics_frame
			game._physics_process(.016)
		await _capture(view[0])
	game._show("graphics")
	await _capture("graphics")
	game.queue_free()
	await process_frame
	OS.delay_msec(160)
	await process_frame
	quit()
