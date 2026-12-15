## Mercy Pass. This authored roadside stop is independent of player and UI state.
extends Node3D

const Geometry = preload("res://world/geometry.gd")
const Atlas = preload("res://world/atlas.gd")
const Landscape = preload("res://world/landscape.gd")
const SIGN_FONT = preload("res://fonts/Anton-Regular.ttf")
const SKY = preload("res://world/evening.gdshader")
const RED := Color("9f3626")
const IVORY := Color("d7ccb1")
const STEEL := Color("3c4947")
const DARK := Color("232827")
const WOOD := Color("886048")
const GLOW := Color("ffd48a")
const PANELS := [Vector3(5.5, 0, 2.8), Vector3(14, 0, -11.19), Vector3(9, 0, -23.9)]

var weather := preload("res://world/weather.gd").new()
var landscape := Landscape.new()
var sunlight := DirectionalLight3D.new()
var props := Geometry.new()
var luminous := Geometry.new()
var solids := StaticBody3D.new()
var lamps: Array[MeshInstance3D] = []
var beacon: MeshInstance3D


func _ready() -> void:
	_light()
	add_child(solids)
	add_child(landscape)
	for z in Atlas.STREETS:
		_collider(Vector3(-162, -.16, z), Vector3(88, .32, 10.6))
	_station()
	_water_tower()
	_pickup(Vector3(8, 0, 6.7), -1.07)
	_pickup(Vector3(-6.6, 0, -15), .58)
	_approach()
	_edge()
	for i in PANELS.size():
		_panel(PANELS[i], i + 1)
	props.bake(self)
	luminous.bake(self, false, false)


# One small repeating lookup replaces twelve procedural hashes per sky pixel.
func _cloud_noise() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1709
	var pixels := PackedByteArray()
	pixels.resize(64 * 64)
	for i in pixels.size():
		pixels[i] = rng.randi() & 255
	return ImageTexture.create_from_image(
		Image.create_from_data(64, 64, false, Image.FORMAT_R8, pixels)
	)


func _light() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	world.environment = env
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var shader := ShaderMaterial.new()
	shader.shader = SKY
	shader.set_shader_parameter("cloud_noise", _cloud_noise())
	env.sky.sky_material = shader
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b1cdf6")
	env.ambient_light_energy = .79
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = Color("b4abb0")
	env.fog_light_energy = .84
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 8.0
	env.fog_depth_end = 162.0
	env.fog_depth_curve = 1.0
	env.fog_density = 1.0
	env.fog_sky_affect = .06
	add_child(world)
	sunlight.light_color = Color("ffce8a")
	sunlight.light_energy = 1.42
	sunlight.shadow_enabled = true
	# One map keeps the same texel density as the player walks past the pumps.
	sunlight.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sunlight.directional_shadow_fade_start = .69
	sunlight.shadow_blur = .55
	sunlight.shadow_opacity = .79
	add_child(sunlight)
	add_child(weather)
	weather.setup(env, sunlight)


func _collider(p: Vector3, size: Vector3, yaw := 0.0) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = p
	node.rotation.y = yaw
	solids.add_child(node)


func _solid(p: Vector3, size: Vector3, color: Color) -> void:
	props.box(p, size, color)
	_collider(p, size)


func _sign(caption: String, p: Vector3, height: float, color: Color, yaw := 0.0) -> void:
	var label := Label3D.new()
	label.text = caption
	label.font = SIGN_FONT
	label.font_size = 92
	label.pixel_size = height / 80.0
	label.modulate = color
	label.outline_size = 0
	label.position = p
	label.rotation.y = yaw
	add_child(label)


