## First playable frame after a new game settles. Run in a fresh profile.
extends SceneTree

const MAIN = preload("res://main.tscn")


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	Input.emulate_touch_from_mouse = true
	var game = MAIN.instantiate()
	root.add_child(game)
	game._command("start")
	for i in 12:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var name := OS.get_environment("AFZ_REPORT").path_join("start.webp")
	var ok: bool = (
		game.state == "play" and game.hud.visible and image.save_webp(name, true, .95) == OK
	)
	print(
		"Start view ",
		ProjectSettings.get_setting("application/config/version"),
		" ",
		game.prefs.quality,
		" ",
		image.get_size(),
		" saved ",
		ok
	)
	game.queue_free()
	await process_frame
	OS.delay_msec(160)
	await process_frame
	quit(0 if ok else 1)
