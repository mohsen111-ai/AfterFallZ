## Real physics and touch input in the same isolated test profile as smoke.gd.
extends SceneTree

const MAIN = preload("res://main.tscn")
const Survivor = preload("res://player/survivor.gd")
const Garage = preload("res://motor/garage.gd")
const Home = preload("res://building/homestead.gd")
const Roamer = preload("res://world/roamer.gd")
const SITE := Vector3(9, .06, 18)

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


func _plans() -> void:
	_tap(game.hud.center("pack"))
	_pack_tap(game.pack._nav_rect(3))


func _build(kind: String) -> void:
	_plans()
	_pack_tap(game.pack._plan_rect(game.pack.PLANS.find(kind)))
	await _frames(2)
	var b = game.builder
	var why: String = b.reason
	var id := Home.key(kind, b.candidate.get("at", Vector3.ZERO))
	_tap(game.hud.center("use"))
	_check(
		game.state == "play" and b.active.has(id) and not game.hud.placing,
		"Place " + kind + " by touch " + why
	)
	if game.state != "play" or game.hud.placing:
		game._back()
	await _frames(2)


func _solid(a: Vector3, b: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(a, b, 1, [game.walker.get_rid()])
	return not game.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _plot() -> void:
	var b = game.builder
	var run = game.run
	run.bag = {"wood": 13, "scrap": 2}
	var before: Dictionary = run.bag.duplicate()
	_plans()
	_check(game.state == "pack" and game.pack.tab == 3, "Backpack opens the Build page")
	_pack_tap(game.pack._plan_rect(0))
	await _frames(2)
	_tap(game.hud.center("use"))
	_check(b.reason != "" and game.hud.placing and before == run.bag, "Station and road stay clear")
	game._back()
	_check(not b._ghost.visible and not game.hud.placing, "Back cancels the preview without cost")
	await _visit(SITE + Vector3(0, .08, 3), SITE)
	b.begin("deck")
	b.aim(game.walker)
	_check(
		b.reason == "" and b._ghost.visible and run.bag == before,
		"Preview is free on dry open land"
	)
	run.bag.wood = 2
	_check(not b.confirm(game.walker) and run.bag.wood == 2, "Confirm rechecks resources")
	b.cancel()
	run.bag = before
	await _build("deck")
	var tile := Home.key("deck", SITE)
	if not b.active.has(tile):
		return
	_check(run.bag.wood == 10, "Only the placed floor costs three wood")
	b.begin("deck")
	_check(not b.confirm(game.walker) and run.bag.wood == 10, "No duplicate foundation")
	b.cancel()
	game.walker.move_stick = Vector2(0, -.7)
	await _frames(57)
	game.walker.move_stick = Vector2.ZERO
	await _frames(5)
	_check(
		b.floor_at(game.walker.position) and game.walker.position.z < SITE.z + 1,
		"Walk onto the foundation from bare ground without jumping"
	)
	await _visit(SITE + Vector3.UP * .11, SITE + Vector3(0, 1.4, -2))
	_check(b.floor_at(game.walker.position), "Walkable surface on the new foundation")
	b.begin("roof")
	_check(not b.confirm(game.walker), "A roof needs a full-height support")
	b.cancel()
	await _build("window")
	var front := Home.key("window", SITE + Vector3.FORWARD * 1.5)
	var edge := SITE + Vector3.FORWARD * 1.5
	# End just beyond the frame. A pine stands behind the northern window.
	_check(
		(
			_solid(edge + Vector3(0, .5, 1), edge + Vector3(0, .5, -1))
			and not _solid(edge + Vector3(.5, 1.4, 1), edge + Vector3(.5, 1.4, -.21))
		),
		"Window has a solid sill and an actual opening"
	)
	b.begin("wall")
	_check(not b.confirm(game.walker), "One side per slot")
	b.cancel()
	await _build("roof")
	_check(b.floor_at(game.walker.position, true), "A roof shields its tile from rain")
	_check(
		b.manage(front, "remove") != "" and b.manage(tile, "remove") != "",
		"Protect the last roof support and occupied floor"
	)
	_face(SITE + Vector3(-2, 1.4, 0))
	await _build("wall")
	_face(SITE + Vector3(2, 1.4, 0))
	await _build("fence")
	_face(SITE + Vector3(0, 1.4, 2))
	await _build("door")
	var door := Home.key("door", SITE + Vector3.BACK * 1.5)
	if not b.active.has(door):
		return
	_check(game._focused == door, "Aim at a new gate")
	_tap(game.hud.center("use"))
	_pack_tap(game.pack.MANAGE)
	await _frames(3)
	var eye := SITE + Vector3.UP
	_check(
		not _solid(eye, eye + Vector3.BACK * 3) and game._focused == door,
		"Raised shutter can be targeted through its opening"
	)
	await _visit(SITE + Vector3(0, .05, 1.49), eye)
	_check(
		b.manage(door, "toggle") != "" and run.base.parts[door].opened,
		"Closing cannot trap the player"
	)
	await _visit(SITE + Vector3.UP * .08, eye + Vector3.BACK * 2)
	_tap(game.hud.center("use"))
	_pack_tap(game.pack.MANAGE)
	await _frames(3)
	_check(
		_solid(eye, eye + Vector3.BACK * 3) and not run.base.parts[door].opened,
		"Lowered shutter blocks passage"
	)
	run.bag = {"wood": 4, "stone": 2, "scrap": 2}
	for i in 2:
		_tap(game.hud.center("use"))
		_pack_tap(game.pack.STRENGTHEN)
		await _frames(2)
	_check(
		(
			run.base.parts[door].tier == 2
			and run.base.parts[door].hp == 250
			and run.bag == {"wood": 4}
		),
		"Stone and steel add strength and consume supplies"
	)
	var actor := Roamer.new()
	game.add_child(actor)
	actor.activate(0, SITE + Vector3.BACK * 2, SITE, false)
	actor.state = Roamer.State.INVESTIGATE
	actor.velocity = Vector3.FORWARD * 12
	actor.move_and_slide()
	var hits := {0: actor}
	_check(
		b.pressure(2, hits) != "" and run.base.parts[door].hp == 225,
		"Contact from an alerted patrol wears a closed shutter"
	)
	_check(
		b.pressure(.15, hits) == "" and run.base.parts[door].hp == 225,
		"Contact damage is rate limited"
	)
	for i in 9:
		b.pressure(1.2, hits)
	actor.free()
	await _frames(2)
	_check(
		run.base.parts[door].hp == 0 and not _solid(eye, eye + Vector3.BACK * 3),
		"A breach reopens the passage"
	)
	_tap(game.hud.center("use"))
	_pack_tap(game.pack.REPAIR)
	await _frames(2)
	_check(
		run.base.parts[door].hp == 75 and run.bag.wood == 3 and _solid(eye, eye + Vector3.BACK * 3),
		"One wood repairs a breach and restores collision"
	)
	var v = Survivor.new()
	_check(
		game._save_run() and v.restore() and v.base.parts.size() == 6, "Reload a six-piece shelter"
	)
	await _visit(Vector3(311, 1, 180), Vector3(300, 1, 180))
	_check(b.active.is_empty() and run.base.parts.size() == 6, "Distant buildings unload")
	await _visit(SITE + Vector3.UP * .11, eye + Vector3.BACK * 2)
	_check(
		b.active.size() == 6 and _solid(eye, eye + Vector3.BACK * 3),
		"The returning neighborhood restores collisions"
	)
	_tap(game.hud.center("use"))
	_pack_tap(game.pack.REMOVE)
	_check(b.active.has(door), "Dismantling requires a second tap")
	_pack_tap(game.pack.REMOVE)
	await _frames(3)
	_check(not b.active.has(door) and run.bag.wood == 4, "Dismantling refunds one wood once")


func _house() -> void:
	var run = game.run
	var b = game.builder
	var p = game.pack
	run.bag = {"water": 3, "wood": 2}
	var home = run.base
	_check(home.claim_error(Vector3(102, 0, 156), {}, false) != "", "Flooded farmhouse excluded")
	_check(home.claim_error(Vector3(18, 0, -77), {}, false) != "", "Clinic excluded")
	_check(
		home.claim_error(Vector3(-44, 0, -84), {}, false) != "",
		"An uncleared house cannot be claimed"
	)
	var route: Vector3 = game.infected.routes[game.infected.ROUTES.size() + 1][0]
	_check(
		home.claim_error(Vector3(-44, 0, -84), {route: 6}, false) == "",
		"Clearing the resident unlocks the guarded address"
	)
	_check(home.claim_error(Vector3(-17, 0, -45), {}, true) != "", "No claiming during a pursuit")
	var here := Vector3(-14, .05, -45)
	var door := Vector3(-12, 1.4, -45)
	await _visit(here, door)
	_plans()
	_pack_tap(p.NAVIGATE)
	await _frames(3)
	_check(
		home.home == 0 and run.bag == {"water": 3} and game.state == "play",
		"Claim the first house for two wood"
	)
	if home.home < 0:
		return
	_check(
		run.opened.has(Home.STOCK) and run.storage_limit(Home.STOCK) == 60000,
		"House locker is independent of loot caches"
	)
	_plans()
	_pack_tap(p.HOUSE)
	_pack_tap(p._row_rect(0, false))
	_pack_tap(p.CLOSE)
	await _frames(3)
	_check(
		run.opened[Home.STOCK] == {"water": 3} and run.bag.is_empty(),
		"Store items through the locker page"
	)
	_check(
		b.manage(Home.GATE, "remove") != "" and home.home == 0,
		"Stored supplies prevent accidental release"
	)
	_check(game._focused == Home.GATE, "Shutter accessible inside")
	_tap(game.hud.center("use"))
	_pack_tap(p.MANAGE)
	await _frames(3)
	_check(_solid(here + Vector3.UP, door + Vector3.RIGHT), "House entrance closes")
	game._save_run()
	game._begin(true)
	await _frames(3)
	run = game.run
	_check(
		(
			run.base.home == 0
			and run.opened.get(Home.STOCK) == {"water": 3}
			and not run.base.parts[Home.GATE].opened
		),
		"Continue restores claim, shutter and locker"
	)
	await _visit(Vector3(-10, 0, -45), door)
	_plans()
	_pack_tap(p.NAVIGATE)
	await _frames(3)
	_check(run.marker == Vector2(-17, -45), "Pin the claimed house from outdoors")
	_check(game._focused == Home.GATE, "Exterior shutter reachable")
	_tap(game.hud.center("use"))
	_pack_tap(p.MANAGE)
	await _frames(3)
	_check(not _solid(here + Vector3.UP, door + Vector3.RIGHT), "Open from outside")
	await _visit(here, door)
	_plans()
	_pack_tap(p.HOUSE)
	_pack_tap(p.ALL)
	_pack_tap(p.CLOSE)
	await _frames(2)
	_plans()
	_pack_tap(p.NAVIGATE)
	_pack_tap(p.REMOVE)
	_pack_tap(p.REMOVE)
	_check(
		run.base.home == -1 and not run.opened.has(Home.STOCK) and run.bag.water == 3,
		"Empty and release a house without losing supplies"
	)


func _more_checks() -> void:
	var run = game.run
	var b = game.builder
	var site := SITE + Vector3.RIGHT * 3
	await _visit(site + Vector3.BACK * 3 + Vector3.UP * .05, site)
	run.bag = {"wood": 6, "chest": 1}
	await _build("deck")
	var tile := Home.key("deck", site)
	if not b.active.has(tile):
		return
	_check(
		is_equal_approx(run.base.parts[tile].at.y, run.base.parts[Home.key("deck", SITE)].at.y),
		"Adjacent foundations share height"
	)
	await _visit(site + Vector3.UP * .1, site + Vector3.LEFT + Vector3.UP)
	b.begin("window")
	_check(
		not b.confirm(game.walker) and b.reason == "Slot occupied",
		"Adjacent floor cannot duplicate the shared fence"
	)
	b.cancel()
	await _visit(site + Vector3.BACK * 2.1 + Vector3.UP * .11, site)
	game.camp.begin("chest", 0)
	var chest: String = game.camp.confirm(game.walker)
	_check(
		chest != "" and b.manage(tile, "remove") != "",
		"Cannot leave a chest floating by removing its foundation"
	)
	if chest != "":
		run.pack_up(chest)
		game.camp.sync(game.walker.position, true)
	var position: Vector3 = run.garage.cars[0].pos
	b.candidate = Home.plan("deck", Vector3(171, 0, -249))
	_check(b._foundation(b.candidate.at) == "Find dry land", "Lake cannot support a foundation")
	_check(
		b._foundation(Vector3(501, 0, 0)) == "District edge",
		"Block construction outside the district"
	)
	_check(
		b._foundation(Vector3(18, 0, -78)) == "Leave room around buildings",
		"Keep existing buildings and entrances accessible"
	)
	_check(
		b._foundation(Vector3(18, 0, 24)) == "Find flatter terrain", "Reject steep building sites"
	)
	_check(
		b._blocked(position + Vector3.UP, 0, Vector3.ONE),
		"Vehicle hull obstructs the placement query"
	)
	_check(run.save(), "Write the construction snapshot")
	var data := Survivor._read(Survivor.PATH)
	var invalid := data.duplicate(true)
	invalid.parts[tile].hp = -1
	_check(not Home.valid(invalid), "Reject impossible structure health")
	invalid = data.duplicate(true)
	invalid.parts.erase(Home.key("deck", SITE))
	_check(not Home.valid(invalid), "Reject floating edges")
	invalid = data.duplicate(true)
	invalid.home = 1
	_check(not Home.valid(invalid), "Reject orphaned claims")
	run.save()
	var f := FileAccess.open(Survivor.PATH, FileAccess.WRITE)
	f.store_var(invalid)
	f.close()
	var loaded := Survivor.new()
	_check(
		loaded.restore() and loaded.base.parts.size() == data.parts.size(),
		"Recover a corrupt homestead from backup"
	)
	data.version = 6
	data.erase("home")
	data.erase("parts")
	data.cars[0].fuel = 13.25
	data.opened[Garage.cargo_key(0)] = {"stone": 3}
	data.camps["built1/chest"] = ["chest", Vector3(9, 0, 15), 0.0, 0.0]
	data.opened["built1/chest"] = {"wood": 2}
	data.serial = 1
	f = FileAccess.open(Survivor.PATH, FileAccess.WRITE)
	f.store_var(data)
	f.close()
	_check(
		(
			loaded.restore()
			and loaded.base.parts.is_empty()
			and loaded.base.home == -1
			and loaded.garage.cars[0].fuel == 13.25
			and loaded.opened[Garage.cargo_key(0)] == {"stone": 3}
			and loaded.opened["built1/chest"] == {"wood": 2}
			and loaded.camps.size() == 1
		),
		"Migrate a 0.5.0 save with cargo, fuel and camp storage"
	)


func _all_doors() -> void:
	game._command("start")
	var run = game.run
	var builder = game.builder
	var count := 0
	# Isolate the actual entrance and lot rotation from active encounters.
	for route in game.infected.routes:
		run.wounds[route[0]] = Survivor.RESILIENCE
	for i in Home.Atlas.LOTS.size():
		var at := Home.center(i)
		if Home.inside(at) < 0 or Home.Relief.flooded(at):
			continue
		var gate := Home.gate(i)
		var direction: Vector3 = (gate.at - at).normalized()
		var inside := at + direction * 3 + Vector3.UP * .05
		var eye: Vector3 = gate.at + Vector3.UP * 1.5
		await _visit(inside, eye)
		game._snapshot()
		run.bag = {"wood": 2}
		var error: String = builder.claim(false)
		if error == "":
			error = builder.manage(Home.GATE, "toggle")
		await _frames(2)
		var closed := _solid(eye - direction, eye + direction)
		if error == "":
			error = builder.manage(Home.GATE, "toggle")
		await _frames(2)
		if not closed or _solid(eye - direction, eye + direction) or error != "":
			_check(false, "House shutter at %s   %s" % [at, error])
			return
		builder.manage(Home.GATE, "remove")
		count += 1
	_check(
		count == 28,
		"Claim, close, reopen and release every dry residential lot in all orientations"
	)


# Synthetic full-capacity site isolates batching and streaming from terrain
# selection. Touch placement and actual terrain are exercised above.
func _batch_checks() -> void:
	game._show("pause")
	var plot := Survivor.new()
	plot.bag = {"wood": 1000}
	var b = game.builder
	var origin := Vector3(240, 9, 240)
	for i in 8:
		for j in 8:
			var at := origin + Vector3(3 * i, 0, 3 * j)
			plot.base.install(plot, Home.plan("deck", at))
			plot.base.install(plot, Home.plan("wall", at + Vector3.BACK * 1.5))
			plot.base.install(plot, Home.plan("roof", at + Vector3.UP * Home.RISE))
	var wood: int = plot.bag.wood
	_check(
		(
			plot.base.parts.size() == Home.LIMIT
			and not plot.base.install(plot, Home.plan("deck", Vector3(90, 0, 90)))
			and plot.bag.wood == wood
		),
		"Limit refuses extra pieces without consuming supplies"
	)
	_check(plot.save(), "Validate a full 192-piece save")
	b.reset(plot)
	b.sync(origin)
	await _frames(3)
	var count := 0
	for group in b.batches.groups.values():
		count += group.node.multimesh.instance_count
	_check(
		count == Home.LIMIT and b.batches.groups.size() == 3 and b.active.size() == count,
		"192 colliders use three instanced mesh groups on one repeated plot"
	)
	b.sync(Vector3.ZERO)
	await _frames(3)
	_check(
		b.active.is_empty() and b.batches.groups.is_empty(),
		"Unloading the last pieces releases their draw groups"
	)
	b.sync(origin)
	await _frames(3)
	_check(
		b.active.size() == Home.LIMIT and b.batches.groups.size() == 3,
		"Streaming back restores the same instance counts"
	)


func _run() -> void:
	game = MAIN.instantiate()
	root.add_child(game)
	game._command("start")
	await _frames(7)
	await _plot()
	await _house()
	await _more_checks()
	await _all_doors()
	await _batch_checks()
	game.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	print("Homestead checks complete: ", failures, " failed")
	quit(1 if failures else 0)
