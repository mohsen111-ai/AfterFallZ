## Visual regression views. Run with AFZ_REPORT set to an existing output folder
## and an isolated XDG_DATA_HOME, just as for render_probe.gd.
extends SceneTree

const MAIN = preload("res://main.tscn")
# X, Z, yaw, pitch, local hour
const VIEWS := {
	"highway": [1.85, 10.35, -1.05, -.12, 17],
	"pickup": [-.6, -10, .87, -.14, 17],
	"convoy": [2, -61.9, .74, -.17, 17],
	"van": [9, -97, -.81, -.14, 17],
	"slate": [-2, -68, 1.26, .035, 17],
	"workshop": [-3, 58, 1.34, .04, 17],
	"loft": [-49, -98, PI + .32, .058, 17],
	"bay": [3, -47, -1.25, .015, 17],
	"inside": [-13.2, -45, 1.2, -.17, 17],
	"night": [-13.2, -45, 1.2, -.17, 23],
	"lake": [230, -247, PI / 2, -.18, 17],
	"hill": [36, 12, 0, -.13, 18.25],
	"woods": [-51, -37, -1.26, -.20, 17],
	"bank": [57, -34, -1.45, -.15, 17],
}


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	var folder := OS.get_environment("AFZ_REPORT")
	if folder.is_empty() or not DirAccess.dir_exists_absolute(folder):
		quit(1)
		return
	var game = MAIN.instantiate()
	root.add_child(game)
	game._change("quality", "MEDIUM")
	game._command("start")
	var walker = game.walker
	walker.set_physics_process(false)
	walker.set_process(false)
	game.set_process(false)
	game.hud.hide()
	for key in VIEWS:
		var point: Array = VIEWS[key]
		var flat := Vector2(point[0], point[1])
		walker.position = Vector3(flat.x, maxf(-.03, game.Relief.height(flat)), flat.y)
		walker.stop()
		walker.camera.rotation = Vector3(point[3], point[2], 0)
		game.district.landscape.follow(walker.position, true)
		walker.torch.visible = key == "night"
		game.run.hours = point[4]
		game.district.weather.tick(
			1.0, point[4], walker.camera.global_position, key in ["night", "inside"], 1, false
		)
		for frame in 4:
			await RenderingServer.frame_post_draw
		var result := root.get_texture().get_image().save_webp(
			folder.path_join(key + ".webp"), true, .9
		)
		if result != OK:
			quit(1)
			return
		print("Captured ", key)
	game.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	quit()
