## One local encounter. The district advances movement, sound and animation
## together on the physics clock so menus freeze the entire encounter.
extends CharacterBody3D

enum State { PATROL, INVESTIGATE, CHASE, SWING, RECOVER, STAGGER }

const Walker = preload("res://player/walker.gd")
const MODEL = preload("res://art/infected.glb")
const ALERT = preload("res://audio/field/call.ogg")
const GROWL = preload("res://audio/field/snarl.ogg")
const GASP = preload("res://audio/field/gasp.ogg")
const SHOVE = preload("res://audio/field/push.ogg")
const HIT = preload("res://audio/field/thud.ogg")
const OUTFITS := [
	[Color("855036"), Color("364349")],
	[Color("51685c"), Color("3c3531")],
	[Color("a39a81"), Color("304458")],
	[Color("4a6676"), Color("534836")],
	[Color("814244"), Color("343437")],
]
const HAIR := [Color("332b28"), Color("151719"), Color("675e4d"), Color("764b35")]
const EYES := Vector3.UP * 1.38
const REACH := 1.21
const WINDUP := .74
const MEMORY := 5.5

static var _fabric := ShaderMaterial.new()
var state := State.PATROL
var runner := false
var _model: Node3D = MODEL.instantiate()
var _mesh: MeshInstance3D = _model.get_node("Zombie/Skeleton3D/Zombie_Cylinder")
var _animation: AnimationPlayer = _model.get_node("AnimationPlayer")
var _voice := AudioStreamPlayer3D.new()
var _impact := AudioStreamPlayer3D.new()
var _home := Vector3.ZERO
var _end := Vector3.ZERO
var _destination := Vector3.ZERO
var _memory := 0.0
var _timer := 0.0
var _sense_delay := 0.0
var _sound_delay := 0.0
var _animation_time := 0.0
var _push := Vector3.ZERO
var _detour := Vector3.ZERO
var _detour_time := 0.0


func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = .33
	capsule.height = 1.73
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = capsule.height * .5
	add_child(shape)
	floor_snap_length = .34
	add_child(_model)
	_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in [&"ZombieIdle", &"ZombieWalk", &"ZombieRun"]:
		_animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if not _fabric.shader:
		_fabric.shader = preload("res://world/infected.gdshader")
	_mesh.material_override = _fabric
	for source in [_voice, _impact]:
		source.position.y = 1.35
		source.max_distance = 27
		source.unit_size = 4
		source.max_db = 0
		add_child(source)


func activate(index: int, start: Vector3, finish: Vector3, fast: bool) -> void:
	_home = start
	_end = finish
	_destination = finish
	position = start + Vector3.UP * .04
	rotation.y = atan2(finish.x - start.x, finish.z - start.z)
	velocity = Vector3.ZERO
	runner = fast
	state = State.PATROL
	_timer = fmod(index * 1.31, 3.0)
	_memory = 0
	_detour_time = 0
	_sense_delay = .025 * (index % 5)
	_sound_delay = 0
	_animation_time = 0
	_model.scale = Vector3.ONE * (.216 + .005 * (index % 4))
	_model.rotation.x = 0
	var outfit: Array = OUTFITS[index % OUTFITS.size()]
	_mesh.set_instance_shader_parameter("shirt", outfit[0])
	_mesh.set_instance_shader_parameter("trousers", outfit[1])
	_mesh.set_instance_shader_parameter("hair", HAIR[index % HAIR.size()])
	_animation.play(&"ZombieIdle", 0)
	_animation.seek(fmod(index * 1.7, 5), true)
	collision_layer = 2
	collision_mask = 3
	show()


func retire() -> void:
	hide()
	collision_layer = 0
	collision_mask = 0
	_voice.stop()
	_impact.stop()
	_animation.stop()


func pause_audio(paused: bool) -> void:
	_voice.stream_paused = paused
	_impact.stream_paused = paused


func _say(clip: AudioStream) -> void:
	_voice.stream = clip
	_voice.pitch_scale = randf_range(.83, 1.04)
	_voice.play()
	_sound_delay = 3.8


func _impact_sound(clip: AudioStream) -> void:
	_impact.stream = clip
	_impact.pitch_scale = randf_range(.9, 1.06)
	_impact.play()


func hear(point: Vector3, radius: float) -> void:
	if state not in [State.PATROL, State.INVESTIGATE]:
		return
	if position.distance_squared_to(point) > radius * radius or not _in_territory(point):
		return
	if state == State.PATROL and _sound_delay <= 0:
		_say(GASP)
	state = State.INVESTIGATE
	_destination = point
	_timer = 0
	_memory = MEMORY


func _in_territory(point: Vector3) -> bool:
	var outside_stop := Vector2(point.x, point.z).length_squared() > 32 * 32
	return outside_stop and point.distance_squared_to(_home) < 30 * 30


