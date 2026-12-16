## The route origin identifies a patrol across saves and pool reuse.
extends Node3D

const Roamer = preload("res://world/roamer.gd")
const Walker = preload("res://player/walker.gd")
const Atlas = preload("res://world/atlas.gd")
const Relief = preload("res://world/relief.gd")
const Survivor = preload("res://player/survivor.gd")
const WOODS := [
	Vector2(-59, -45),
	Vector2(56, 29),
	Vector2(-94, 110),
	Vector2(135, -151),
	Vector2(225, 106),
	Vector2(-221, 131),
	Vector2(65, -266),
	Vector2(-395, -178)
]
const LIMIT := 6
const COOLDOWN := 1.35
const ROUTES := [
	[Vector3(-2.6, 0, -57), Vector3(-3.1, 0, -49), false],
	[Vector3(2.1, 0, -87), Vector3(2.8, 0, -74), false],
	[Vector3(-12, 0, -99), Vector3(-26, 0, -99), false],
	[Vector3(19, 0, -97), Vector3(31, 0, -97), false],
	[Vector3(-2, 0, -139), Vector3(-2, 0, -121), true],
	[Vector3(1, 0, 82), Vector3(2, 0, 67), false],
	[Vector3(300, 0, -95), Vector3(302, 0, -82), true],
	[Vector3(284, 0, -98), Vector3(275, 0, -98), false],
	[Vector3(-302, 0, 184), Vector3(-302, 0, 169), false],
	[Vector3(-294, 0, 176), Vector3(-282, 0, 176), false],
	[Vector3(-300, 0, -345), Vector3(-298, 0, -330), true],
	[Vector3(302, 0, 403), Vector3(298, 0, 417), false],
	[Vector3(-2, 0, -352), Vector3(3, 0, -367), false],
	[Vector3(-303, 0, 398), Vector3(-318, 0, 398), false],
	[Vector3(1, 0, 403), Vector3(1, 0, 419), false],
]

var routes := ROUTES.duplicate()
var run: Survivor
var searching := false
var active: Dictionary[int, Roamer] = {}
var target: Roamer
var closest_threat: Roamer
var unsafe_to_rest := false
var cooldown := 0.0
var _pool: Array[Roamer] = []
var _refresh := 0.0


func _init() -> void:
	for lot in Atlas.LOTS:
		if not Atlas.GUARDED.has("%d,%d" % [lot[0], lot[1]]):
			continue
		var center := Vector3(lot[0], 0, lot[1])
		var facing := Vector3.BACK.rotated(Vector3.UP, lot[2] * PI / 2)
		routes.append([center - facing * 2.5, center + facing * 3.3, false, center + facing * 5])
	for clearing in WOODS:
		var end: Vector2 = clearing + Vector2(4, 3)
		routes.append(
			[
				Vector3(clearing.x, Relief.height(clearing), clearing.y),
				Vector3(end.x, Relief.height(end), end.y),
				false
			]
		)


func reset() -> void:
	searching = false
	for actor in active.values():
		actor.retire()
		_pool.append(actor)
	active.clear()
	target = null
	closest_threat = null
	unsafe_to_rest = false
	cooldown = 0
	_refresh = 0


func pause_audio(paused: bool) -> void:
	for actor in active.values():
		actor.pause_audio(paused)


func _release(id: int) -> void:
	var actor := active[id]
	actor.retire()
	_pool.append(actor)
	active.erase(id)


