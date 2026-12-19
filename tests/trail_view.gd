## Reproduce the verge test from vehicles.gd with a rendered chase camera.
## Use a fresh XDG_DATA_HOME and a fixed 60 Hz tick in a graphical session.
extends "vehicles.gd"


func _run() -> void:
	Input.emulate_touch_from_mouse = true
	game = MAIN.instantiate()
	root.add_child(game)
	game._change("quality", "HIGH")
	await _stage(Vector3(20, 0, 0), PI / 2)
	game.drive.speed = game.run.garage.top_speed(0)
	_drive_button("gas", true)
	await _frames(52)
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("AFZ_REPORT").path_join("verge.webp")
	var saved := root.get_texture().get_image().save_webp(path, true, .95) == OK
	_drive_button("gas", false)
	var passed: bool = saved and game.drive.rough and game.drive.gear == 3 and game.road.visible
	print("Verge view ", game.drive.speed, " m/s, gear ", game.drive.gear, " check ", passed)
	game.queue_free()
	await process_frame
	OS.delay_msec(160)
	await process_frame
	quit(0 if passed else 1)
