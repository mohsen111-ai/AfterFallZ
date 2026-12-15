extends CharacterBody3D

signal step

const SPAWN := Vector3(0, .05, 14.5)
var camera := Camera3D.new()
var move_stick := Vector2.ZERO
var jump_requested := false
var sensitivity := 1.0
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
	camera.position.y = 1.63
	camera.fov = 68
	camera.near = .05
	camera.far = 290
	reset()


func reset() -> void:
	position = SPAWN
	rotation.y = -.31
	camera.rotation.x = 0
	_step_distance = 0
	stop()


func stop() -> void:
	velocity = Vector3.ZERO
	move_stick = Vector2.ZERO
	jump_requested = false


func look(relative: Vector2) -> void:
	rotate_y(-relative.x * .003 * sensitivity)
	camera.rotation.x = clampf(camera.rotation.x - relative.y * .003 * sensitivity, -1.42, 1.42)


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
	move_and_slide()
	if is_on_floor():
		_step_distance += get_position_delta().length()
		if _step_distance > (2.0 if sprint else 1.65):
			_step_distance = 0
			step.emit()
	if position.y < -4:
		reset()
