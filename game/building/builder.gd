## Placement queries use the live collision world, including the vehicle fleet,
## camp furniture and active patrols. Recheck at confirmation before spending.
extends Node3D

signal floors_changed(parts: Dictionary)

const Batches = preload("res://building/batches.gd")
const Home = preload("res://building/homestead.gd")
const Timber = preload("res://building/timber.gd")
const Atlas = preload("res://world/atlas.gd")
const Relief = preload("res://world/relief.gd")
const Walker = preload("res://player/walker.gd")
const Survivor = preload("res://player/survivor.gd")
const HALF := Home.STEP * .5
var batches := Batches.new()
var run: Survivor
var active: Dictionary = {}
var selection := ""
var reason := ""
var candidate: Dictionary = {}
var _last := Vector2i(999, 999)
var _ghost := MeshInstance3D.new()
var _paint := StandardMaterial3D.new()
var _bounds := BoxShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()
var _pressure := 0.0


func _ready() -> void:
	add_child(batches)
	_query.shape = _bounds
	_query.collision_mask = 7
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost.material_override = _paint
	add_child(_ghost)
	cancel()


func reset(profile: Survivor) -> void:
	cancel()
	for id in active:
		batches.erase(id, active[id])
		active[id].free()
	active.clear()
	_last = Vector2i(999, 999)
	_pressure = 0
	run = profile
	floors_changed.emit(run.base.parts)


func _near(point: Vector3) -> bool:
	var distance := (_last - Atlas.cell_at(point)).abs()
	return maxi(distance.x, distance.y) <= 1


func refresh(id: String) -> void:
	if active.has(id):
		batches.erase(id, active[id])
		active[id].free()
		active.erase(id)
	if run.base.parts.has(id) and _near(run.base.parts[id].at):
		var body := Timber.build(run.base.parts[id], id)
		active[id] = body
		add_child(body)
		batches.insert(id, body, Timber.model(run.base.parts[id]))


func sync(at: Vector3) -> void:
	var cell := Atlas.cell_at(at)
	if cell == _last:
		return
	_last = cell
	for id in active.keys():
		if not _near(active[id].position):
			refresh(id)
	for id in run.base.parts:
		if not active.has(id) and _near(run.base.parts[id].at):
			refresh(id)


func begin(kind: String) -> void:
	selection = kind
	_ghost.mesh = Timber.model(Home.plan(kind, Vector3.ZERO))
	_ghost.show()


func cancel() -> void:
	candidate = {}
	selection = ""
	reason = ""
	_ghost.hide()


func _blocked(at: Vector3, yaw: float, size: Vector3, ignore: Array[RID] = []) -> bool:
	_bounds.size = size
	_query.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	_query.exclude = ignore
	return not get_world_3d().direct_space_state.intersect_shape(_query, 1).is_empty()


func aim(walker: Walker) -> void:
	var foot := walker.position
	var reach := 2.85 if selection == "deck" else 1.78
	if selection != "deck":
		reach -= clampf(-walker.camera.rotation.x, .0, 1.2)
	var target := foot - walker.basis.z * reach
	var tile := target.snapped(Vector3(Home.STEP, 1, Home.STEP))
	tile.y = Relief.height(Vector2(tile.x, tile.z)) + .09
	candidate = Home.plan(selection, tile)
	reason = _foundation(tile) if selection == "deck" else _snap(target)
	if reason == "":
		reason = _validate(walker)
	_ghost.position = candidate.at
	_ghost.rotation.y = candidate.yaw
	_paint.albedo_color = Color("70e4b3a8") if reason == "" else Color("fc684897")


func _foundation(tile: Vector3) -> String:
	if maxf(absf(tile.x), absf(tile.z)) > 498:
		return "District edge"
	if run.base.parts.has(Home.key("deck", tile)):
		return "Already built here"
	var center := Vector2(tile.x, tile.z)
	if Atlas.road_distance(center) < 6.85 or Atlas.STOP.grow(HALF).has_point(center):
		return "Keep roads and the station clear"
	for lot in Atlas.LOTS:
		var d := (center - Vector2(lot[0], lot[1])).abs()
		if maxf(d.x, d.y) < 7.6:
			return "Leave room around buildings"
	return _level(tile, center)


func _level(tile: Vector3, center: Vector2) -> String:
	var low := INF
	var high := -INF
	for dx in [-HALF, 0, HALF]:
		for dz in [-HALF, 0, HALF]:
			var p := center + Vector2(dx, dz)
			var y := Relief.height(p)
			if y < Relief.WATER + .05 or Relief.flooded(Vector3(p.x, y, p.y)):
				return "Find dry land"
			low = minf(y, low)
			high = maxf(y, high)
	var y := high + .09
	for side in Home.SIDES:
		var id := Home.key("deck", tile + side * Home.STEP)
		if run.base.parts.has(id):
			y = run.base.parts[id].at.y
	candidate.at.y = y
	if y < high + .025 or y - low > .26:
		return "Find flatter terrain"
	for side in Home.SIDES:
		var adjacent := Home.key("deck", tile + side * Home.STEP)
		if run.base.parts.has(adjacent) and not is_equal_approx(y, run.base.parts[adjacent].at.y):
			return "Different floor heights"
	return ""


