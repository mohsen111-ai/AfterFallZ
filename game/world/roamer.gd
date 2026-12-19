## One local encounter. The district advances movement, sound and animation
## together on the physics clock so menus freeze the entire encounter.
extends CharacterBody3D

enum State { PATROL, INVESTIGATE, CHASE, SWING, RECOVER, STAGGER, DOWN }

const Walker = preload("res://player/walker.gd")
const MODEL = preload("res://art/infected.glb")
const ALERT = preload("res://audio/field/call.ogg")
const GROWL = preload("res://audio/field/snarl.ogg")
const GASP = preload("res://audio/field/gasp.ogg")
const SHOVE = preload("res://audio/field/push.ogg")
const HIT = preload("res://audio/field/thud.ogg")
const OUTFITS := [
	[Color("bf582c"), Color("364349")],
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
var anchor := Vector3.ZERO
var door := Vector3.INF
var _call_timer := 0.0
var _search_turn := 0.0
var _stun := 0.0
var _model: Node3D = MODEL.instantiate()
var _mesh: MeshInstance3D = _model.get_node("Zombie/Skeleton3D/Zombie_Cylinder")
var _bones: Skeleton3D = _model.get_node("Zombie/Skeleton3D")
var _head := _bones.find_bone("Head")
var _spine := _bones.find_bone("Spine2")
var _gesture_time := 0.0
var _resting: Array[Transform3D] = []
var _ground := Basis.IDENTITY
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
var _idle_rate := 1.0
var _lean := 0.0
var _animation_time := 0.0
var _push := Vector3.ZERO
var _detour := Vector3.ZERO
var _detour_time := 0.0


func _ready() -> void:
	_rest_pose()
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
		_fabric.set_shader_parameter("features", preload("res://art/hollow.svg"))
		_fabric.set_shader_parameter("grain", preload("res://world/relief.gd").grain())
	_mesh.material_override = _fabric
	for source in [_voice, _impact]:
		source.position.y = 1.35
		source.max_distance = 27
		source.unit_size = 4
		source.max_db = 0
		add_child(source)


func activate(index: int, start: Vector3, finish: Vector3, fast: bool) -> void:
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_home = start
	_end = finish
	_destination = finish
	position = start + Vector3.UP * .04
	rotation.y = atan2(finish.x - start.x, finish.z - start.z)
	velocity = Vector3.ZERO
	runner = fast
	_call_timer = 0
	_search_turn = 0
	_stun = 0
	_model.position = Vector3.ZERO
	_model.rotation = Vector3.ZERO
	pause_audio(false)
	state = State.PATROL
	_timer = fmod(index * 1.31, 3.0)
	_memory = 0
	_detour_time = 0
	_sense_delay = .025 * (index % 5)
	_sound_delay = 0
	_animation_time = 0
	_model.scale = Vector3.ONE * (.216 + .005 * (index % 4))
	_idle_rate = .82 + .045 * (index % 6)
	_lean = .12 if index % 2 else -.12
	var outfit: Array = OUTFITS[index % OUTFITS.size()]
	_gesture_time = index * 1.39
	_mesh.set_instance_shader_parameter("outfit", float(index % 3))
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


func call_ready() -> bool:
	if _call_timer > 0:
		return false
	_call_timer = 7
	return true


func hear(point: Vector3, radius: float) -> void:
	if state not in [State.PATROL, State.INVESTIGATE]:
		return
	if position.distance_squared_to(point) > radius * radius or not _in_territory(point):
		return
	# Walls muffle a noise. Query only actors already within audible range.
	if position.distance_squared_to(point) > radius * radius * .25:
		var query := PhysicsRayQueryParameters3D.create(position + EYES, point + Vector3.UP * .4, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit and hit.collider is StaticBody3D and hit.position.distance_to(point) > .65:
			return
	_search_turn = 0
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


# Fold the arms from the rig's bind pose and relax the legs. The local
# X axis of the imported skeleton points forward. Cache once per pooled body.
func _rest_pose() -> void:
	var angles := {
		"LeftArm": -.94,
		"LeftForeArm": -.25,
		"RightArm": .47,
		"RightForeArm": -.39,
		"LeftUpLeg": .18,
		"RightUpLeg": -.09
	}
	for i in _bones.get_bone_count():
		var pose := _bones.get_bone_rest(i)
		var key := _bones.get_bone_name(i)
		if _bones.get_bone_parent(i) == -1:
			# The authored idle clip turns the bind pose to face +Z.
			pose.basis = Basis(Vector3.BACK, PI * .5) * pose.basis
		if angles.has(key):
			var axis := _bones.get_bone_global_rest(i).basis.inverse() * Vector3.RIGHT
			pose.basis *= Basis(axis.normalized(), angles[key])
		_resting.append(pose)


func _fall(delta: float) -> void:
	if _timer <= 0:
		return
	var blend := minf(1, delta * 2 / _timer)
	_timer = maxf(0, _timer - delta)
	for i in _resting.size():
		_bones.set_bone_pose(i, _bones.get_bone_pose(i).interpolate_with(_resting[i], blend))
	var t := smoothstep(0, 1, 1 - _timer / .69)
	var pitch := Basis(Vector3.RIGHT, -t * PI * .5)
	_model.basis = (Basis.IDENTITY.slerp(_ground, t) * pitch).scaled(_model.scale)
	_model.position.y = .143 * t - .17 * sin(t * PI)


func struck(origin: Vector3, down: bool) -> void:
	_destination = origin
	_detour_time = 0
	_push = (position - origin).slide(Vector3.UP).normalized()
	_impact_sound(HIT)
	if down:
		state = State.DOWN
		var up := basis.inverse() * get_floor_normal() if is_on_floor() else Vector3.UP
		_ground = Basis(Quaternion(Vector3.UP, up.normalized()))
		_timer = .69
		_voice.stop()
		collision_layer = 0
		collision_mask = 0
		velocity = Vector3.ZERO
	else:
		state = State.STAGGER
		_timer = .33
		_stun = _timer
		_say(GASP)


func shove(origin: Vector3) -> void:
	state = State.STAGGER
	_timer = 1.12
	_stun = _timer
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
		if _stun < 1:
			return _push * maxf(0, _timer - .19) * 11
		return _push * maxf(0, _timer - .75) * 21
	if state in [State.SWING, State.RECOVER] or _timer > 0:
		return Vector3.ZERO
	var next := _destination
	if door.is_finite():
		# Route an indoor patrol through the open door when investigating
		# an exterior noise, and through it again on the way back.
		var normal := (door - anchor).normalized()
		var here := (position - door).dot(normal)
		var there := (_destination - door).dot(normal)
		if here * there < 0 and position.distance_squared_to(door) > .45:
			next = door
	var offset := (next - position).slide(Vector3.UP)
	if offset.length_squared() < .42 * .42:
		if state == State.INVESTIGATE:
			_search_turn += delta
			rotation.y += delta * 1.9 * cos(_search_turn * 1.85)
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


func _animate(delta: float, interval: float) -> void:
	_animation_time += delta
	if _animation_time < interval:
		return
	var clip := &"ZombieIdle"
	var rate := _idle_rate
	if state in [State.SWING, State.RECOVER]:
		clip = &"ZombieAttack"
		rate = 1.55
	elif state != State.STAGGER and velocity.length_squared() > .01:
		# Match the walk cycle to progress along the ground, even against an obstacle.
		var travel := get_real_velocity()
		var speed := Vector2(travel.x, travel.z).length()
		if speed > .12:
			clip = &"ZombieRun" if speed > 2 else &"ZombieWalk"
			rate = 1.0 if speed > 2 else clampf(speed / .76, .69, 1.97)
	if _animation.current_animation != clip:
		_animation.play(clip, .14)
	_animation.speed_scale = rate
	# Both bones have rotation tracks on all four clips. Sample a fresh
	# authored pose before layering each gesture, including during blends.
	_animation.advance(_animation_time)
	_gesture_time += _animation_time
	var recoil := 0.0
	if state == State.STAGGER and _stun > 0:
		recoil = sin(PI * clampf(_timer / _stun, 0, 1))
	if interval == 0.0:
		var scan := .38 if state == State.INVESTIGATE else (.12 if state == State.PATROL else .022)
		var turn := scan * sin(_gesture_time * 2.15)
		var nod := .069 * sin(_gesture_time * 3.4) - .32 * recoil
		var tilt := _lean * (.73 + .59 * cos(_gesture_time * 1.3) + 1.96 * recoil)
		_bones.set_bone_pose_rotation(
			_head,
			_bones.get_bone_pose_rotation(_head) * Quaternion.from_euler(Vector3(nod, turn, tilt))
		)
		_bones.set_bone_pose_rotation(
			_spine,
			(
				_bones.get_bone_pose_rotation(_spine)
				* Quaternion.from_euler(
					Vector3(.053 + .05 * cos(_gesture_time * 2.8), turn * .29, -tilt * .38)
				)
			)
		)
	var lean := _lean * recoil
	if state == State.INVESTIGATE and _search_turn > 0:
		lean = .037 * sin(_search_turn * 1.85)
	_model.rotation.x = move_toward(_model.rotation.x, -.28 * recoil, _animation_time * 2.8)
	_model.rotation.z = move_toward(_model.rotation.z, lean, _animation_time * 1.6)
	_animation_time = 0


func tick(delta: float, walker: Walker, daylight: float) -> bool:
	if state == State.DOWN:
		_fall(delta)
		return false
	var range_sq := position.distance_squared_to(walker.position)
	# Distant patrols can be behind the camera yet still submit the whole
	# animated mesh to the sun pass. Drop it inside the existing fade zone.
	if range_sq > 39 * 39 and _mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif range_sq < 36 * 36 and _mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if range_sq > 36 * 36 and state == State.PATROL:
		# Outside perception range, idle in place at a reduced animation rate.
		velocity = Vector3.ZERO
		_animate(delta, .2)
		return false
	_call_timer -= delta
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
	_animate(delta, .1 if range_sq > 24 * 24 else 0.0)
	return hit
