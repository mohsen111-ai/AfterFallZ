## Fixed-step driving. A single active controller moves a streamed vehicle.
extends Node3D
signal contact(actor: CharacterBody3D, origin: Vector3, velocity: float)

const Garage = preload("res://motor/garage.gd")
const Vehicles = preload("res://world/vehicles.gd")
const Walker = preload("res://player/walker.gd")
const Atlas = preload("res://world/atlas.gd")
const Relief = preload("res://world/relief.gd")

var garage: Garage
var fleet: Vehicles
var camera := Camera3D.new()
var lamp := SpotLight3D.new()
var motor := preload("res://motor/road_sound.gd").new()
var speed := 0.0
var steer := 0.0
var roll := 0.0
var rough := false
var _loose := 0.0
var gear := 1
var warning := ""
var orbit := 0.0
var elevation := 0.0
var _orbit_delay := 0.0
var _arm := 7.6
var _touching: Array[RID] = []
var _pitch := 1.0
var _anchor_y := 0.0
var _body_lean := Vector2.ZERO
var _timer := 0.0
var _hull := PhysicsShapeQueryParameters3D.new()
var _contacts := PhysicsShapeQueryParameters3D.new()
var _box := BoxShape3D.new()
var _body: StaticBody3D
var _wheels: ShaderMaterial
var _accessories: Node3D
var _follow_yaw := 0.0
var _axis: Vector4


func _ready() -> void:
	camera.fov = 61
	camera.near = .07
	camera.far = 290
	add_child(camera)
	add_child(lamp)
	lamp.light_color = Color("ffebc2")
	lamp.shadow_enabled = false
	lamp.spot_attenuation = .72
	lamp.hide()
	add_child(motor)
	_contacts.collision_mask = 2
	_contacts.shape = BoxShape3D.new()
	_hull.shape = _box
	_hull.collision_mask = 1


func reset(vehicles: Vehicles) -> void:
	fleet = vehicles
	garage = vehicles.garage
	_body = null
	_wheels = null
	_accessories = null
	motor.silence()
	lamp.hide()
	speed = 0
	warning = ""


func enter(id: int, walker: Walker) -> void:
	garage.driver = id
	var car: Dictionary = garage.cars[id]
	car.seen = true
	_body = fleet.active[id]
	_refresh_model(id)
	_axis = Vehicles.AXLES[Garage.name_of(id)]
	_box.size = Garage.PARKED[id][3] - Vector3(.12, .28, .16)
	# Cover the full parked footprint. At low speed the walker physics
	# pushes an actor away before it can enter the narrower clearance hull.
	_contacts.shape.size = _box.size + Vector3(.16, 0, .22)
	_hull.exclude = [_body.get_rid(), walker.get_rid()]
	speed = 0
	steer = 0
	_loose = 0.0
	gear = 1
	roll = 0
	orbit = 0
	elevation = 0
	_timer = 0
	_orbit_delay = 0
	_follow_yaw = car.yaw
	_arm = 7.6
	warning = ""
	walker.set_crouch(false)
	walker.torch.visible = false
	walker.wading = false
	walker.swimming = false
	walker.running = false
	walker.collision_layer = 0
	walker.position = _body.position
	walker.stop()
	_pitch = {"Doutrive": 1.11, "Shvan": .88, "Bokaroo": .95, "Conquer": 1.0}[Garage.name_of(id)]
	_touching.clear()
	_anchor_y = _body.position.y
	_body_lean = Vector2.ZERO
	camera.fov = 61
	_refresh_camera(0)
	camera.make_current()


func leave(walker: Walker) -> String:
	if absf(speed) > .45:
		return "Brake to a stop before leaving"
	var id := garage.driver
	var car: Dictionary = garage.cars[id]
	var size: Vector3 = Garage.PARKED[id][3]
	var yaw := Basis(Vector3.UP, car.yaw)
	var space := get_world_3d().direct_space_state
	var check := PhysicsShapeQueryParameters3D.new()
	check.shape = walker.body.shape
	check.collision_mask = 3
	check.exclude = [walker.get_rid()]
	var start := _body.position + Vector3.UP
	var ray := PhysicsRayQueryParameters3D.create(start, start, 1, _hull.exclude)
	var sides := [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]
	for sign_x in [-1, 1]:
		for sign_z in [-1, 1]:
			sides.append(Vector3(sign_x, 0, sign_z))
	for side in sides:
		var offset: Vector3 = side * (size * .5 + Vector3.ONE * .93)
		var foot: Vector3 = _body.position + yaw * offset
		foot.y = Vehicles.ground(foot) + .06
		if (
			maxf(absf(foot.x), absf(foot.z)) > 499
			or Relief.water_depth(foot) > .25
			or absf(foot.y - _body.position.y) > 1.0
		):
			continue
		check.transform = Transform3D(Basis.IDENTITY, foot + Vector3.UP * .97)
		ray.to = foot + Vector3.UP
		if not space.intersect_shape(check, 1).is_empty() or space.intersect_ray(ray):
			continue
		walker.collision_layer = 1
		walker.position = foot
		walker.rotation.y = car.yaw + PI
		walker.camera.rotation = Vector3(-.06, walker.rotation.y, 0)
		walker.stop()
		garage.driver = -1
		garage.lights = false
		fleet.refresh(id)
		reset(fleet)
		return ""
	return "No clear exit. Move to open ground"


