## Capture the crafting screens with a staged inventory and a lakeside camp.
## Use a disposable XDG_DATA_HOME, since starting the scene replaces its save.
extends SceneTree
const MAIN = preload("res://main.tscn")
var game
var folder := OS.get_environment("AFZ_REPORT")


func _initialize() -> void:
	call_deferred("capture")


func snap(key: String) -> void:
	game.hud.queue_redraw()
	game.pack.queue_redraw()
	for i in 2:
		await RenderingServer.frame_post_draw
	if (
		root.get_texture().get_image().save_webp(
			folder.path_join("v40-" + key + ".webp"), true, .94
		)
		!= OK
	):
		quit(1)
		return
	print(key, " ", game._focused, " ", game.camp.reason)


func visit(p: Vector3, at: Vector3) -> void:
	game.walker.position = p
	game.walker.stop()
	game.walker.camera.look_at(at)
	game.walker.rotation.y = game.walker.camera.rotation.y
	game.district.landscape.follow(p, true)
	for i in 5:
		await physics_frame


func capture() -> void:
	if folder.is_empty() or not DirAccess.dir_exists_absolute(folder):
		quit(1)
		return
	game = MAIN.instantiate()
	root.add_child(game)
	Input.emulate_touch_from_mouse = true
	game._change("quality", "HIGH")
	game._change("stats", false)
	game._command("start")
	game.hud.completed = 3
	game.run.scavenged = true
	game.run.arrived = true
	game.run.hours = 17.75
	game.district.update_lights(3)
	game.run.quick = ["water", "wrap"]
	game.run.bag = {
		"water": 3,
		"beans": 2,
		"herb": 3,
		"wood": 4,
		"stone": 3,
		"scrap": 3,
		"cloth": 4,
		"wrap": 1,
		"tools": 1,
		"raw": 1,
		"gloves": 1,
		"fire": 1,
		"bar": 1
	}
	game.run.equipped = {"coat": 11, "vest": 17, "ruck": 24, "tools": 9}
	game.run.vitals = Vector3(73, 48, 60)
	await visit(Vector3(18.4, .03, -8.25), Vector3(18.8, .87, -11.05))
	await snap("stop")
	game._open_pack("stop/Worktable")
	game.pack.category = 2
	await snap("work")
	game.pack.section = 0
	game.pack.category = 4
	await snap("hand")
	game.pack.tab = 2
	game.pack.category = 1
	await snap("gear")
	game.pack.inspected = "wrap"
	await snap("inspect")
	game._back()
	var eye := Vector3(236, .08, -248)
	var target := Vector3(234, .38, -248)
	await visit(eye, target)
	game._open_pack("")
	game._preview("fire", 0)
	await snap("preview")
	game._command("use")
	if game.run.camps.is_empty():
		push_error("No valid fire location")
		quit(1)
		return
	game.run.hours = 20.35
	game.district.weather.refresh(game.run.hours, 1, true)
	game.hud.notice = ""
	await visit(eye, target)
	await snap("camp")
	var fire = game.run.camps.keys()[0]
	game._open_pack(fire)
	game.pack.category = 0
	await snap("boil")
	game._back()
	game.run.bag.chest = 1
	await visit(eye + Vector3.BACK * 1.58, target + Vector3.BACK * 1.58)
	game._open_pack("")
	game._preview("chest", 0)
	game._command("use")
	if game.run.camps.size() != 2:
		push_error("No valid chest location")
		quit(1)
		return
	var key = game.run.camps.keys()[1]
	game.run.opened[key] = {"water": 4, "stone": 12, "beans": 5, "gloves": 1, "tools": 1}
	game.camp.sync(game.walker.position, true)
	game._open_pack(key)
	await snap("store")
	game._back()
	game.hud.notice = ""
	await visit(Vector3(237.42, .1, -247.3), Vector3(234, .65, -247.3))
	await snap("both")
	game.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	quit()