func _snap(target: Vector3) -> String:
	var nearest := 2.05 * 2.05
	var found := false
	for id in active:
		var part: Dictionary = run.base.parts[id]
		if part.kind != "deck" or part.at.distance_squared_to(target) > 16:
			continue
		if selection == "roof":
			var dist: float = part.at.distance_squared_to(target)
			if dist < nearest:
				found = true
				nearest = dist
				candidate.at = part.at + Vector3.UP * Home.RISE
			continue
		for side in Home.SIDES:
			var point: Vector3 = part.at + side * HALF
			var dist := point.distance_squared_to(target)
			if dist < nearest:
				found = true
				nearest = dist
				candidate.at = point
				candidate.yaw = 0.0 if side.x == 0 else PI / 2
	if not found:
		return "Aim at a foundation"
	if selection == "roof" and not run.base.supported(candidate.at):
		return "Add a wall or door first"
	return ""


func _validate(walker: Walker) -> String:
	var at: Vector3 = candidate.at
	var id := Home.key(selection, at)
	if run.base.parts.has(id):
		return "Slot occupied"
	if run.base.parts.size() - int(run.base.home >= 0) >= Home.LIMIT:
		return "Building limit reached"
	if not Home.can_pay(run, selection):
		return "Gather materials"
	if walker.swimming or walker.position.distance_squared_to(at) > 23:
		return "Move closer on land"
	var eye := walker.camera.global_position
	var aim_at := at + Vector3.UP * (1.1 if Home.edge(selection) else .11)
	var ray := PhysicsRayQueryParameters3D.create(eye, aim_at, 1, [walker.get_rid()])
	if get_world_3d().direct_space_state.intersect_ray(ray):
		return "Path blocked"
	return _volume(at)


func _volume(at: Vector3) -> String:
	var size := Vector3(2.75, 2.32, .32)
	var offset := 1.22
	if selection == "deck":
		offset = 1.24
		size = Vector3(2.69, 2.48, 2.69)
	elif selection == "roof":
		size = Vector3(2.72, .27, 2.72)
		offset = .03
	elif selection == "fence":
		size.y = 1.18
		offset = .62
	if _blocked(at + Vector3.UP * offset, candidate.yaw, size):
		return "Space occupied"
	return ""


func confirm(walker: Walker) -> bool:
	if selection == "":
		return false
	aim(walker)
	if reason != "" or not run.base.install(run, candidate):
		return false
	refresh(Home.key(selection, candidate.at))
	if selection == "deck":
		floors_changed.emit(run.base.parts)
	cancel()
	return true


func claim(unsafe: bool) -> String:
	var base := run.base
	var error := base.claim_error(run.position, run.wounds, unsafe)
	if error:
		return error
	var lot := Home.inside(run.position)
	var gate := Home.gate(lot)
	if _blocked(gate.at + Vector3.UP * 1.1, gate.yaw, Vector3(1.84, 2.12, .29)):
		return "Clear the doorway first"
	if not base.install(run, gate):
		return "Need 2 wood"
	base.home = lot
	run.opened[Home.STOCK] = {}
	refresh(Home.GATE)
	return ""


func manage(id: String, action: String) -> String:
	var base := run.base
	if not active.has(id):
		return "Out of range"
	var part: Dictionary = base.parts[id]
	var error := ""
	if action == "toggle" or (action == "repair" and part.hp == 0):
		if action == "toggle" and (part.kind not in ["door", "gate"] or part.hp == 0):
			return "Repair the breach first"
		if part.opened or part.hp == 0:
			var ignore: Array[RID] = [active[id].get_rid()]
			for child in active[id].get_children():
				if child is StaticBody3D:
					ignore.append(child.get_rid())
			if _blocked(part.at + Vector3.UP * 1.1, part.yaw, Vector3(1.72, 2.11, .39), ignore):
				return "Step clear of the opening"
	match action:
		"toggle":
			part.opened = not part.opened
		"upgrade":
			error = base.upgrade(run, id)
		"repair":
			error = base.repair(run, id)
		"remove":
			if id == Home.GATE:
				if not run.opened[Home.STOCK].is_empty():
					return "Empty the house locker first"
				run.opened.erase(Home.STOCK)
				base.home = -1
				base.parts.erase(id)
			else:
				error = base.dismantle(run, id, run.camps)
		_:
			return "Unknown action"
	if error == "":
		refresh(id)
		if part.kind == "deck":
			floors_changed.emit(base.parts)
	return error


# Only inspect contacts of alerted patrols. No district-wide scans or rays.
func pressure(delta: float, actors: Dictionary) -> String:
	if active.is_empty():
		return ""
	_pressure -= delta
	if _pressure > 0:
		return ""
	_pressure = 1.1
	var damaged := ""
	var breach := ""
	var hits := {}
	for actor in actors.values():
		if (
			actor.state not in [actor.State.CHASE, actor.State.INVESTIGATE]
			or not actor.is_on_wall()
		):
			continue
		for i in actor.get_slide_collision_count():
			var body: Object = actor.get_slide_collision(i).get_collider()
			if not is_instance_valid(body) or not body.has_meta("piece"):
				continue
			var id: String = body.get_meta("piece")
			if not active.has(id):
				continue
			var piece: Dictionary = run.base.parts[id]
			if Home.edge(piece.kind) and not piece.opened and piece.hp > 0:
				hits[id] = hits.get(id, 0) + 25
				break
	for id in hits:
		var part: Dictionary = run.base.parts[id]
		part.hp = maxi(0, part.hp - hits[id])
		damaged = Home.NAMES[part.kind] + " under attack"
		if part.hp == 0:
			refresh(id)
			breach = Home.NAMES[part.kind] + " breached"
	return breach if breach else damaged


func floor_at(point: Vector3, roof := false) -> bool:
	if active.is_empty():
		return false
	var tile := point.snapped(Vector3(Home.STEP, 1, Home.STEP))
	var id := Home.key("roof" if roof else "deck", tile)
	return (
		active.has(id)
		and (
			point.y < active[id].position.y if roof else absf(point.y - active[id].position.y) < .25
		)
	)