func audio(playing: bool) -> void:
	if garage == null or garage.driver < 0 or not playing:
		motor.silence()
	elif garage.fault(garage.driver) != "":
		# A vehicle coasting without fuel still makes tire noise.
		motor.stop()
	elif not motor.playing:
		motor.volume_db = -22
		motor.play()


func look(delta: Vector2) -> void:
	orbit = wrapf(orbit - delta.x * .006, -PI, PI)
	elevation = clampf(elevation + delta.y * .012, -1.88, 3.2)
	_orbit_delay = 1.9


func tick(delta: float, input: Vector2, braking: bool, walker: Walker) -> void:
	var id := garage.driver
	var car: Dictionary = garage.cars[id]
	var spec: Array = Garage.SPECS[Garage.name_of(id)]
	var p := Vector2(_body.position.x, _body.position.z)
	# Wear still uses the original loose-ground boundary. Grip and tire noise
	# blend over the shoulder and across the two axles, even at highway speed.
	var road := Atlas.road_distance(p)
	var apron := p.distance_to(p.clamp(Atlas.PAD.position, Atlas.PAD.end))
	rough = road > 5.25 and apron > 0.
	var contact := smoothstep(0., 2.8, minf(road - 4.25, apron))
	_loose = move_toward(_loose, contact, delta * 1.25)
	var trail: bool = bool(car.mods & Garage.TRAIL)
	var limit := garage.top_speed(id) * (1. if trail else 1. - .09 * _loose)
	var running := garage.fault(id).is_empty()
	var pedal := input.y if running and not braking else 0.0
	var previous := speed
	var target := pedal * (limit if pedal >= 0 else 5.7)
	var slowing := braking or pedal * speed < 0 or not running
	var acceleration: float = spec[3] if pedal else (1.92 + .36 * _loose)
	if slowing:
		acceleration = 12.5
	elif pedal > 0. and speed > limit:
		# Roll off excess speed gradually without applying the brakes.
		acceleration = 1.05
	speed = move_toward(speed, target, acceleration * delta)
	# A short tap should correct a lane, a hold should turn tightly at low speed.
	var response := 5.7 if steer * input.x >= 0 else 3.45
	steer = move_toward(steer, -input.x, delta * response)
	_timer = maxf(0, _timer - delta)
	if _timer == 0:
		warning = ""
	if absf(speed) > .001:
		var turning := steer * lerpf(.64, .155, smoothstep(2, 17, absf(speed)))
		if not trail:
			turning *= 1. - .065 * _loose
		_step(id, car, delta, turning)
	var pace := absf(speed)
	if speed < 0:
		gear = 0
	elif pace > (11.4 if gear == 3 else 12.5):
		gear = 3
	elif pace > (5.35 if gear >= 2 else 6.5):
		gear = 2
	else:
		gear = 1
	motor.mix_road(delta, pace, gear, absf(pedal), _loose, _pitch)
	var pitch := clampf((speed - previous) / delta, -15, 8) * .003
	var lean := steer * smoothstep(0, 8, pace) * .054
	_body_lean = _body_lean.lerp(Vector2(pitch, lean), 1 - exp(-delta * 8))
	# Rotate only the sprung parts around axle height. The tires follow
	# the road and the fitted rack stays attached through turns and braking.
	var tilt := Basis.from_euler(Vector3(-_body_lean.x, 0, _body_lean.y))
	_wheels.set_shader_parameter("tilt", tilt)
	if _accessories:
		_accessories.transform = Transform3D(tilt, (Vector3.UP - tilt.y) * _axis.y)
	audio(true)
	walker.position = _body.position
	walker.stop()
	_wheels.set_shader_parameter("roll", roll)
	_wheels.set_shader_parameter("steer", steer * .42)
	_refresh_camera(delta)
	var rear := 1.4 if slowing else (.58 if lamp.visible else 0.0)
	_wheels.set_shader_parameter("signals", Vector2(1.5 if lamp.visible else 0.0, rear))


func _refresh_model(id: int) -> void:
	fleet.refresh(id)
	var model := _body.get_node("Vehicle")
	_wheels = model.get_meta("wheels")
	_accessories = model.get_node_or_null("Accessories")


