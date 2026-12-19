## Ten fixed, cloudy views for measuring district geometry on the Mobile renderer.
extends SceneTree

const MAIN = preload("res://main.tscn")
const PINE := Vector3(47.39399, 6.192173, 34.02792)
const VIEWS := [
	["wall", Vector3(-3, 1.63, -73), Vector3(-18, 1.52, -73)],
	["side", Vector3(-16, 1.63, -60.6), Vector3(-17, 1.47, -73)],
	["inside", Vector3(-18, 1.63, -74), Vector3(-16.45, 1.4, -68)],
	["pine", PINE + Vector3(0, 1.74, 6), PINE + Vector3(0, 3.4, 0)],
	["under", PINE + Vector3(.62, 1.68, .75), PINE + Vector3(0, 3, 0)],
	["hills", Vector3(36, 0, 12), Vector3(-2, 0, 9)],
	["valley", Vector3(-65, 0, -54), Vector3(-33, 0, -65)],
	["town", Vector3(2, 1.63, -95), Vector3(31, 1.25, -90)],
	["north", Vector3(-1, 1.63, -84), Vector3(0, 1.25, -110)],
	["highway", Vector3(-2, 1.63, 14), Vector3(4, 1.55, -31)]
]


func _initialize() -> void:
	call_deferred("_measure")


func _measure() -> void:
	var quality := OS.get_environment("AFZ_QUALITY").to_upper()
	if quality.is_empty():
		quality = "HIGH"
	if quality not in ["MEDIUM", "HIGH"]:
		push_error("Use MEDIUM or HIGH for AFZ_QUALITY")
		quit(1)
		return
	var game = MAIN.instantiate()
	root.add_child(game)
	game._change("quality", quality)
	game._command("start")
	game.set_process(false)
	game.set_physics_process(false)
	var walker = game.walker
	walker.set_process(false)
	walker.set_physics_process(false)
	game.hud.hide()
	var totals := Vector3.ZERO
	var samples := clampi(OS.get_environment("AFZ_SAMPLE_FRAMES").to_int(), 0, 600)
	var medians := PackedFloat64Array()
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
		game.run.hours = 19.47
		game.district.weather.tick(1, game.run.hours, eye, view[0] == "inside", 1, true)
		await physics_frame
		game._physics_process(.016)
		for frame in 3:
			await RenderingServer.frame_post_draw
		var cost := _counts()
		totals += cost
		print(view[0], " ", cost)
		if samples > 0:
			# Measure presented work separately from loading and saving images.
			# This includes engine and driver time on this host, not GPU timings.
			for i in 6:
				await RenderingServer.frame_post_draw
			var frames := PackedFloat64Array()
			for i in samples:
				var now := Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				frames.append((Time.get_ticks_usec() - now) * .001)
			frames.sort()
			var mid := (frames[(samples - 1) >> 1] + frames[samples >> 1]) * .5
			medians.append(mid)
			print(view[0], " median ms ", mid)
		if OS.has_environment("AFZ_REPORT"):
			var path := OS.get_environment("AFZ_REPORT").path_join(view[0] + ".webp")
			var error := root.get_texture().get_image().save_webp(path, true, .94)
			if error != OK:
				push_error("Failed to save " + path)
				quit(1)
				return
	print(
		quality,
		" mean (visible primitives, shadow primitives, visible calls) ",
		totals / VIEWS.size()
	)
	if samples > 0:
		var sum := 0.
		for value in medians:
			sum += value
		print("Mean of ten view medians (ms) ", sum / medians.size())
	game.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	quit()


func _counts() -> Vector3:
	return Vector3(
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
