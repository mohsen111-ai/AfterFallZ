## District patrols reuse a small set of bodies. Positions are on the graded
## streets, clear of wrecks and river crossings. Each route has two endpoints.
extends Node3D

const Roamer = preload("res://world/roamer.gd")
const Walker = preload("res://player/walker.gd")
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

var active: Dictionary[int, Roamer] = {}
var target: Roamer
var closest_threat: Roamer
var unsafe_to_rest := false
var cooldown := 0.0
var _pool: Array[Roamer] = []
var _refresh := 0.0


func reset() -> void:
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


func _populate(player: Vector3) -> void:
	for id in active.keys():
		var actor := active[id]
		if actor.position.distance_squared_to(player) > 74 * 74:
			actor.retire()
			_pool.append(actor)
			active.erase(id)
	for id in ROUTES.size():
		if active.size() == LIMIT:
			break
		var start: Vector3 = ROUTES[id][0]
		if active.has(id) or start.distance_squared_to(player) > 54 * 54:
			continue
		var finish: Vector3 = ROUTES[id][1]
		# Continue may load an old save right on an encounter.
		var distance := start.distance_squared_to(player)
		if distance < 6 * 6 and distance < finish.distance_squared_to(player):
			start = finish
			finish = ROUTES[id][0]
		var actor: Roamer
		if _pool.is_empty():
			actor = Roamer.new()
			add_child(actor)
		else:
			actor = _pool.pop_back()
		actor.activate(id, start, finish, ROUTES[id][2])
		active[id] = actor


func noise(point: Vector3, radius: float) -> void:
	for actor in active.values():
		actor.hear(point, radius)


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
	var hit := false
	var nearest := INF
	var best := 0.0
	var forward := -walker.camera.global_basis.z
	for id in active:
		var actor := active[id]
		if actor.tick(delta, walker, daylight):
			hit = true
		var offset: Vector3 = actor.position - walker.position
		var distance := offset.length_squared()
		var pursuing := actor.state in [Roamer.State.CHASE, Roamer.State.SWING]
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
		var alignment := forward.dot(offset.normalized())
		if alignment > .63 and alignment > best and actor.exposed(walker):
			target = actor
			best = alignment
	return hit
