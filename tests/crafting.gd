## Real physics and touch input in the same isolated test profile as smoke.gd.
extends SceneTree

const MAIN = preload("res://main.tscn")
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


func _pack_tap(rect: Rect2) -> void:
	_tap(game.pack._offset() + rect.get_center())


func _kit_checks() -> void:
	var run := Survivor.new()
	run.opened["cache"] = {"water": 5}
	run.receive("water", 23)
	_check(
		(
			run.collect("cache", "water") == 1
			and run.opened.cache.water == 4
			and not run.receive("bar", 1)
		),
		"A partial stack fits exactly and leaves the rest behind"
	)
	run.bag = {"wood": 1, "scrap": 2, "cloth": 3}
	_check(
		not run.craft("ruck", "Bench") and not run.craft("fire", "Hand") and run.bag.size() == 3,
		"Missing materials and tools leave the bag unchanged"
	)
	_check(
		(
			run.craft("tools", "Hand")
			and run.use("tools")
			and not run.craft("coat", "Hand")
			and run.equipped.tools == 12
		),
		"A tool kit alone cannot replace a worktable"
	)
	run.equipped.tools = 1
	_check(
		run.craft("coat", "Bench") and run.use("coat") and run.equipped.tools == 0,
		"Bench consumes the last tool use"
	)
	run.bag = {"vest": 1, "ruck": 1, "water": 25}
	_check(
		run.use("vest") and run.use("ruck") and run.capacity() == 22000,
		"Worn pack increases capacity"
	)
	run.equipped.ruck = 1
	_check(
		(
			run.absorb_hit(12) == 6
			and run.equipped.coat == 17
			and run.equipped.vest == 23
			and run.capacity() == 12000
			and run.bag.water == 25
		),
		"Gear wears down without deleting surplus items"
	)
	run.bag = {"cloth": 2, "herb": 4}
	run.vitals.x = 40
	run.craft("wrap", "Hand")
	run.craft("wrap", "Hand")
	_check(
		run.use("wrap") and run.vitals.x == 60 and not run.use("wrap") and run.bag.wrap == 1,
		"Dressings give immediate aid and cannot stack while healing"
	)
	run.advance(10, false)
	_check(
		run.healing == 0 and run.vitals.x == 85,
		"Dressing restores a further 25 health in ten seconds"
	)
	run.bag = {"fire": 1, "raw": 2, "herb": 2, "wood": 1, "beans": 1}
	var key := run.place("fire", Vector3.ZERO, 0, 0)
	run.hours += 5
	_check(
		not run.use("raw") and not run.craft("water", run.station(key)) and run.bag.raw == 2,
		"Cold fires cannot boil untreated water"
	)
	_check(
		(
			run.feed_fire(key)
			and run.craft("water", run.station(key))
			and run.craft("water", run.station(key))
			and run.craft("tea", "Fire")
			and run.craft("stew", "Fire")
			and run.bag == {"tea": 1, "stew": 1}
		),
		"Relight with wood, boil, brew and cook"
	)
	_check(
		run.pack_up(key) and run.bag.stone == 2 and not run.pack_up(key), "Reclaim fire stones once"
	)
	run.bag = {"chest": 1, "water": 4}
	key = run.place("chest", Vector3.ZERO, 0, 0)
	run.opened[key] = {"stone": 95}
	_check(
		run.store(key, "water", 4) == 1 and run.bag.water == 3 and not run.pack_up(key),
		"Chest only accepts what fits and protects stored items"
	)
	run.bag = {"wood": 5, "scrap": 3}
	run.craft("bench", "Hand")
	key = run.place("bench", Vector3.ZERO, 0, 0)
	_check(
		run.station(key) == "Bench" and run.pack_up(key) and run.bag.bench == 1,
		"Portable worktable deploys and packs up"
	)


func _workshop() -> void:
	var p = game.pack
	var run = game.run
	await _visit(Vector3(20.75, .03, -8.9), Vector3(20.75, .32, -11))
	_check(game._focused == "gstop/wood", "Aim at the woodpile by the boarded shop")
	_tap(game.hud.center("use"))
	_tap(game.hud.center("use"))
	_check(run.bag.get("wood") == 2, "A gathered pile cannot be harvested twice")
	run.hours += 24.0
	_tap(game.hud.center("use"))
	_check(run.bag.get("wood") == 4, "A day later the pile is available again")
	await _visit(Vector3(18.4, .03, -8.25), Vector3(18.8, .87, -11.05))
	run.bag = {"wood": 4, "scrap": 2, "water": 2}
	_tap(game.hud.center("use"))
	_check(
		p.visible and p.tab == 1 and p.section == 1 and p.key == "stop/Worktable",
		"Touch opens the fixed worktable at bench recipes"
	)
	_pack_tap(p._recipe_rect(0))
	_check(run.bag == {"water": 2, "chest": 1}, "Craft a chest using the bench controls")
	_pack_tap(p._filter_rect(1))
	_tap(p._offset() + Vector2(59, 190))
	_pack_tap(p._pair(0, 294))
	_check(run.quick[0] == "water", "Bind an inspected item to quick slot one")
	_pack_tap(p.CLOSE)
	run.vitals.z = 30
	_tap(game.hud.center("quick1"))
	_check(run.bag.get("water") == 1 and run.vitals.z == 68, "Drink from a quick slot on the HUD")


