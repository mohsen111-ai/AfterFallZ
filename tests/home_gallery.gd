## Run against a disposable profile. Stage an example at the buildable clearing south of the pumps.
extends SceneTree

const MAIN = preload("res://main.tscn")
const Home = preload("res://building/homestead.gd")
var game
var folder := OS.get_environment("AFZ_REPORT")


func _initialize() -> void:
	call_deferred("_capture")


func _snap(label: String) -> void:
	for frame in 4:
		await RenderingServer.frame_post_draw
	var path := folder.path_join("v60-" + label + ".webp")
	if root.get_texture().get_image().save_webp(path, true, .95) != OK:
		quit(1)
	print(label, " ", game.state, " ", game.builder.reason, " ", game.walker.position)
	await process_frame


func _place(kind: String, x: float, z: float, angle := 0.0, tier := 0) -> void:
	var at := Vector3(x, .06, z)
	if kind == "roof":
		at.y += Home.RISE
	var piece := Home.plan(kind, at, angle)
	piece.tier = tier
	piece.hp = Home.STRENGTH[tier]
	game.run.base.parts[Home.key(kind, at)] = piece


func _face(point: Vector3, look: Vector3) -> void:
	game.district.landscape.follow(point, true)
	game.walker.position = point
	game.walker.stop()
	game.walker.camera.look_at(look)
	game.walker.rotation.y = game.walker.camera.rotation.y
	await physics_frame
	await physics_frame


func _capture() -> void:
	if not DirAccess.dir_exists_absolute(folder):
		quit(1)
		return
	game = MAIN.instantiate()
	root.add_child(game)
	Input.emulate_touch_from_mouse = true
	game._change("quality", "HIGH")
	game._change("stats", false)
	game._command("start")
	var run = game.run
	run.hours = 17.65
	run.panels = 3
	run.arrived = true
	run.scavenged = true
	game.hud.completed = 3
	game.district.weather.refresh(run.hours, 1, true)
	run.bag = {"wood": 9, "scrap": 3, "stone": 4, "water": 1, "beans": 1}
	await _face(Vector3(-14, .04, -45), Vector3(-12, 1.44, -45))
	game._open_pack("")
	game.pack.tab = 3
	await _snap("plans")
	game._construct("claim")
	game.hud.notice = ""
	game._open_pack(Home.GATE)
	game._construct("toggle")
	game.hud.notice = ""
	await _face(Vector3(-8, .04, -43), Vector3(-12, 1.42, -45))
	await _snap("house")
	game._open_pack("")
	game.pack.tab = 3
	await _snap("route")
	game._back()
	await _face(Vector3(11, .06, 24), Vector3(10, 1.3, 18))
	for x in [9, 12, 15]:
		_place("deck", x, 18)
		_place("wall", x, 16.5)
		_place("roof", x, 18)
	_place("door", 9, 19.5, 0, 2)
	_place("wall", 7.5, 18, PI / 2)
	_place("window", 13.5, 18, PI / 2)
	_place("fence", 16.5, 18, PI / 2, 1)
	_place("fence", 15, 19.5, 0, 1)
	game.builder.reset(run)
	game.builder.sync(game.walker.position)
	run.bag.bench = 1
	run.place("bench", Vector3(9.29, .06, 17.04), 0, 0)
	run.bag.chest = 1
	run.place("chest", Vector3(12, .06, 17.36), 0, 0)
	game.camp.sync(game.walker.position, true)
	await _face(Vector3(12, .14, 22.48), Vector3(12, 1.3, 19.5))
	game._open_pack("")
	game._construct("window")
	await _snap("preview")
	game._command("use")
	game.hud.notice = ""
	await _face(Vector3(15.6, .3, 25.5), Vector3(11.89, 1.33, 18.5))
	await _snap("cabin")
	var id := Home.key("door", Vector3(9, 0, 19.5))
	run.base.parts[id].hp = 125
	await _face(Vector3(9, .12, 21.44), Vector3(9, 1.45, 19.5))
	game._open_pack(id)
	await _snap("service")
	game._construct("toggle")
	game.hud.notice = ""
	await _face(Vector3(7.32, .15, 24.4), Vector3(11.25, 1.31, 18.5))
	await _snap("entry")
	game.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	print("Homestead gallery complete")
	quit()
