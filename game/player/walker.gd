extends CharacterBody3D

signal step(foot: Vector3)

const EYE := Vector3(0, 1.63, 0)
const SPAWN := Vector3(0, .05, 14.5)
var camera := Camera3D.new()
var move_stick := Vector2.ZERO
var jump_requested := false
var sensitivity := 1.0
var pitch_scale := .80
var _previous := Vector3.ZERO
var _step_distance := 0.0


func _ready() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = .34
	shape.height = 1.8
	var body := CollisionShape3D.new()
	body.shape = shape
	body.position.y = shape.height * .5
	add_child(body)
	add_child(camera)
	camera.top_level = true
	camera.fov = 68
	camera.near = .05
	camera.far = 290
	reset()


func reset() -> void:
	position = SPAWN
	rotation.y = -.31
	camera.rotation = Vector3(0, rotation.y, 0)
	_step_distance = 0
	stop()


func stop() -> void:
	_previous = global_position
	camera.global_position = _previous + EYE
	velocity = Vector3.ZERO
	move_stick = Vector2.ZERO
	jump_requested = false


func look(relative: Vector2, touch := false) -> void:
	# The viewport already maps drag distances to logical pixels. Apply each
	# delta once and keep rotation independent of physics and frame rate.
	var radians := (.0038 if touch else .003) * sensitivity
	rotate_y(-relative.x * radians)
	camera.rotation.y = rotation.y
	var pitch := relative.y * radians * (pitch_scale if touch else 1.0)
	camera.rotation.x = clampf(camera.rotation.x - pitch, -1.42, 1.42)


func _process(_delta: float) -> void:
	# Only interpolate translation. Swipes, including direction reversals,
	# are visible immediately, without a trailing camera after finger release.
	camera.global_position = (
		_previous.lerp(global_position, Engine.get_physics_interpolation_fraction()) + EYE
	)


func _physics_process(delta: float) -> void:
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	)
	var sprint := Input.is_key_pressed(KEY_SHIFT) or move_stick.length() > .9
	var axis := (keys + move_stick).limit_length()
	var wish := basis * Vector3(axis.x, 0, axis.y) * (6.2 if sprint else 3.8)
	velocity.x = move_toward(velocity.x, wish.x, delta * 29)
	velocity.z = move_toward(velocity.z, wish.z, delta * 29)
	if is_on_floor():
		velocity.y = 5.3 if jump_requested else 0.0
	else:
		velocity.y -= delta * 16.0
	jump_requested = false
	_previous = global_position
	var grounded := is_on_floor()
	move_and_slide()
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
	var eye := global_position + EYE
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
		if part.has_meta("cache"):
			return str(body.get_parent().get_meta("lot")) + str(part.get_meta("cache"))
	return ""