func _indoor_storage() -> void:
	var p = game.pack
	var run = game.run
	await _visit(Vector3(-14.3, .025, -45), Vector3(-17, .04, -45))
	run.bag.fire = 1
	_tap(game.hud.center("pack"))
	_pack_tap(p._filter_rect(4))
	_pack_tap(p._row_rect(0, false))
	_tap(game.hud.center("use"))
	_check(
		game.camp.reason == "Campfires go outside" and run.bag.has("fire"),
		"Indoor fire placement is rejected without spending the kit"
	)
	game._back()
	_check(game.state == "play" and game.camp.item == "", "Back cancels the placement preview")
	_tap(game.hud.center("pack"))
	_pack_tap(p._filter_rect(4))
	_pack_tap(p._row_rect(1, false))
	_check(
		game.camp.item == "chest" and game.camp.reason == "",
		"Open floor in the house accepts a chest"
	)
	_tap(game.hud.center("use"))
	await _frames(4)
	var key: String = game._focused
	_check(
		run.camps.has(key) and game.camp.active.has(key) and not run.bag.has("chest"),
		"Placed chest has a physical interaction target"
	)
	if not run.camps.has(key):
		return
	_tap(game.hud.center("use"))
	_pack_tap(p._row_rect(0, false))
	_check(
		run.opened[key] == {"water": 1} and not run.bag.has("water"),
		"Transfer a stack into indoor storage"
	)
	_pack_tap(p.CLOSE)
	game.camp.sync(Vector3(300, 0, 300), true)
	_check(
		not game.camp.active.has(key) and run.opened[key].water == 1,
		"Leaving the cell unloads the chest without losing its contents"
	)
	game.camp.sync(game.walker.position, true)
	game._command("pause")
	game._command("title")
	game._command("continue")
	await _frames(6)
	run = game.run
	_check(
		(
			run.opened.get(key) == {"water": 1}
			and run.quick[0] == "water"
			and run.harvested.has("gstop/wood")
			and game._focused == key
		),
		"Continue restores the chest, quick slots and harvest timers"
	)
	_tap(game.hud.center("use"))
	_pack_tap(p.ALL)
	_pack_tap(p.ALL)
	_check(
		(
			not run.camps.has(key)
			and not run.opened.has(key)
			and run.bag.get("water") == 1
			and run.bag.has("chest")
		),
		"Empty and pack up a chest using touch"
	)


func _outdoors() -> void:
	var p = game.pack
	var run = game.run
	await _visit(Vector3(1, .01, 14), Vector3(1, .35, 12))
	run.bag = {"wood": 3, "stone": 2, "raw": 1, "chest": 1}
	_tap(game.hud.center("pack"))
	_pack_tap(p._nav_rect(1))
	_pack_tap(p._recipe_rect(0))
	_pack_tap(p._filter_rect(4))
	_pack_tap(p._row_rect(0, false))
	_tap(game.hud.center("use"))
	await _frames(5)
	var key: String = game._focused
	_check(
		run.station(key) == "Fire" and game.camp._fire_light.visible,
		"Hand crafting and placement light a fire"
	)
	if run.station(key) != "Fire":
		return
	_tap(game.hud.center("use"))
	_pack_tap(p._recipe_rect(0))
	_tap(p._offset() + Vector2(650, 525))
	_check(
		(
			run.bag.get("water") == 1
			and not run.bag.has("wood")
			and run.camps[key][3] > run.hours + 7.9
		),
		"Boil and refuel using the fire menu"
	)
	_pack_tap(p.CLOSE)
	_tap(game.hud.center("pack"))
	_pack_tap(p._filter_rect(4))
	_pack_tap(p._row_rect(0, false))
	_tap(game.hud.center("use"))
	_check(
		game.camp.reason != "" and run.bag.has("chest"),
		"Overlapping placement leaves the chest in the backpack"
	)
	game._back()
	await _visit(Vector3(1, .01, 19), Vector3(1, .18, 17.58))
	run.bag.water = 3
	_tap(game.hud.center("pack"))
	_tap(p._offset() + Vector2(59, 190))
	_pack_tap(p._pair(0, 378))
	_tap(game.hud.center("use"))
	await _frames(5)
	key = game._focused
	_check(
		run.bag.get("water") == 2 and run.opened.get(key) == {"water": 1},
		"Drop one item from a stack and target the dropped pack"
	)
	_tap(game.hud.center("use"))
	_pack_tap(p.ALL)
	_check(
		game.state == "play" and not game.camp.active.has(key) and run.bag.get("water") == 3,
		"Recover the item and clear its world prop"
	)
	await _visit(Vector3(234, 0, -248), Vector3(223, 1, -248))
	game.walker.move_stick = Vector2.UP
	for i in 405:
		await physics_frame
		if game._focused == "gshore/raw":
			_tap(game.hud.center("use"))
			break
	game.walker.stop()
	_check(run.bag.get("raw") == 1, "Collect untreated water by wading into Lake Gray")