func _clear(from: Vector3, to: Vector3, walker: Walker) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, [walker.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func exposed(walker: Walker) -> bool:
	var chest := walker.position + Vector3.UP * (.78 if walker.crouched else 1.24)
	return _clear(position + EYES, chest, walker)


func _sees(walker: Walker, daylight: float, offset: Vector3) -> bool:
	if not _in_territory(walker.position):
		return false
	var reach := lerpf(10, 18, daylight)
	if walker.crouched:
		reach *= .5
	if walker.torch.visible:
		reach += 5
	if state == State.CHASE:
		reach = maxf(reach, 21)
	if offset.length_squared() > reach * reach:
		return false
	if offset.length_squared() > 2.3 * 2.3 and basis.z.dot(offset.normalized()) < .34:
		return false
	return exposed(walker)


func _sense(walker: Walker, daylight: float, offset: Vector3) -> void:
	if _sees(walker, daylight, offset):
		if _sound_delay <= 0:
			_say(ALERT)
		state = State.CHASE
		_destination = walker.position
		_memory = MEMORY
		_timer = 0
		if offset.length() <= REACH:
			rotation.y = atan2(offset.x, offset.z)
			_say(GROWL)
			state = State.SWING
			_timer = WINDUP
	elif state == State.CHASE:
		state = State.INVESTIGATE
	elif state == State.INVESTIGATE and _memory <= 0:
		state = State.PATROL
		_destination = _home
		_timer = 0


func shove(origin: Vector3) -> void:
	state = State.STAGGER
	_timer = 1.12
	_push = (position - origin).slide(Vector3.UP).normalized()
	_destination = origin
	_detour_time = 0
	_say(GASP)
	_impact_sound(SHOVE)


# Check again at the downstroke. The player can sidestep, retreat or break
# contact behind a parked vehicle while the arms are still rising.
func _resolve(walker: Walker, offset: Vector3) -> bool:
	state = State.RECOVER
	_timer = 1.23
	if offset.length() > REACH + .19 or basis.z.dot(offset.normalized()) < .48:
		return false
	if not _in_territory(walker.position) or not exposed(walker):
		return false
	_impact_sound(HIT)
	return true


func _steer(direction: Vector3, walker: Walker) -> Vector3:
	if _detour_time > 0:
		return _detour
	if not is_on_wall():
		return direction
	var origin := position + Vector3.UP * .82
	for angle in [.91, -.91, 1.63, -1.63]:
		var side := direction.rotated(Vector3.UP, angle)
		if _clear(origin, origin + side * 1.45, walker):
			_detour = side
			_detour_time = .56
			return side
	return direction


func _travel(walker: Walker, delta: float) -> Vector3:
	if state == State.STAGGER:
		return _push * maxf(0, _timer - .75) * 21
	if state in [State.SWING, State.RECOVER] or _timer > 0:
		return Vector3.ZERO
	var offset := (_destination - position).slide(Vector3.UP)
	if offset.length_squared() < .42 * .42:
		if state == State.PATROL:
			_destination = _end if _destination == _home else _home
			_timer = 2.4
		return Vector3.ZERO
	var direction := _steer(offset.normalized(), walker)
	rotation.y = rotate_toward(rotation.y, atan2(direction.x, direction.z), delta * 4.6)
	var speed := .61 if state == State.PATROL else 1.03
	if state == State.CHASE:
		speed = 3.32 if runner else 1.59
	return direction * speed * maxf(0, basis.z.dot(direction))


func _animate(delta: float, distant: bool) -> void:
	_animation_time += delta
	if distant and _animation_time < .1:
		return
	var clip := &"ZombieIdle"
	var rate := .92
	if state in [State.SWING, State.RECOVER]:
		clip = &"ZombieAttack"
		rate = 1.55
	elif state != State.STAGGER:
		var speed := Vector2(velocity.x, velocity.z).length()
		if speed > .12:
			clip = &"ZombieRun" if speed > 2 else &"ZombieWalk"
			rate = 1.0 if speed > 2 else clampf(speed / .76, .69, 1.97)
	if _animation.current_animation != clip:
		_animation.play(clip, .14)
	_animation.speed_scale = rate
	_animation.advance(_animation_time)
	_animation_time = 0
	var tilt := -.28 if state == State.STAGGER and _timer > .83 else 0.0
	_model.rotation.x = move_toward(_model.rotation.x, tilt, delta * 2.4)


func tick(delta: float, walker: Walker, daylight: float) -> bool:
	_timer -= delta
	_memory -= delta
	_sound_delay -= delta
	_sense_delay -= delta
	_detour_time -= delta
	var offset := walker.position - position
	var hit := false
	if state == State.SWING:
		if _timer <= 0:
			hit = _resolve(walker, offset)
	elif state in [State.RECOVER, State.STAGGER]:
		if _timer <= 0:
			state = State.INVESTIGATE
			_memory = MEMORY
			_sense_delay = 0
	elif _sense_delay <= 0:
		_sense_delay = .1 if offset.length_squared() < 100 else .24
		_sense(walker, daylight, offset)
	var travel := _travel(walker, delta)
	velocity = Vector3(travel.x, 0 if is_on_floor() else velocity.y - 16 * delta, travel.z)
	move_and_slide()
	_animate(delta, offset.length_squared() > 24 * 24)
	return hit
