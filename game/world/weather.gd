## World time is saved in game hours. Light and weather ease between samples.
extends Node3D

const Relief = preload("res://world/relief.gd")
const Atlas = preload("res://world/atlas.gd")
const FORECAST := ["Clear", "Cloudy", "Rain", "Fog", "Clear", "Cloudy", "Clear", "Fog", "Rain"]
const RAIN_SHADER = preload("res://world/rain.gdshader")
var view_range := 148.0
var daylight := 1.0
var rain := 0.0
var forecast := "Clear"
var _sun: DirectionalLight3D
var _env: Environment
var _sky: ShaderMaterial
var _rain := MultiMeshInstance3D.new()
var _lamps: Array[OmniLight3D] = []
var _bounce := OmniLight3D.new()
var _skylight := OmniLight3D.new()
var _update := 0.0


func setup(environment: Environment, sun: DirectionalLight3D) -> void:
	_env = environment
	_sun = sun
	_sky = _env.sky.sky_material
	_precipitation()
	for light in [_bounce, _skylight]:
		light.visible = false
		light.omni_range = 5.6
		light.omni_attenuation = 1.45
		light.shadow_enabled = false
		add_child(light)
	_bounce.light_color = Color("ffcf8e")
	_skylight.light_color = Color("b0d6fa")
	for p in [Vector3(11.7, 3.8, -5), Vector3(6.8, 3.2, -35.8), Vector3(9, 4, -23)]:
		var lamp := OmniLight3D.new()
		lamp.position = p
		lamp.omni_range = 9
		lamp.light_color = Color("ffbb70")
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 42
		lamp.visible = false
		add_child(lamp)
		_lamps.append(lamp)
	refresh(17, 1.0, false)


func tick(
	delta: float,
	hours: float,
	eye: Vector3,
	indoors: bool,
	brightness: float,
	power: bool,
	gate: Dictionary = {}
) -> void:
	_update -= delta
	if _update <= 0:
		_update = .16
		refresh(hours, brightness, power)
		_room_light(eye, gate)
	_rain.position = eye
	_rain.visible = rain > .05 and not indoors


# Only the closest building borrows these lights. The entrance catches
# warm light from the road, the side opening catches cool skylight.
func _room_light(eye: Vector3, gate: Dictionary = {}) -> void:
	var shutter := Vector2(1000, 1000)
	if not gate.is_empty() and not gate.opened and gate.hp > 0:
		shutter = Vector2(gate.at.x, gate.at.z)
	Relief.house().set_shader_parameter("shutter", shutter)
	_bounce.visible = false
	_skylight.visible = false
	for lot in Atlas.LOTS:
		if lot[3] == 6:
			continue
		var center := Vector3(lot[0], eye.y, lot[1])
		var d := center.distance_squared_to(eye)
		if d > 100:
			continue
		var orientation := Basis(Vector3.UP, lot[2] * PI / 2)
		# Reuse a single pair of lights on the occupied storey. Cellars
		# have only the player's beam and a little indirect skylight.
		if eye.y < .1:
			return
		var level := clampi(floori(eye.y / 3.2), 0, 2)
		center.y = level * 3.2
		var scale := (.15 + daylight * .85) * (1 - smoothstep(49, 100, d))
		_bounce.position = center + orientation * Vector3(.26, 2.03, 3.64)
		_skylight.position = center + orientation * Vector3(-4.1, 2.21, 2.13)
		_bounce.light_energy = scale * 4.31
		_skylight.light_energy = scale * 3.42
		var threshold := center + orientation.z * 5.
		_bounce.visible = shutter.distance_to(Vector2(threshold.x, threshold.z)) > .1 or level > 0
		_skylight.visible = true
		return