func _station() -> void:
	# Concrete service shop, steel fascia, boarded storefront.
	_solid(Vector3(14, 2, -15), Vector3(14, 4, 6), Color("a58d70"))
	for z in [-11.94, -18.06]:
		for h in [1.0, 3.32]:
			props.box(Vector3(14, h, z), Vector3(14.1, .15, .1), RED)
	props.box(Vector3(14, 4, -15), Vector3(14.64, .37, 6.53), STEEL)
	props.box(Vector3(14, 4.21, -15), Vector3(14.69, .08, 6.57), IVORY)
	props.box(Vector3(9.2, 4.7, -15), Vector3(2.1, 1, 1.5), Color("807769"))
	for i in 6:
		props.box(Vector3(9.2, 4.37 + i * .115, -14.24), Vector3(1.7, .047, .03), DARK)
	for x in [9.3, 17.95]:
		props.box(Vector3(x, 2, -11.91), Vector3(4.1, 2.16, .14), STEEL)
		for j in 4:
			props.box(
				Vector3(x - 1.48 + j * .99, 2, -11.82), Vector3(.91, 1.95, .05), Color("33484a")
			)
		for j in 3:
			props.box(
				Vector3(x, 1.37 + j * .55, -11.73),
				Vector3(4.2, .23, .07),
				WOOD.lightened(.05 * j),
				Basis(Vector3.BACK, .11 if j % 2 else -.09)
			)
	props.box(Vector3(12.65, 1.46, -11.92), Vector3(1.62, 2.92, .13), STEEL)
	props.box(Vector3(12.65, 1.73, -11.82), Vector3(1.34, 2.15, .06), DARK)
	_sign("CLOSED", Vector3(12.65, 1.82, -11.75), .21, IVORY)
	_sign("SERVICE   /   24 H", Vector3(16.8, 3.62, -11.79), .35, IVORY)

	# A cantilevered shelter with two islands of analog fuel pumps.
	props.box(Vector3(11.75, 4.26, -5), Vector3(11.9, .44, 6.24), IVORY)
	props.box(Vector3(11.75, 4.58, -5), Vector3(12, .56, 6.34), RED)
	props.box(Vector3(11.75, 4.94, -5), Vector3(12.1, .16, 6.43), STEEL)
	_sign("LAST   MILE", Vector3(11.75, 4.59, -1.80), .46, Color("ffedc4"))
	for x in [8.1, 15.4]:
		_solid(Vector3(x, 2, -5), Vector3(.44, 4.12, .44), STEEL)
		props.box(Vector3(x, .14, -5), Vector3(1.35, .28, 5.3), Color("938776"))
		_collider(Vector3(x, .08, -5), Vector3(1.27, .16, 5.15))
		luminous.box(Vector3(x, 4.03, -5), Vector3(.19, .055, 4.83), GLOW)
		for z in [-3.3, -6.7]:
			_solid(Vector3(x, .94, z), Vector3(.79, 1.6, .57), RED)
			props.box(Vector3(x, 1.56, z), Vector3(.86, .68, .61), IVORY)
			props.box(Vector3(x, 1.6, z + .317), Vector3(.66, .32, .04), DARK)
			_sign("8.8.8", Vector3(x, 1.63, z + .35), .13, GLOW)
			var hose := Vector3(x + .43, 1.69, z)
			for offset in [
				Vector3(.67, 1.44, 0),
				Vector3(.7, .68, 0),
				Vector3(.56, .49, .18),
				Vector3(.42, .59, .2),
				Vector3(.42, 1.15, .22)
			]:
				var next: Vector3 = Vector3(x, 0, z) + offset
				props.beam(hose, next, .04, DARK)
				hose = next
	# Roadside pylon.
	_solid(Vector3(5.5, 2.76, 1.9), Vector3(.36, 5.52, .36), Color("624537"))
	var angle := -.31
	var basis := Basis(Vector3.UP, angle)
	var p := Vector3(5.5, 5.65, 1.9) + basis.z * .23
	props.box(p, Vector3(3, 2.4, .36), IVORY, basis)
	props.box(p, Vector3(2.82, 2.22, .42), RED, basis)
	_sign("FUEL", p + basis.z * .23, 1.05, Color("ffeba7"), angle)
	_sign("LAST  MILE", p + basis.z * .23 + Vector3.DOWN * .79, .24, Color("ffdda3"), angle)
	props.box(p + Vector3.DOWN * 1.97, Vector3(2.28, 1.24, .24), STEEL, basis)
	_sign("NO GAS", p + basis.z * .145 + Vector3.DOWN * 1.93, .47, IVORY, angle)


func _water_tower() -> void:
	var origin := Vector3(10, 0, -26)
	for i in 4:
		var offset := Vector3(1.7, 0, 1.7).rotated(Vector3.UP, i * PI / 2)
		var foot := origin + offset
		_solid(foot + Vector3.UP * 4.9, Vector3(.31, 9.8, .31), Color("64493a"))
		for j in 3:
			var a := foot + Vector3.UP * (j * 3.15)
			var b := origin + offset.rotated(Vector3.UP, PI / 2) + Vector3.UP * ((j + 1) * 3.15)
			props.beam(a, b, .065, STEEL)
			props.beam(a + Vector3.UP * 3.15, b - Vector3.UP * 3.15, .065, STEEL)
	for y in [9.5, 9.86, 12.33, 13.93]:
		props.beam(origin + Vector3.UP * y, origin + Vector3.UP * (y + .17), 3.03, STEEL, 3.03, 16)
	props.beam(origin + Vector3.UP * 9.6, origin + Vector3.UP * 14, 2.96, Color("977359"), 2.96, 16)
	props.beam(origin + Vector3.UP * 14, origin + Vector3.UP * 15.5, 3.3, Color("4d4e48"), .35, 16)
	_sign("17", origin + Vector3(0, 11.18, 2.99), 1.7, IVORY)
	beacon = _lamp(origin + Vector3.UP * 15.81, .45)


