## Run through tools/test.sh, which isolates user data from real player settings.
extends SceneTree

const MAIN = preload("res://main.tscn")

var failures := 0
var game


func _initialize() -> void:
	call_deferred("_run")


func _expect(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", description)
	else:
		print("PASS: ", description)


func _touch(id: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _drag(id: int, point: Vector2, offset: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = point
	event.relative = offset
	root.push_input(event, true)


func _click(caption: String) -> void:
	for child in game.menu.get_children():
		if child is Button and child.get("caption") == caption:
			var pos: Vector2 = child.get_global_rect().get_center()
			var motion := InputEventMouseMotion.new()
			motion.position = pos
			root.push_input(motion, true)
			for pressed in [true, false]:
				var event := InputEventMouseButton.new()
				event.button_index = MOUSE_BUTTON_LEFT
				event.pressed = pressed
				event.position = pos
				root.push_input(event, true)
			return
	_expect(false, "Missing button " + caption)


# Steer by the same input vector as the thumbstick. No teleports between panels.
func _walk_to(point: Vector2) -> bool:
	for tick in 240:
		var pos: Vector3 = game.walker.position
		var offset := Vector3(point.x - pos.x, 0, point.y - pos.z)
		if offset.length() < .32:
			game.walker.move_stick = Vector2.ZERO
			return true
		var local: Vector3 = game.walker.basis.inverse() * offset
		game.walker.move_stick = Vector2(local.x, local.z).limit_length()
		await physics_frame
	printerr("Route blocked at ", game.walker.position, " walking to ", point)
	return false


func _dispose_scene() -> void:
	game.queue_free()
	await process_frame
	# The audio mixer runs on real time even under --fixed-fps.
	OS.delay_msec(100)
	await process_frame
	await process_frame


func _run() -> void:
	game = MAIN.instantiate()
	root.add_child(game)
	await process_frame
	_expect(game.state == "title" and game.vista.current, "Main menu loads")
	_click("SETTINGS")
	await process_frame
	_expect(game.state == "settings", "Button navigation")
	_click("CREDITS")
	await process_frame
	_expect(game.state == "credits", "Engine and font notices")
	game._back()
	game._change("sensitivity", 1.25)
	game._change("quality", "LOW")
	_expect(
		not game.district.sunlight.shadow_enabled and root.scaling_3d_scale < .7,
		"Low quality preset"
	)
	game._change("stats", true)
	_click("EDIT TOUCH LAYOUT")
	var pause: Vector2 = game.hud.center("pause")
	var delta := Vector2(-20, 112)
	_touch(0, pause, true)
	_drag(0, pause + delta, delta)
	_touch(0, pause + delta, false)
	_expect(
		game.hud.center("pause").distance_to(pause + delta) < 1, "Pause can move out of toolbar"
	)
	var start: Vector2 = game.hud.center("jump")
	var shift := Vector2(-45, 15)
	_touch(0, start, true)
	_drag(0, start + shift, shift)
	_touch(0, start + shift, false)
	_expect(game.hud.center("jump").distance_to(start + shift) < 1, "Touch repositioning")
	_touch(1, Vector2(game.hud.size.x * .5 + 292, 58), true)
	_touch(1, Vector2(game.hud.size.x * .5 + 292, 58), false)
	_expect(game.state == "settings", "Layout done")
	_click("DONE")
	_click("START GAME")
	for i in 10:
		await physics_frame
	_expect(
		game.state == "play" and game.walker.camera.current and game.walker.is_on_floor(),
		"Spawn and ground collision"
	)
	game._command("use")
	_expect(game.hud.completed == 0, "Out of range interaction rejected")
	var spawn: Vector3 = game.walker.position
	var yaw: float = game.walker.rotation.y
	var stick: Vector2 = game.hud.center("move")
	_touch(1, stick, true)
	_drag(1, stick + Vector2.UP * 80, Vector2.UP * 80)
	_touch(2, Vector2(900, 310), true)
	_drag(2, Vector2(945, 330), Vector2(45, 20))
	for i in 15:
		await physics_frame
	_expect(
		game.walker.position.distance_to(spawn) > .5 and game.walker.rotation.y != yaw,
		"Simultaneous walk and look"
	)
	_touch(2, Vector2(945, 330), false)
	_expect(game.walker.move_stick.length() > .9, "Independent finger release")
	_touch(3, game.hud.center("jump"), true)
	_touch(3, game.hud.center("jump"), false)
	for i in 4:
		await physics_frame
	_expect(game.walker.position.y > .1, "Jump")
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_expect(
		game.state == "pause" and game.walker.move_stick == Vector2.ZERO,
		"Suspend clears held movement"
	)
	var paused_position: Vector3 = game.walker.position
	for i in 3:
		await physics_frame
	_expect(game.walker.position == paused_position, "Physics paused")
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_click("RESUME")
	_expect(game.state == "play", "Resume")
	var route := [
		[Vector2(4, 3.4)],
		[Vector2(10.7, -.6), Vector2(11.6, -9.6), Vector2(13.4, -10.05)],
		[Vector2(5.6, -9.6), Vector2(5.6, -22.3), Vector2(8.9, -23)]
	]
	for i in route.size():
		var reached := true
		for point in route[i]:
			if not await _walk_to(point):
				reached = false
				break
		_expect(reached, "Walk to panel %d" % (i + 1))
		for j in 3:
			await physics_frame
		_touch(2, game.hud.center("use"), true)
		_touch(2, game.hud.center("use"), false)
		_expect(game.hud.completed == i + 1, "Power panel %d" % (i + 1))
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_expect(game.state == "pause", "Android back opens pause")
	_click("MAIN MENU")
	_click("START GAME")
	_expect(
		game.hud.completed == 0 and game.walker.position == game.walker.SPAWN,
		"Restart resets the test route"
	)
	await _dispose_scene()
	game = MAIN.instantiate()
	root.add_child(game)
	_expect(
		(
			game.prefs.stats
			and game.walker.sensitivity == 1.25
			and game.hud.center("jump").distance_to(start + shift) < 1
		),
		"Preferences survive reload"
	)
	await _dispose_scene()
	print("AfterFallZ checks complete: ", failures, " failed")
	quit(1 if failures else 0)