func _step(id: int, car: Dictionary, delta: float, turn: float) -> void:
	var ds := speed * delta
	var yaw := wrapf(car.yaw + ds * tan(turn) / (_axis.z - _axis.w), -PI, PI)
	var next := _body.position + Vector3.BACK.rotated(Vector3.UP, yaw) * ds
	var pose := Vehicles.pose(id, next, yaw)
	var block := _blocked(pose)
	# A corner sweeping into a post or bank must not pin a reversing car.
	if block != "" and absf(turn) > .001:
		yaw = car.yaw
		next = _body.position + Vector3.BACK.rotated(Vector3.UP, yaw) * ds
		pose = Vehicles.pose(id, next, yaw)
		block = _blocked(pose)
	if block != "":
		if block == "solid":
			garage.impact(id, absf(speed))
			motor.bump(absf(speed))
		speed = 0
		_timer = .85
		warning = "" if block == "solid" else block
		return
	warning = ""
	_body.transform = pose
	_check_contacts(pose.origin)
	car.pos = pose.origin
	car.yaw = yaw
	roll = fmod(roll + ds / (_axis.y * (1.095 if car.mods & Garage.TRAIL else 1.0)), TAU)
	var old: int = car.mods
	garage.wear(id, absf(ds) * .001, rough)
	if old != car.mods:
		_refresh_model(id)


func _blocked(pose: Transform3D) -> String:
	var p := pose.origin
	if maxf(absf(p.x), absf(p.z)) > 496.95:
		return "District boundary"
	if pose.basis.y.y < .856 or absf(p.y - _body.position.y) > .44:
		return "Too steep"
	for end in [_axis.z, _axis.w]:
		var axle := pose * Vector3(0, 0, end)
		if Relief.water_depth(axle) > .19:
			return "Deep water"
	_hull.transform = pose.translated_local(Vector3.UP * (_box.size.y * .5 + .28))
	for hit in get_world_3d().direct_space_state.intersect_shape(_hull, 8):
		var solid: CollisionObject3D = hit.collider
		if solid.has_meta("terrain_shape"):
			var owner := solid.shape_find_owner(hit.shape)
			if solid.shape_owner_get_owner(owner) == solid.get_meta("terrain_shape"):
				continue
		return "solid"
	return ""


# The hull already has the accepted next pose. Only query actor layer 2 after
# clearing the world, so a survivor behind a wall cannot take contact damage.
func _check_contacts(origin: Vector3) -> void:
	_contacts.transform = _hull.transform
	var current: Array[RID] = []
	for hit in get_world_3d().direct_space_state.intersect_shape(_contacts, 8):
		if not hit.collider is CharacterBody3D:
			continue
		current.append(hit.rid)
		if not _touching.has(hit.rid):
			contact.emit(hit.collider, origin, absf(speed))
	_touching = current


func _refresh_camera(delta: float) -> void:
	var car: Dictionary = garage.cars[garage.driver]
	_orbit_delay = maxf(0, _orbit_delay - delta)
	if _orbit_delay <= 0 and absf(speed) > 1:
		orbit = move_toward(orbit, 0, delta * 2.7)
		elevation = move_toward(elevation, 0, delta * 3.5)
	_follow_yaw = lerp_angle(_follow_yaw, car.yaw, 1 - exp(-delta * 8))
	var front := Vector3.BACK.rotated(Vector3.UP, _follow_yaw + orbit)
	_anchor_y = lerpf(_anchor_y, _body.position.y, 1 - exp(-delta * 11))
	camera.fov = lerpf(camera.fov, 61 + 5 * smoothstep(4, 19, absf(speed)), 1 - exp(-delta * 4))
	var anchor := _body.position
	anchor.y = _anchor_y + 1.3
	var arm := -front * 7.0 + Vector3.UP * (2.7 + elevation)
	var ray := PhysicsRayQueryParameters3D.create(anchor, anchor + arm, 1, _hull.exclude)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var reach := anchor.distance_to(hit.position) - .28 if hit else arm.length()
	_arm = clampf(minf(reach, _arm + delta * 8), .18, arm.length())
	var view := anchor + arm.normalized() * _arm
	# Lift the chase camera above the roof in tight spaces.
	if _arm < 4.25:
		var raise := (1.0 - smoothstep(.5, 4.25, _arm)) * 2.1
		ray.from = view
		ray.to = view + Vector3.UP * raise
		var overhead := get_world_3d().direct_space_state.intersect_ray(ray)
		view.y += maxf(0.0, overhead.position.y - view.y - .17) if overhead else raise
	camera.position = view
	camera.look_at(anchor + front * 2.4)
	lamp.visible = garage.lights and car.parts[1] > 0
	if lamp.visible:
		lamp.position = (
			_body.position + _body.basis.z * (_box.size.z * .5 + .15) + _body.basis.y * .96
		)
		lamp.look_at(lamp.position + _body.basis.z - _body.basis.y * .12)
		lamp.spot_range = 42 if car.mods & Garage.LAMPS else 25
		lamp.spot_angle = 33 if car.mods & Garage.LAMPS else 28
		lamp.light_energy = 7 if car.mods & Garage.LAMPS else 4.5
