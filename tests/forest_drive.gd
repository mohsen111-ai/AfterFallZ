## Real full-throttle drive between tree trunks. Requires a fresh save profile,
## --fixed-fps 60 and a graphical display for frame timings.
extends "vehicles.gd"

const STEPS := 192


func _run() -> void:
	Input.emulate_touch_from_mouse = true
	game = MAIN.instantiate()
	root.add_child(game)
	game._change("quality", "HIGH")
	game._change("fps", 60)
	if OS.get_environment("AFZ_DRIVE") == "balanced":
		game._command("graphics")
		game._command("balanced_60")
	game._change("stats", OS.get_environment("AFZ_CAPTURE").is_empty())
	game._change("adaptive", false)
	# Freeze the scale at the 0.6.4 player's measured floor to compare
	# renderer changes separately from the adaptive controller.
	if OS.get_environment("AFZ_DRIVE") == "custom":
		game._change("resolution", "NATIVE")
		game._change("aa", "MSAA 4X")
		root.scaling_3d_scale = .76
	await _stage(Vector3(80, 0, 32), PI / 2 - .19)
	await _frames(10)
	game.drive.speed = game.run.garage.top_speed(0) * .91
	_drive_button("gas", true)
	var samples := PackedFloat64Array()
	var terrain = game.district.landscape
	var start_cell: Vector2i = terrain._last
	var primitives := 0
	var shadows := 0
	var draws := 0
	var slowest := 0
	var stream_jobs := 0
	var worst := 0.
	var frames := OS.get_environment("AFZ_CAPTURE").split(",", false)
	var report := OS.get_environment("AFZ_REPORT")
	var headless := DisplayServer.get_name() == "headless"
	var info := Viewport.RENDER_INFO_TYPE_VISIBLE
	var triangles := Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME
	print("Scale ", root.scaling_3d_scale, " MSAA ", root.msaa_3d)
	for i in STEPS:
		var tick := Time.get_ticks_usec()
		if headless:
			await physics_frame
		else:
			await RenderingServer.frame_post_draw
		var elapsed := (Time.get_ticks_usec() - tick) * .001
		if elapsed > worst:
			worst = elapsed
			slowest = i
		samples.append(elapsed)
		if not terrain._details.is_empty() or not terrain._queue.is_empty():
			stream_jobs += 1
		primitives += root.get_render_info(info, triangles)
		shadows += root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, triangles)
		draws += root.get_render_info(info, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		if i % 12 == 0:
			print("sample ", i, " ms ", elapsed, " pos ", game.walker.position, " speed ", game.drive.speed)
		if str(i) in frames and not headless:
			var path := report.path_join("drive-%d.webp" % i)
			_check(root.get_texture().get_image().save_webp(path, true, .95) == OK, path)
	_drive_button("gas", false)
	if not headless and frames.is_empty():
		samples.sort()
		print(
			"median, p95, p99, peak ms ", samples[STEPS / 2], " ",
			samples[ceili(.95 * STEPS) - 1], " ", samples[ceili(.99 * STEPS) - 1],
			" ", worst, " peak frame ", slowest
		)
		print("Mean visible, shadow, draws ", Vector3(primitives, shadows, draws) / STEPS)
	print("Stream frames ", stream_jobs, " final ", game.walker.position)
	_check(terrain._last != start_cell and stream_jobs > 0, "Cross a cell at speed")
	_check(
		game.drive.gear == 3 and game.drive.rough and game.walker.position.x > 131.,
		"Keep third gear on the forest trail"
	)
	game.queue_free()
	await process_frame
	OS.delay_msec(160)
	await process_frame
	quit(0 if failures == 0 else 1)