func refresh(hours: float, brightness: float, power: bool) -> void:
	# 04:00 to 20:00 daylight, with a blue-hour transition at both ends.
	var hour := fposmod(hours, 24)
	var phase := (
		PI * (hour - 4) / 16.0
		if hour >= 4 and hour < 20
		else PI + PI * fposmod(hour - 20, 24) / 8.0
	)
	var altitude := sin(phase)
	var sun_dir := Vector3(-cos(phase), altitude * .82, -.37).normalized()
	daylight = smoothstep(-.14, .17, altitude)
	var slot := (hours - 17 + 1.0) / 2.6
	var index := floori(slot)
	var a: String = FORECAST[posmod(index - 1, FORECAST.size())]
	var b: String = FORECAST[posmod(index, FORECAST.size())]
	var t := smoothstep(0, .14, slot - index)
	forecast = b if t > .5 else a
	rain = lerpf(float(a == "Rain"), float(b == "Rain"), t)
	Relief.surfaces("wet", rain)
	get_parent().landscape.foliage.set_shader_parameter("gust", 1. + rain * .88)
	Relief.road().set_shader_parameter("rain", rain)
	Relief.road().set_shader_parameter("day", daylight)
	var fog := lerpf(float(a == "Fog"), float(b == "Fog"), t)
	var cloud := lerpf(float(a != "Clear"), float(b != "Clear"), t)
	var warm := (1.0 - smoothstep(.045, .84, absf(altitude))) * (1.0 - cloud * .82)
	_sky.set_shader_parameter("sun_direction", sun_dir)
	_sky.set_shader_parameter("daylight", daylight)
	_sky.set_shader_parameter("cloud_cover", cloud)
	_sky.set_shader_parameter("warmth", warm)
	_sky.set_shader_parameter("shift", fposmod(hours, 128) * .5)
	_env.ambient_light_color = Color("889fce").lerp(
		Color("b4c7df").lerp(Color("bed0df"), cloud), daylight
	)
	_env.ambient_light_energy = lerpf(.48, .54 + cloud * .13, daylight) * brightness
	_env.background_energy_multiplier = brightness
	_env.fog_light_color = Color("435879").lerp(
		Color("8ea8b4").lerp(Color("efbc8f"), warm * .64), daylight
	)
	var hills := Relief.ranges()
	hills.set_shader_parameter("haze", _env.fog_light_color)
	hills.set_shader_parameter("sun_direction", sun_dir)
	hills.set_shader_parameter("daylight", daylight)
	hills.set_shader_parameter("warmth", warm)
	hills.set_shader_parameter("mist", maxf(fog, cloud * .26 + rain * .43))
	_env.fog_depth_begin = lerpf(12, 2, fog)
	_env.fog_depth_end = lerpf(view_range, 66, fog) - rain * 34
	_env.fog_sky_affect = .08 + .46 * fog
	_env.tonemap_exposure = brightness
	var direction := sun_dir if altitude > 0 else -sun_dir
	direction.y = maxf(.21, direction.y)
	_sun.look_at(-direction, Vector3.UP)
	_sun.light_energy = (
		lerpf(.29, 2.52, daylight)
		* (1 - cloud * .58)
		* (1 - .86 * (1 - smoothstep(0, .16, absf(altitude))))
	)
	_sun.light_color = Color("81acfb").lerp(Color("fff3d7").lerp(Color("ffac64"), warm), daylight)
	Relief.house().set_shader_parameter("sun", sun_dir)
	Relief.house().set_shader_parameter(
		"sunlight", daylight * (1. - cloud * .87) * smoothstep(.0, .21, altitude)
	)
	_sun.shadow_opacity = (.31 + .53 * daylight) * (1 - cloud * .4)
	for lamp in _lamps:
		lamp.visible = power and daylight < .8
		lamp.light_energy = (1 - daylight) * 3.8


func clear_precipitation() -> void:
	_bounce.visible = false
	_skylight.visible = false
	_rain.visible = false


func _precipitation() -> void:
	var palette := ShaderMaterial.new()
	palette.shader = RAIN_SHADER
	var streak := QuadMesh.new()
	streak.size = Vector2(.019, .37)
	streak.material = palette
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = streak
	batch.instance_count = 440
	var rand := RandomNumberGenerator.new()
	rand.seed = 1681
	for i in batch.instance_count:
		var p := Vector3(rand.randf_range(-9, 9), rand.randf_range(-4, 4), rand.randf_range(-9, 9))
		batch.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rand.randf_range(0, TAU)), p))
	_rain.multimesh = batch
	_rain.custom_aabb = AABB(Vector3(-10, -5, -10), Vector3(20, 10, 20))
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.visible = false
	add_child(_rain)