func _pickup(origin: Vector3, yaw: float) -> void:
	var frame := Basis(Vector3.UP, yaw)
	props.box(origin + Vector3.UP * .014, Vector3(2.12, .004, 4.54), Color("282727"), frame)
	var paint := Color("426363") if yaw < 0 else Color("914c34")
	var pieces := [
		[Vector3(0, .55, 0), Vector3(2, .47, 4.8), DARK],
		[Vector3(0, .92, 0), Vector3(2.06, .45, 4.9), paint],
		[Vector3(0, 1.18, 1.55), Vector3(2, .17, 1.8), paint.lightened(.07)],
		[Vector3(0, 1.5, -.11), Vector3(1.93, .83, 1.85), Color("273b40")],
		[Vector3(0, 1.98, -.11), Vector3(2.03, .14, 1.97), paint],
		[Vector3(0, .86, 2.48), Vector3(1.18, .4, .1), DARK],
		[Vector3(0, .53, 2.52), Vector3(2.19, .17, .21), Color("827867")],
		[Vector3(0, 1.25, -2.39), Vector3(2, .48, .13), paint]
	]
	for side in [-1, 1]:
		pieces.append([Vector3(.97 * side, 1.25, -1.7), Vector3(.12, .47, 1.46), paint])
		for z in [-.99, .77]:
			pieces.append([Vector3(.95 * side, 1.56, z), Vector3(.12, .84, .13), paint])
		pieces.append([Vector3(.81 * side, .91, 2.46), Vector3(.39, .25, .09), Color("d1b387")])
		pieces.append([Vector3(1.1 * side, 1.32, .67), Vector3(.25, .19, .15), STEEL])
		for z in [-1.56, 1.55]:
			var p := origin + frame * Vector3(1.03 * side, .45, z)
			var v: Vector3 = frame.x * side
			props.beam(p - v * .23, p + v * .12, .46, DARK, .46, 12)
			props.beam(p + v * .12, p + v * .14, .262, Color("71604e"), .262, 8)
			props.beam(p + v * .14, p + v * .16, .128, STEEL)
	for j in 4:
		pieces.append([Vector3(0, .74 + j * .082, 2.55), Vector3(1.14, .03, .06), STEEL])
	for part in pieces:
		props.box(origin + frame * part[0], part[1], part[2], frame)
	_collider(origin + Vector3.UP * .64, Vector3(2.23, 1.28, 5.05), yaw)
	_collider(origin + Vector3.UP * 1.54, Vector3(2.03, .96, 2), yaw)


func _approach() -> void:
	# An old municipal sign marks the north road into town.
	var center := Vector3(6.85, 1.96, -35.8)
	for x in [-1.16, 1.16]:
		_solid(center + Vector3(x, -.81, 0), Vector3(.11, 2.48, .11), STEEL)
	props.box(center, Vector3(3.64, 1.36, .14), IVORY)
	props.box(center + Vector3.BACK * .073, Vector3(3.55, 1.27, .025), Color("284c49"))
	_sign("ALDER CREEK", center + Vector3(0, .12, .103), .4, IVORY)
	_sign("CITY LIMITS", center + Vector3(0, -.34, .103), .16, IVORY)


func _edge() -> void:
	for side in [-1, 1]:
		_collider(Vector3(500.25 * side, 12, 0), Vector3(.5, 48, 1001))
		_collider(Vector3(0, 12, 500.25 * side), Vector3(1001, 48, .5))
	for i in range(-5, 5):
		_collider(Vector3(-5.6, 3, i * 14 + 3), Vector3(.3, 6, .3))


func _lamp(p: Vector3, radius: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var bulb := SphereMesh.new()
	bulb.radius = radius
	bulb.height = radius * 2
	bulb.radial_segments = 12
	bulb.rings = 6
	node.mesh = bulb
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("ff552b")
	node.material_override = material
	node.position = p
	add_child(node)
	return node


func _panel(p: Vector3, number: int) -> void:
	_solid(p + Vector3.UP * .82, Vector3(.8, 1.64, .42), Color("354343"))
	props.box(p + Vector3(0, 1.25, 0), Vector3(.85, .83, .48), Color("c78130"))
	props.box(p + Vector3(0, 1.24, .25), Vector3(.69, .62, .04), STEEL)
	_sign("0%d" % number, p + Vector3(0, 1.24, .285), .35, IVORY)
	lamps.append(_lamp(p + Vector3.UP * 1.77, .14))


func update_lights(count: int) -> void:
	for i in lamps.size():
		lamps[i].material_override.albedo_color = Color("67ffcb") if i < count else Color("ff552b")
	beacon.material_override.albedo_color = (
		Color("67ffcb") if count == lamps.size() else Color("4a302b")
	)
