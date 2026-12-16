## A physics-clock action track parented to the camera. No input, animation
## or delay advances while gameplay is paused. The view never moves on hit.
extends Node3D

signal notice(text: String)

const Infected = preload("res://world/infected.gd")
const Walker = preload("res://player/walker.gd")
const ARM = preload("res://art/sleeve.glb")
const DURATION := .64
const CONTACT := .23
const LURE_DELAY := 6.0
const LURE_RANGE := 16.0

var recovery := 0.0
var feedback := 0.0
var lure_delay := 0.0
var ringing := 0.0
var lure_point := Vector3.ZERO
var _requested := false
var _pending := false
var _arm: Node3D = ARM.instantiate()
var _clip: AnimationPlayer = _arm.get_node("AnimationPlayer")
var _mesh: MeshInstance3D = _arm.get_node("HumanArmature/Skeleton3D/BaseHuman")
var _clang := AudioStreamPlayer3D.new()
var _swish := AudioStreamPlayer.new()


func _ready() -> void:
	add_child(_arm)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://player/sleeve.gdshader")
	_mesh.material_override = cloth
	_clip.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_clip.play(&"Man_Punch")
	add_child(_clang)
	_clang.top_level = true
	_clang.max_distance = 28
	_clang.unit_size = 9
	_clang.stream = _cue(true)
	add_child(_swish)
	_swish.stream = _cue(false)
	reset()


func reset() -> void:
	recovery = 0
	feedback = 0
	lure_delay = 0
	ringing = 0
	_requested = false
	_pending = false
	_arm.hide()
	_swish.stop()
	_clang.stop()


func pause_audio(paused: bool) -> void:
	_clang.stream_paused = paused
	_swish.stream_paused = paused


func strike(gloved: bool) -> void:
	if recovery > 0 or _requested:
		return
	recovery = DURATION
	_pending = true
	_mesh.set_instance_shader_parameter("gloved", gloved)
	_pose(0)
	_arm.show()
	_swish.pitch_scale = randf_range(.91, 1.06)
	_swish.play()


func distract() -> void:
	if lure_delay <= 0 and recovery <= 0:
		_requested = true


func _place_sound(walker: Walker, group: Infected) -> void:
	_requested = false
	var origin := walker.camera.global_position
	var end := origin - walker.camera.global_basis.z * LURE_RANGE
	var ray := PhysicsRayQueryParameters3D.create(origin, end, 1, [walker.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		notice.emit("Aim at a surface within 16 m")
		return
	lure_point = hit.position + hit.normal * .08
	_clang.global_position = lure_point
	_clang.play()
	group.noise(lure_point, 19)
	lure_delay = LURE_DELAY
	ringing = 1.25


func tick(delta: float, walker: Walker, group: Infected) -> void:
	feedback = maxf(0, feedback - delta)
	lure_delay = maxf(0, lure_delay - delta)
	ringing = maxf(0, ringing - delta)
	if _requested:
		_place_sound(walker, group)
	if recovery <= 0:
		return
	recovery = maxf(0, recovery - delta)
	var elapsed := DURATION - recovery
	if _pending and elapsed >= CONTACT:
		_pending = false
		var before := group.run.gloves
		if not walker.swimming and group.strike(walker.position):
			feedback = .18
			if before == 1:
				notice.emit("Gloves worn out    /    Bare hands")
	if recovery <= 0:
		_arm.hide()
	else:
		_pose(elapsed)


func _pose(elapsed: float) -> void:
	var extend := smoothstep(.04, CONTACT, elapsed)
	var withdraw := smoothstep(.29, .59, elapsed)
	var lift := extend * (1 - withdraw)
	var tilt := Basis(Vector3.RIGHT, .895) * Basis(Vector3.UP, .15)
	_arm.basis = tilt * Basis(Vector3.UP, PI).scaled(Vector3.ONE * .115)
	_arm.position = (
		Vector3(.041 - .048 * lift, -.33 + .313 * lift, -.186) - tilt * Vector3(0, .386, -.275)
	)
	# Contact occurs at source frame 12 of 22. Sample the original arm
	# rig directly, retiming the recovery independently of the windup.
	var frame := lerpf(4, 12, minf(1, elapsed / CONTACT))
	if elapsed > CONTACT:
		frame = lerpf(12, 22, (elapsed - CONTACT) / (DURATION - CONTACT))
	_clip.seek(_clip.current_animation_length * frame / 22, true)


# Original short, mono cues. Three decaying resonances for a loose can
# skipping across a surface, or filtered cloth noise for a missed swing.
static func _cue(metal: bool) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.mix_rate = 22050
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var count := 15200 if metal else 6800
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 233
	var filtered := 0.0
	for i in count:
		var t := float(i) / clip.mix_rate
		var noise := rng.randf_range(-1, 1)
		var level := 0.0
		if metal:
			for bounce in 3:
				var age: float = t - [0.0, .166, .267][bounce]
				if age >= 0:
					var ring := sin(TAU * age * 1185) + .43 * sin(TAU * age * 1873)
					level += (
						(.29 * ring * exp(-18 * age) + .28 * noise * exp(-77 * age)) / (1 + bounce)
					)
		else:
			filtered = lerpf(filtered, noise, .14)
			level = filtered * .38 * exp(-270 * (t - .158) ** 2)
		data.encode_s16(i * 2, roundi(clampf(level, -1, 1) * 32767))
	clip.data = data
	return clip
