## Fixed-location visual checks for the same route under several skies.
extends SceneTree
const MAIN = preload("res://main.tscn")
const VIEWS := [
	["route", Vector3(.25, 1.64, 13.1), Vector3(7.3, 2.03, -4), 17.55],
	["houses", Vector3(-.26, 1.59, -36), Vector3(-16, 2.02, -46), 18.1],
	["orchard", Vector3(-6.3, 1.7, -42.8), Vector3(-14, 1.82, -45), 17.7],
	["kitchen", Vector3(-13.1, 1.62, -45.16), Vector3(-17.25, 1.37, -44.55), 17.6],
	["town", Vector3(-1.45, 1.68, -91), Vector3(-1, 2.81, -117), 17.78],
	["market", Vector3(-13.62, 1.63, -106), Vector3(-18, 2.71, -118), 18.35],
	["counter", Vector3(-18.28, 1.61, -114.45), Vector3(-17.7, 1.52, -121), 18.35],
	["post", Vector3(13.12, 1.7, -104.64), Vector3(18, 3, -117), 18.23],
	["clinic", Vector3(2.66, 1.65, -72), Vector3(17, 2.27, -77), 19.55],
	["woods", Vector3(36, 0, 12), Vector3(51, 0, 28), 17.1],
	["canopy", Vector3(47.39, 7.94, 40), Vector3(47.4, 9.69, 34), 17.2],
	["road", Vector3(-1.1, 1.63, -31), Vector3(-2.2, 1.75, -49), 17.6],
	["late", Vector3(1.8, 1.61, 11.4), Vector3(7.8, 1.92, -4), 22.2],
	["dusk", Vector3(-2.81, 1.64, -91.1), Vector3(-19, 2.25, -105), 18.4],
	["crossing", Vector3(-.2, 1.61, -84.4), Vector3(-2.84, 3.33, -110), 18.49],
	["walker", Vector3(-2.24, 1.54, -55.38), Vector3(-2.58, 1.41, -56.8), 17.7],
	["eyes", Vector3(-2.67, 1.51, -56.26), Vector3(-2.61, 1.46, -56.94), 17.65],
	["runner", Vector3(-2.44, 1.68, -55.01), Vector3(-2.58, 1.22, -56.8), 17.9],
	["search", Vector3(-2.83, 1.5, -55.98), Vector3(-2.61, 1.34, -56.94), 17.65]
]
var game
var folder := OS.get_environment("AFZ_REPORT")


func _initialize() -> void:
	call_deferred("_route")


func _capture(label: String) -> void:
	for frame in 4:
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
			1, game.run.hours, eye, view[0] in ["kitchen", "counter"], 1, view[3] > 20
		)
		await physics_frame
		game._physics_process(.016)
		if view[0] in ["walker", "eyes", "runner", "search"]:
			var actor = game.infected.active[0]
			var index := 4 if view[0] == "runner" else (2 if view[0] == "search" else 0)
			actor.activate(
				index, Vector3(-2.6, -.04, -57), Vector3(-2.6, 0, -52), view[0] == "runner"
			)
			actor._animation.seek(.76, true)
			if view[0] == "search":
				actor.state = actor.State.INVESTIGATE
				for i in 8:
					actor._animate(.133, 0)
					await _capture("scan%d" % i)
			else:
				actor._animate(.016, 0)
		await _capture(view[0])
	game.queue_free()
	await process_frame
	OS.delay_msec(160)
	await process_frame
	quit()