func _field_checks() -> void:
	var p = game.pack
	var run = game.run
	run.bag = {"tools": 1, "ruck": 1}
	_tap(game.hud.center("pack"))
	_pack_tap(p._nav_rect(2))
	_pack_tap(p._pair(0, 498))
	_check(
		run.quick[0] == "" and game.hud._unused_slot("quick1"),
		"Clear a quick slot even after its last item is gone"
	)
	_pack_tap(p._filter_rect(3))
	_pack_tap(p._row_rect(0, false))
	_pack_tap(p._row_rect(0, false))
	_pack_tap(p.CLOSE)
	_check(
		run.equipped.tools == 12 and run.equipped.ruck == 30 and run.bag.is_empty(),
		"Equip a pack and tool kit by tapping gear rows"
	)
	await _visit(Vector3(8, .03, 9.35), Vector3(8, .68, 6.7))
	_tap(game.hud.center("use"))
	_tap(game.service._offset() + game.service.SALVAGE.get_center())
	_tap(game.service._offset() + game.service.LEAVE.get_center())
	_check(run.bag.get("scrap") == 2, "Salvage the abandoned pickup at Mercy Pass")
	await _visit(Vector3(-14.88, .025, -47.0), Vector3(-14.88, .48, -49.33))
	_tap(game.hud.center("use"))
	_check(run.bag.get("cloth") == 2, "Recover cloth from the red house sofa")
	var pine := Vector3(47.39399, 6.192173, 34.02792)
	await _visit(pine + Vector3(0, .4, 1.65), pine + Vector3.UP * 1.2)
	_tap(game.hud.center("use"))
	_check(run.bag.get("wood") == 2, "Gather from a living tree in a streamed cell")
	run.bag = {"chest": 1}
	for trial in [
		[Vector3(0, .03, 16.45), Vector3(0, .04, 14.5), "spawn"],
		[Vector3(-10, .03, -45), Vector3(-12, .03, -45), "entrance"],
		[Vector3(232, 0, -248), Vector3(230, -.5, -248), "shore"]
	]:
		await _visit(trial[0], trial[1])
		_tap(game.hud.center("pack"))
		_pack_tap(p._row_rect(0, false))
		_tap(game.hud.center("use"))
		_check(
			game.camp.reason != "" and run.bag.has("chest"), "Placement protects the " + trial[2]
		)
		game._back()
	var saved := Survivor.new()
	_check(
		(
			run.save()
			and saved.restore()
			and saved.equipped == run.equipped
			and saved.camps == run.camps
		),
		"Equipped items and remaining fuel survive a save and reload"
	)


func _migration() -> void:
	var data := Survivor._read(Survivor.PATH)
	data.version = 4
	for field in ["quick", "equipped", "healing", "serial", "camps", "harvested", "legacy_stock"]:
		data.erase(field)
	data.opened = {"18,-52/Refrigerator": {"juice": 1}}
	data.bag = {"water": 60}
	var file := FileAccess.open(Survivor.PATH, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	var migrated := Survivor.new()
	_check(
		(
			migrated.restore()
			and migrated.bag == data.bag
			and migrated.opened == data.opened
			and migrated.camps.is_empty()
			and not migrated.receive("bar", 1)
		),
		"Previous saves retain overweight inventories and searched containers"
	)
	migrated.save()
	migrated.save()
	data = Survivor._read(Survivor.PATH)
	data.quick[0] = "chest"
	file = FileAccess.open(Survivor.PATH, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	_check(
		Survivor._read(Survivor.PATH).is_empty() and migrated.restore() and migrated.quick[0] == "",
		"Malformed equipment data falls back to a valid backup"
	)


func _run() -> void:
	_kit_checks()
	game = MAIN.instantiate()
	root.add_child(game)
	game._command("start")
	await _workshop()
	await _indoor_storage()
	await _outdoors()
	await _field_checks()
	_migration()
	game.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	print("Crafting checks complete: ", failures, " failed")
	quit(1 if failures else 0)
