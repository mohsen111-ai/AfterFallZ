extends CharacterBody3D

signal step(foot: Vector3)
signal splash(strong: bool)

const Relief = preload("res://world/relief.gd")
const FLOAT_DEPTH := 1.22
const EYE := Vector3(0, 1.63, 0)
const SPAWN := Vector3(0, .05, 14.5)
var torch := SpotLight3D.new()
var body := CollisionShape3D.new()
var crouched := false
var running := false
var wading := false
var swimming := false
var camera := Camera3D.new()
var move_stick := Vector2.ZERO
var jump_requested := false
var sensitivity := 1.0
var pitch_scale := .80
var _eye := EYE
var _sway := 0.0
var _side := 1.0
var _splash_delay := 0.0
var _previous := Vector3.ZERO
var _step_distance := 0.0


func _ready() -> void:
	collision_mask = 3
	var shape := CapsuleShape3D.new()
	shape.radius = .34
	shape.height = 1.8

	body.shape = shape
	body.position.y = shape.height * .5
	add_child(body)
	add_child(camera)
	camera.top_level = true
	camera.fov = 68
	camera.near = .05
	camera.far = 290
	camera.add_child(torch)
	torch.position = Vector3(.15, -.13, -.09)
	torch.spot_range = 24
	torch.spot_angle = 31
	torch.spot_attenuation = 1.81
	torch.light_energy = 5.45
	torch.light_color = Color("ffedd2")
	torch.shadow_bias = .031
	torch.shadow_normal_bias = .55
	# A low-energy flood around the narrower reflector. It shares the
	# main switch but never creates a second shadow pass.
	var spill := SpotLight3D.new()
	spill.spot_angle = 52.
	spill.spot_range = 7.
	spill.light_color = Color("becbdc")
	spill.light_energy = .92
	torch.add_child(spill)
	torch.shadow_enabled = false
	torch.visible = false
	floor_snap_length = .34
	floor_max_angle = .86
	reset()


func reset() -> void:
	running = false
	wading = false
	swimming = false
	_sway = 0.0
	_splash_delay = 0.0
	torch.visible = false
	set_crouch(false)
	_eye = EYE
	position = SPAWN
	rotation.y = -.31
	camera.rotation = Vector3(0, rotation.y, 0)
	_step_distance = 0
	stop()


func set_crouch(low: bool) -> void:
	if low and Relief.water_depth(position) > .67:
		return
	crouched = low
	body.shape.height = 1.13 if low else 1.8
	body.position.y = body.shape.height * .5


func stop() -> void:
	_previous = global_position
	camera.global_position = _previous + _eye
	velocity = Vector3.ZERO
	move_stick = Vector2.ZERO
	jump_requested = false


# A legacy save may have been made in the footprint of the new bus,
# ambulance or trees. Keep the old spot when the capsule still fits.
func settle_legacy_position() -> void:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body.shape
	query.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	var origin := global_position
	for radius in [0.0, .8, 1.6, 2.5, 4.0, 6.0, 8.0]:
		for i in 1 if radius == 0 else 12:
			var candidate: Vector3 = (
				origin + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12.0) * radius
			)
			var point := Vector2(candidate.x, candidate.z)
			if radius > 0:
				if maxf(absf(point.x), absf(point.y)) > 499.5:
					continue
				candidate.y = maxf(0, Relief.height(point)) + .03
			query.transform = Transform3D(Basis.IDENTITY, candidate + Vector3.UP * .98)
			if space.intersect_shape(query, 1).is_empty():
				global_position = candidate
				_previous = candidate
				camera.global_position = candidate + _eye
				return
	reset()


func look(relative: Vector2, touch := false) -> void:
	# The viewport already maps drag distances to logical pixels. Apply each
	# delta once and keep rotation independent of physics and frame rate.
	var radians := (.0038 if touch else .003) * sensitivity
	rotate_y(-relative.x * radians)
	camera.rotation.y = rotation.y
	var pitch := relative.y * radians * (pitch_scale if touch else 1.0)
	camera.rotation.x = clampf(camera.rotation.x - pitch, -1.42, 1.42)


