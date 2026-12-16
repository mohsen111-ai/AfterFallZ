## Real physics and touch input in the same isolated test profile as smoke.gd.
extends SceneTree

const MAIN = preload("res://main.tscn")
const Roamer = preload("res://world/roamer.gd")
const Atlas = preload("res://world/atlas.gd")
const Survivor = preload("res://player/survivor.gd")

var game
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if ok:
		print("PASS: ", message)
	else:
		failures += 1
		printerr("FAIL: ", message)


func _frames(count: int) -> void:
	for frame in count:
		await physics_frame


func _tap(at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 3
		event.position = at
		event.pressed = pressed
		root.push_input(event, true)


func _face(at: Vector3) -> void:
	game.walker.camera.look_at(at)
	game.walker.rotation.y = game.walker.camera.rotation.y


func _visit(p: Vector3, at: Vector3) -> void:
	game.district.landscape.follow(p, true)
	game.walker.position = p
	game.walker.stop()
	_face(at)
	await _frames(23)


func _strike_test() -> void:
	var group = game.infected
	var actions = game.actions
	var strike: Vector2 = game.hud.center("strike")
	_tap(strike)
	await _frames(45)
	_check(
		game.run.gloves == Survivor.GLOVE_LIFE and game.run.wounds.is_empty(),
		"Missing costs no glove wear"
	)
	await _visit(Vector3(-2.6, .03, -49), Vector3(-2.6, 1.25, -57))
	for i in 360:
		if group.target != null and group.target.state == Roamer.State.SWING:
			break
		await physics_frame
	var enemy: Roamer = group.target
	_check(enemy != null, "Convoy reaches striking range")
	if not enemy:
		return
	var origin := enemy.anchor
	_tap(strike)
	await _frames(6)
	_check(
		actions._arm.visible and game.run.wounds.is_empty(), "First-person windup precedes contact"
	)
	var before: float = actions.recovery
	_tap(strike)
	_check(actions.recovery == before, "Repeated touches cannot restart the strike")
	game._command("pack")
	await _frames(25)
	_check(
		actions.recovery == before and game.run.wounds.is_empty(),
		"Opening the backpack freezes a strike"
	)
	game._back()
	await _frames(12)
	_check(
		(
			game.run.wounds.get(origin) == 2
			and enemy.state == Roamer.State.STAGGER
			and actions.feedback > 0
		),
		"Contact interrupts the attack exactly once"
	)
	await _frames(25)
	for hit in 2:
		_face(enemy.position + Vector3.UP * 1.18)
		_tap(strike)
		await _frames(41)
	_check(
		game.run.gloves == Survivor.GLOVE_LIFE - 3 and game.run.vitals.x == 100,
		"Three contacts wear three points and prevent retaliation"
	)
	_check(
		enemy.state == Roamer.State.DOWN and enemy.collision_layer == 0 and group.target == null,
		"Downed infected no longer block or attack"
	)
	await _frames(30)
	var bones := enemy._bones
	var left := bones.get_bone_global_pose(bones.find_bone("LeftHand"))
	var right := bones.get_bone_global_pose(bones.find_bone("RightHand"))
	_check(
		absf((bones.global_basis * (left.origin - right.origin)).y) < .14,
		"Resting arms settle close to the ground"
	)
	await _visit(Vector3(300, .03, -100), Vector3(300, 1.3, -90))
	await _visit(Vector3(-2.6, .03, -49), Vector3(-2.6, 1.25, -57))
	_check(not group.active.has(0), "Returning from Eastgate does not respawn a cleared patrol")
	game._command("pause")
	game._command("title")
	game._command("continue")
	await _frames(25)
	_check(
		not group.active.has(0) and game.run.wounds.get(origin) == 6 and game.run.gloves == 15,
		"Continue preserves cleared patrols and equipment wear"
	)


func _noise_test() -> void:
	game._command("start")
	var group = game.infected
	game.walker.set_crouch(true)
	await _visit(Vector3(-2.6, .02, -43), Vector3(-2.6, 12, -47))
	var lure: Vector2 = game.hud.center("lure")
	_tap(lure)
	await _frames(3)
	_check(game.actions.lure_delay == 0, "An invalid noise target spends no cooldown")
	_face(Vector3(-3, .0, -54))
	_tap(lure)
	await _frames(5)
	var actor: Roamer = group.active[0]
	var sound: Vector3 = game.actions.lure_point
	_check(
		actor.state == Roamer.State.INVESTIGATE and actor._destination == sound and group.searching,
		"Aimed clatter attracts an unaware patrol"
	)
	_face(Vector3(-6, 0, -43))
	_tap(lure)
	await _frames(5)
	_check(
		game.actions.lure_point == sound and game.actions.lure_delay > 5, "Lure cannot be spammed"
	)
	await _frames(360)
	_check(actor.state == Roamer.State.PATROL, "After searching, an unseen player is forgotten")
	game.walker.set_crouch(false)
	await _visit(Vector3(-2, .02, -79), Vector3(0, 1, -85))
	var first: Roamer = group.active[1]
	var second: Roamer = group.active[2]
	first.activate(1, Vector3(-2, 0, -84), Vector3(-2, 0, -78), false)
	second.activate(2, Vector3(-3, 0, -96), Vector3(-3, 0, -101), false)
	await _frames(6)
	_check(
		(
			first.state == Roamer.State.CHASE
			and second.state == Roamer.State.INVESTIGATE
			and second._destination.distance_to(first.position) < 1
		),
		"Nearby patrols search at the caller instead of tracking a hidden player"
	)
	game._command("start")
	await _visit(Vector3(11, .03, -77), Vector3(18, 1, -77))
	var guard: Roamer
	for body in group.active.values():
		if body.door.is_equal_approx(Vector3(13, 0, -77)):
			guard = body
	_check(
		guard != null and guard.state == Roamer.State.CHASE,
		"An indoor patrol sees the player through the open clinic entrance"
	)
	if guard:
		for frame in 420:
			if guard.position.x < 13:
				break
			await physics_frame
		_check(guard.position.x < 13, "The clinic patrol can leave through its doorway")
	var wood: Vector2 = group.WOODS[0]
	var start := Vector3(wood.x, game.Relief.height(wood), wood.y)
	await _visit(start + Vector3.UP * .03 + Vector3.RIGHT * 2, start + Vector3.UP)
	var found := false
	for body in group.active.values():
		if body.anchor == start:
			found = true
	_check(
		found and group.get_child_count() <= group.LIMIT, "Woodland patrols reuse the six-body pool"
	)


func _cover_test() -> void:
	game._command("start")
	await _visit(Vector3(18, .02, -82.78), Vector3(18, 1.4, -81.24))
	var guard: Roamer
	for actor in game.infected.active.values():
		if actor.door.is_equal_approx(Vector3(13, 0, -77)):
			guard = actor
	if not guard:
		_check(false, "A guard patrols the clinic behind the side wall")
		return
	guard.position = Vector3(18, .02, -81.24)
	guard.rotation.y = PI
	await _frames(3)
	_check(
		not guard.exposed(game.walker) and not game.infected.target,
		"The clinic side wall blocks sight at close range"
	)
	_tap(game.hud.center("strike"))
	await _frames(43)
	_check(
		game.run.wounds.is_empty() and game.run.gloves == Survivor.GLOVE_LIFE,
		"Strikes cannot pass through walls"
	)
	_tap(game.hud.center("lure"))
	await _frames(4)
	_check(game.actions.lure_point.z < -82, "Clatter stops at the near face of a wall")
	game._command("start")
	await _visit(Vector3(-2.6, .03, -49), Vector3(-2.6, 1.25, -57))
	for i in 340:
		if game.infected.target:
			break
		await physics_frame
	_check(game.infected.target != null, "Player initially faces a valid target")
	_tap(game.hud.center("strike"))
	await _frames(4)
	_face(Vector3(-2.6, 1.3, -42))
	await _frames(16)
	_check(game.run.wounds.is_empty(), "Turning away during the windup cancels contact")


func _gear_test() -> void:
	game._command("start")
	var run: Survivor = game.run
	var correct := true
	for address in Atlas.GUARDED:
		var entry: Array = Atlas.GUARDED[address]
		var key: String = address + "/" + entry[0]
		correct = correct and run.search(key) == {entry[1]: 1}
	_check(correct, "Every guarded site offers its promised single item")
	run.collect("18,-119/Parcel bin", "gloves")
	_check(not run.use("gloves") and run.bag.get("gloves") == 1, "New gloves cannot waste a spare")
	run.gloves = 1
	await _visit(Vector3(-2.6, .03, -49), Vector3(-2.6, 1.25, -57))
	for frame in 360:
		if game.infected.target and game.infected.target.state == Roamer.State.SWING:
			break
		await physics_frame
	for i in 2:
		_tap(game.hud.center("strike"))
		await _frames(42)
	var anchor: Vector3 = game.infected.routes[0][0]
	_check(
		run.gloves == 0 and run.wounds.get(anchor) == 3,
		"Worn gloves fall back to bare hands without locking combat"
	)
	game._command("pack")
	_tap(game.pack._offset() + Vector2(430, 198))
	_check(
		run.gloves == Survivor.GLOVE_LIFE and run.bag.is_empty(),
		"Tap Wear to replace the worn pair"
	)
	game._back()
	var check := Survivor.new()
	_check(
		check.restore() and check.wounds.get(anchor) == 3 and check.gloves == Survivor.GLOVE_LIFE,
		"Partial damage and replacement gloves survive saving"
	)


func _migration_test() -> void:
	# Reproduce the last preview's save format, including an already
	# searched post office. New rewards must not refill an old location.
	var data := Survivor._read(Survivor.PATH)
	data.version = 3
	for field in ["old_lots", "gloves", "wounds"]:
		data.erase(field)
	data.opened = {"18,-119/Front desk": {}, "-17,-45/Supply crate": {}}
	var file := FileAccess.open(Survivor.PATH, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	var migrated := Survivor.new()
	_check(
		(
			migrated.restore()
			and migrated.gloves == Survivor.GLOVE_LIFE
			and migrated.wounds.is_empty()
		),
		"Version 0.3.1 loads without carrying over another run's encounters"
	)
	_check(
		(
			not migrated.search("18,-119/Parcel bin").has("gloves")
			and migrated.search("-17,-45/Supply crate").is_empty()
		),
		"Old searches preserve their original loot rules"
	)
	_check(
		(
			migrated.save()
			and migrated.restore()
			and migrated.search("319,-119/Supply crate") == {"gloves": 1}
		),
		"Unvisited lots use the new rewards after migration"
	)
	data = Survivor._read(Survivor.PATH)
	data.gloves = -1
	file = FileAccess.open(Survivor.PATH, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	_check(
		Survivor._read(Survivor.PATH).is_empty() and migrated.restore(),
		"Invalid glove condition falls back to the previous valid save"
	)


func _animation_test() -> void:
	var actor := Roamer.new()
	game.add_child(actor)
	var arrays := actor._mesh.mesh.surface_get_arrays(0)
	_check(
		(
			arrays[Mesh.ARRAY_TEX_UV2] != null
			and arrays[Mesh.ARRAY_TEX_UV2].size() == arrays[Mesh.ARRAY_VERTEX].size()
		),
		"Clothing coordinates are imported with the rig"
	)
	var tracks := true
	for name in [&"ZombieIdle", &"ZombieWalk", &"ZombieRun", &"ZombieAttack"]:
		var clip := actor._animation.get_animation(name)
		for joint in ["Head", "Spine2"]:
			var found := false
			for i in clip.get_track_count():
				if (
					clip.track_get_type(i) == Animation.TYPE_ROTATION_3D
					and str(clip.track_get_path(i)).ends_with(":" + joint)
				):
					found = true
			tracks = tracks and found
	_check(tracks, "All clips resample the spine and head before procedural gestures")
	actor.activate(2, Vector3.ZERO, Vector3.BACK, false)
	actor._animate(.016, 0)
	var start := actor._bones.get_bone_pose_rotation(actor._head)
	actor.state = Roamer.State.INVESTIGATE
	for i in 60:
		actor._animate(1. / 60., 0)
	var turned := actor._bones.get_bone_pose_rotation(actor._head)
	_check(
		start.angle_to(turned) > .08 and turned.is_normalized(),
		"The search gesture changes head direction"
	)
	actor.retire()
	actor.activate(2, Vector3.ZERO, Vector3.BACK, false)
	actor._animate(.016, 0)
	_check(
		actor._bones.get_bone_pose_rotation(actor._head).angle_to(start) < .002,
		"Reusing an infected resets the gesture without pose drift"
	)
	actor.free()


func _run() -> void:
	game = MAIN.instantiate()
	root.add_child(game)
	game._command("start")
	_animation_test()
	await _strike_test()
	await _noise_test()
	await _cover_test()
	await _gear_test()
	_migration_test()
	game.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	print("Encounter checks complete: ", failures, " failed")
	quit(1 if failures else 0)
