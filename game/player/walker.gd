extends CharacterBody3D

signal step(foot: Vector3)

const Relief = preload("res://world/relief.gd")
const EYE := Vector3(0, 1.63, 0)
const SPAWN := Vector3(0, .05, 14.5)
var torch := SpotLight3D.new()
var body := CollisionShape3D.new()
var stamina := 100.0
var crouched := false
var running := false
var wading := false
var camera := Camera3D.new()
var move_stick := Vector2.ZERO
var jump_requested := false
var sensitivity := 1.0
var pitch_scale := .80
var _spent := false
var _eye := EYE
var _previous := Vector3.ZERO
var _step_distance := 0.0


func _ready() -> void:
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
	torch.spot_angle = 29
	torch.spot_attenuation = 1.25
	torch.light_energy = 5.1
	torch.light_color = Color("ffe7be")
	torch.shadow_enabled = false
	torch.visible = false
	floor_snap_length = .34
	floor_max_angle = .86
	reset()


func reset() -> void:
	stamina = 100
	_spent = false
	running = false
	torch.visible = false
	set_crouch(false)
	_eye = EYE
	position = SPAWN
	rotation.y = -.31
	camera.rotation = Vector3(0, rotation.y, 0)
	_step_distance = 0
	stop()


func set_crouch(low: bool) -> void:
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
				stop()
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
	_eye.y = move_toward(_eye.y, .98 if crouched else EYE.y, 4.5 * _delta)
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
	if stamina > 28:
		_spent = false
	wading = position.y < -.49
	var sprint := (
		(Input.is_key_pressed(KEY_SHIFT) or move_stick.length() > .9)
		and not (_spent or crouched or wading)
	)
	var speed := 2.08 if crouched or wading else (6.2 if sprint else 3.8)
	var axis := (keys + move_stick).limit_length()
	var wish := basis * Vector3(axis.x, 0, axis.y) * speed
	velocity.x = move_toward(velocity.x, wish.x, delta * 29)
	velocity.z = move_toward(velocity.z, wish.z, delta * 29)
	if is_on_floor():
		var jump := jump_requested and not crouched and stamina >= 8
		velocity.y = 5.3 if jump else 0.0
		if jump:
			stamina -= 8
	else:
		velocity.y -= delta * 16.0
	jump_requested = false
	_previous = global_position
	var grounded := is_on_floor()
	move_and_slide()
	running = sprint and Vector2(velocity.x, velocity.z).length() > 4.4
	stamina = clampf(stamina + delta * (-4.5 if running else 6.25), 0, 100)
	if stamina < .1:
		_spent = true
	if grounded and is_on_floor():
		var travel := get_position_delta()
		_step_distance += Vector2(travel.x, travel.z).length()
		var stride := 1.9 if sprint else 1.42
		if _step_distance >= stride:
			_step_distance -= stride
			step.emit(global_position)
	else:
		_step_distance = 0.0
	if position.y < -4:
		reset()


# Try the reticle first. A second, lower ray lets a thumb user approach a
# waist-high crate without needing to tilt straight down. Both obey walls.
func search_target() -> String:
	var space := get_world_3d().direct_space_state
	var eye := global_position + _eye
	var forward: Vector3 = -camera.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(eye, eye + forward * 2.85, 1, [get_rid()])
	for angle in [0.0, .46, .9]:
		if angle > 0 and camera.rotation.x > .27:
			break
		query.to = eye + forward.rotated(camera.global_basis.x, -angle) * 2.85
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var body: CollisionObject3D = hit.collider
		var owner_id := body.shape_find_owner(hit.shape)
		var part: Object = body.shape_owner_get_owner(owner_id)
		if part.has_meta("field"):
			return part.get_meta("field")
		if part.has_meta("cache"):
			return str(body.get_parent().get_meta("lot")) + str(part.get_meta("cache"))
	return ""