func _process(_delta: float) -> void:
	_sway = fmod(_sway + _delta * (3.9 if velocity.length() > 1.0 else 2.35), TAU)
	var lift := sin(_sway) * .034 if swimming else 0.0
	_eye.y = move_toward(_eye.y, .98 if crouched else EYE.y + lift, 4.5 * _delta)
	# Only interpolate translation. Swipes, including direction reversals,
	# are visible immediately, without a trailing camera after finger release.
	camera.global_position = (
		_previous.lerp(global_position, Engine.get_physics_interpolation_fraction()) + _eye
	)


func _physics_process(delta: float) -> void:
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	)
	var depth := Relief.water_depth(position)
	_splash_delay = maxf(0, _splash_delay - delta)
	if depth > .67 and crouched:
		set_crouch(false)
	var was_swimming := swimming
	swimming = depth >= 1.13 or (swimming and depth > .98)
	var entered := depth > .035 and not wading and not was_swimming
	wading = not swimming and depth > .035
	if entered and _splash_delay <= 0:
		_disturb(true)
	var sprint := (Input.is_key_pressed(KEY_SHIFT) or move_stick.length() > .9) and not crouched
	var speed := 2.08 if crouched else (6.2 if sprint else 3.8)
	var wet := smoothstep(.02, 1.0, depth)
	speed = lerpf(speed, 2.58, wet)
	var axis := (keys + move_stick).limit_length()
	var wish := basis * Vector3(axis.x, 0, axis.y) * speed
	var acceleration := lerpf(29, 6.4, wet)
	velocity.x = move_toward(velocity.x, wish.x, delta * acceleration)
	velocity.z = move_toward(velocity.z, wish.z, delta * acceleration)
	floor_snap_length = 0 if swimming else .34
	if swimming:
		# Keep the view above the waves without snapping to the lake bed.
		velocity.y = clampf((depth - FLOAT_DEPTH) * 8, -1.3, 3.0)
	elif is_on_floor():
		var jump := jump_requested and not crouched and depth < .76
		velocity.y = 5.3 if jump else 0.0
	else:
		velocity.y -= delta * 16.0
	jump_requested = false
	_previous = global_position
	var grounded := is_on_floor()
	move_and_slide()
	running = sprint and not swimming and Vector2(velocity.x, velocity.z).length() > 4.4
	if swimming or (grounded and is_on_floor()):
		var travel := get_position_delta()
		_step_distance += Vector2(travel.x, travel.z).length()
		var stride := 1.79 if swimming else (1.16 if wading else (1.9 if sprint else 1.42))
		if _step_distance >= stride:
			_step_distance = 0
			if swimming or depth > .39:
				_disturb(false)
			else:
				if wading:
					_relief_ring()
				step.emit(global_position)
	else:
		_step_distance = 0.0
	if position.y < -4:
		reset()


func _disturb(landing: bool) -> void:
	_step_distance = 0
	_relief_ring()
	_splash_delay = .27
	splash.emit(landing)


func _relief_ring() -> void:
	_side *= -1
	var arm := .37 if swimming else .18
	var reach := .68 if swimming else .24
	Relief.disturb(global_position + basis.x * _side * arm - basis.z * reach)


# Try the reticle first. A second, lower ray lets a thumb user approach a
# waist-high crate without needing to tilt straight down. Both obey walls.
func search_target() -> String:
	var space := get_world_3d().direct_space_state
	var eye := global_position + _eye
	var forward: Vector3 = -camera.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(eye, eye + forward * 2.85, 5, [get_rid()])
	for angle in [0.0, .46, .9]:
		if angle > 0 and camera.rotation.x > .27:
			break
		query.to = eye + forward.rotated(camera.global_basis.x, -angle) * 2.85
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var body: CollisionObject3D = hit.collider
		var owner_id := body.shape_find_owner(hit.shape)
		if body.has_meta("sources"):
			var sources: Dictionary = body.get_meta("sources")
			if sources.has(owner_id):
				return sources[owner_id]
		var part: Object = body.shape_owner_get_owner(owner_id)
		if part.has_meta("field"):
			var key: String = part.get_meta("field")
			# Floors should not take focus from props when looking ahead.
			if angle > 0 and body.has_meta("floor_tile"):
				continue
			return key
		if part.has_meta("fabric"):
			return "gsofa" + str(body.get_parent().get_meta("lot")) + "cloth"
		if part.has_meta("cache"):
			return str(body.get_parent().get_meta("lot")) + str(part.get_meta("cache"))
	return ""
