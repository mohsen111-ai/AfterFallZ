extends SceneTree


# Matched camera positions to compare rendered geometry across preview builds.
func _initialize() -> void:
	call_deferred("_measure")


func _measure() -> void:
	Input.emulate_touch_from_mouse = true
	var game = preload("res://main.tscn").instantiate()
	root.add_child(game)
	game._change("quality", "HIGH")
	game.walker.reset()
	game._show("play")
	game.walker.set_physics_process(false)
	var cam: Camera3D = game.walker.camera
	game.walker.set_process(false)
	cam.top_level = true
	var samples := [
		Vector3(9, 1.63, -22.9),
		Vector3(11.9, 1.63, -4.9),
		Vector3(0, 1.63, 16.8),
		Vector3(0, 1.63, 14.5),
		Vector3(3.8, 1.63, 5.3),
		Vector3(10.7, 1.63, -.6),
		Vector3(12.2, 1.63, -9.3),
		Vector3(5.4, 1.63, -19.1),
		Vector3(-4.2, 1.63, 2.4)
	]
	var rotations := [0.0, 2.45, -3.11, -.31, -.79, -.18, 1.1, -.71, 1.98]
	var primitives := 0
	var draws := 0
	var shadow_primitives := 0
	for i in samples.size():
		cam.position = samples[i]
		cam.rotation = Vector3(-.064, rotations[i], 0)
		for frame in 5:
			await RenderingServer.frame_post_draw
		var count := root.get_render_info(
			Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME
		)
		var shadows := root.get_render_info(
			Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME
		)
		var calls := root.get_render_info(
			Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME
		)
		print(
			(
				"View %d: %d primitives, %d shadow primitives, %d visible calls"
				% [i, count, shadows, calls]
			)
		)
		primitives += count
		draws += calls
		shadow_primitives += shadows
		if OS.has_environment("AFZ_REPORT"):
			root.get_texture().get_image().save_png(
				OS.get_environment("AFZ_REPORT") + "/view%d.png" % i
			)
	var n := float(samples.size())
	print(
		(
			"Mean visible primitives %d, shadow primitives %d, draw calls %.1f"
			% [primitives / n, shadow_primitives / n, draws / n]
		)
	)
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	quit()