func _populate(player: Vector3) -> void:
	for id in active.keys():
		var actor := active[id]
		var range_limit := 27 if actor.state == Roamer.State.DOWN else 74
		if actor.position.distance_squared_to(player) > range_limit * range_limit:
			_release(id)
	for id in routes.size():
		var route: Array = routes[id]
		var start: Vector3 = route[0]
		var distance := start.distance_squared_to(player)
		if active.has(id) or distance > 54 * 54 or run.wounds.get(start, 0) >= Survivor.RESILIENCE:
			continue
		if active.size() == LIMIT:
			# Keep nearby fights stable. A distant street patrol may give up
			# its slot to an approaching interior, even in the busy town.
			var farthest := -1
			var threshold := maxf(24 * 24, distance + 14 * 14)
			for other in active:
				var range_sq := active[other].position.distance_squared_to(player)
				if range_sq > threshold:
					farthest = other
					threshold = range_sq
			if farthest < 0:
				continue
			_release(farthest)
		var finish: Vector3 = route[1]
		if distance < 6 * 6 and distance < finish.distance_squared_to(player):
			start = finish
			finish = route[0]
		var actor: Roamer
		if _pool.is_empty():
			actor = Roamer.new()
			add_child(actor)
		else:
			actor = _pool.pop_back()
		actor.activate(id, start, finish, route[2])
		actor.door = route[3] if route.size() > 3 else Vector3.INF
		actor.anchor = route[0]
		active[id] = actor


func noise(point: Vector3, radius: float) -> void:
	for actor in active.values():
		actor.hear(point, radius)


# Called only after this frame's aim and line of sight have been checked.
func strike(player: Vector3) -> bool:
	noise(player, 11 if target else 5)
	if not target:
		return false
	var points := 2 if run.gloves > 0 else 1
	var damage := mini(Survivor.RESILIENCE, run.wounds.get(target.anchor, 0) + points)
	run.wounds[target.anchor] = damage
	run.gloves = maxi(0, run.gloves - 1)
	target.struck(player, damage == Survivor.RESILIENCE)
	if closest_threat == target:
		closest_threat = null
	target = null
	return true


# Drive emits once when an active capsule enters the moving chassis.
func vehicle_contact(actor: Roamer, origin: Vector3, speed: float) -> void:
	if actor.state == Roamer.State.DOWN:
		return
	if speed < 3:
		actor.shove(origin)
		return
	var points := Survivor.RESILIENCE if speed >= 7 else 3
	var damage := mini(Survivor.RESILIENCE, run.wounds.get(actor.anchor, 0) + points)
	run.wounds[actor.anchor] = damage
	actor.struck(origin, damage == Survivor.RESILIENCE)


func shove(player: Vector3) -> void:
	if target == null or cooldown > 0:
		return
	target.shove(player)
	cooldown = COOLDOWN
	target = null
	noise(player, 13)


func tick(delta: float, walker: Walker, daylight: float) -> bool:
	_refresh -= delta
	if _refresh <= 0:
		_populate(walker.position)
		_refresh = .32
	cooldown = maxf(0, cooldown - delta)
	target = null
	closest_threat = null
	unsafe_to_rest = false
	searching = false
	var hit := false
	var nearest := INF
	var best := 0.0
	var forward := -walker.camera.global_basis.z
	for id in active:
		var actor := active[id]
		var previous := actor.state
		if actor.tick(delta, walker, daylight):
			hit = true
		var offset: Vector3 = actor.position - walker.position
		var distance := offset.length_squared()
		if actor.state == Roamer.State.DOWN:
			continue
		if actor.state == Roamer.State.INVESTIGATE and distance < 18 * 18:
			searching = true
		var pursuing := actor.state in [Roamer.State.CHASE, Roamer.State.SWING]
		if (
			pursuing
			and previous in [Roamer.State.PATROL, Roamer.State.INVESTIGATE]
			and actor.call_ready()
		):
			# Others investigate the caller, never the player's hidden position.
			noise(actor.position, 21)
		if (
			pursuing
			or (distance < 16 and actor.state in [Roamer.State.STAGGER, Roamer.State.RECOVER])
		):
			unsafe_to_rest = true
		if pursuing and distance < nearest:
			nearest = distance
			closest_threat = actor
		if distance > 2.1 * 2.1 or actor.state == Roamer.State.STAGGER:
			continue
		var offset_to_chest := actor.position + Vector3.UP * 1.27 - walker.camera.global_position
		var alignment := forward.dot(offset_to_chest.normalized())
		if alignment > .76 and alignment > best and actor.exposed(walker):
			target = actor
			best = alignment
	return hit
