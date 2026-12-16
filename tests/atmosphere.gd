## Fixed-location visual checks for the same route under several skies.
extends SceneTree
const MAIN = preload("res://main.tscn")
const VIEWS := [
	["pass", Vector3(.25, 1.64, 13.1), Vector3(7.3, 2.03, -4), 17.55],
	["forecourt", Vector3(10.85, 1.58, 1.3), Vector3(9.7, 1.53, -6), 18.3],
	["lane", Vector3(-1.1, 1.63, -31), Vector3(-2.2, 1.75, -49), 17.6],
	["inside", Vector3(-13.1, 1.62, -45.16), Vector3(-17.25, 1.37, -44.55), 17.6],
	["evac", Vector3(-1.1, 1.57, -49), Vector3(1, 1.51, -58), 18.75],
	["house", Vector3(-6.3, 1.7, -42.8), Vector3(-14, 1.82, -45), 17.7],
	["junction", Vector3(-3.6, 1.63, -92), Vector3(-12, 1.6, -107), 18.5],
	["grove", Vector3(36, 0, 12), Vector3(51, 0, 28), 17.1],
	["truck", Vector3(5.4, 1.4, 10.3), Vector3(8, .88, 6.7), 17.75],
	["rain", Vector3(1.8, 1.61, 11.4), Vector3(7.8, 1.92, -4), 22.2],
	["highway", Vector3(-1.3, 1.6, -70), Vector3(-1, 2, -102), 19.3],
	["storm", Vector3(-8, 1.58, -40.75), Vector3(-14, 1.46, -45), 21.6]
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
		game.district.weather.tick(1, game.run.hours, eye, view[0] == "inside", 1, view[3] > 20)
		await physics_frame
		game._physics_process(.016)
		await _capture(view[0])
	game.queue_free()
	await process_frame
	OS.delay_msec(160)
	await process_frame
	quit()
