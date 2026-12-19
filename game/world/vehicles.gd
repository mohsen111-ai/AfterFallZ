## Stream the fleet independently of its spawn cells. Local +Z is the hood.
extends Node3D

const Garage = preload("res://motor/garage.gd")
const Fittings = preload("res://motor/fittings.gd")
const Relief = preload("res://world/relief.gd")
const Atlas = preload("res://world/atlas.gd")
const Geometry = preload("res://world/geometry.gd")
const FLEET := {
	"Conquer": preload("res://art/vehicles/conquer-field.glb"),
	"Doutrive": preload("res://art/vehicles/doutrive-field.glb"),
	"Bokaroo": preload("res://art/vehicles/bokaroo-field.glb"),
	"Shvan": preload("res://art/vehicles/shvan-field.glb")
}
const AXLES := {
	"Conquer": Vector4(.706, .355, 1.743, -1.271),
	"Doutrive": Vector4(.729, .286, 1.404, -1.323),
	"Bokaroo": Vector4(.782, .390, 1.429, -1.184),
	"Shvan": Vector4(.828, .350, 1.778, -1.357)
}
# Positions of the original lens clusters, mirrored across the chassis.
const LENSES := {
	"Conquer": [Vector3(.58, .85, 2.45), Vector3(.75, .9, -2.46)],
	"Doutrive": [Vector3(.61, .67, 2.03), Vector3(.65, .67, -2.2)],
	"Bokaroo": [Vector3(.67, 1.02, 2.04), Vector3(.65, 1.04, -2.15)],
	"Shvan": [Vector3(.67, .96, 2.39), Vector3(.75, .89, -2.4)]
}
static var _shade := ShaderMaterial.new()
var garage := Garage.new()
var active: Dictionary[int,StaticBody3D] = {}


func reset(profile: Garage, point: Vector3) -> void:
	for car in active.values():
		car.free()
	active.clear()
	garage = profile
	sync(Atlas.cell_at(point))


func sync(cell: Vector2i) -> void:
	for id in garage.cars.size():
		var data: Dictionary = garage.cars[id]
		var offset: Vector2i = (Atlas.cell_at(data.pos) - cell).abs()
		if maxi(offset.x, offset.y) > 2 and garage.driver != id:
			if active.has(id):
				active[id].free()
				active.erase(id)
		elif not active.has(id):
			_spawn(id)


static func visual(id: int, mods: int, moving: bool, preview := false) -> Node3D:
	var model := Garage.name_of(id)
	var scene: Node3D = FLEET[model].instantiate()
	scene.name = "Vehicle"
	for mesh in scene.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 108
		mesh.lod_bias = 1.6 if moving or preview else .54
		var material := ShaderMaterial.new()
		material.shader = preload("res://motor/wheels.gdshader")
		material.set_shader_parameter("grain", Relief.grain())
		material.set_shader_parameter("axles", AXLES[model])
		material.set_shader_parameter("front_lens", LENSES[model][0])
		material.set_shader_parameter("rear_lens", LENSES[model][1])
		material.set_shader_parameter("lift", .095 if mods & Garage.TRAIL else 0)
		mesh.material_override = material
		scene.set_meta("wheels", material)
		if not preview:
			Geometry.use_shadow_proxy(mesh, model)
	if mods:
		var extra := MeshInstance3D.new()
		extra.name = "Accessories"
		extra.mesh = Fittings.build(id, mods)
		extra.visibility_range_end = 65
		scene.add_child(extra)
	return scene


func refresh(id: int) -> void:
	var car := active[id]
	car.get_node("Vehicle").free()
	car.add_child(visual(id, garage.cars[id].mods, garage.driver == id))


func _spawn(id: int) -> void:
	var data: Dictionary = garage.cars[id]
	var size: Vector3 = Garage.PARKED[id][3]
	var car := StaticBody3D.new()
	car.name = Garage.name_of(id) + str(id)
	car.transform = pose(id, data.pos, data.yaw)
	car.add_child(visual(id, data.mods, garage.driver == id))
	var patch := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(size.x * 1.43, size.z * 1.16)
	if not _shade.shader:
		_shade.shader = preload("res://world/contact.gdshader")
	patch.material_override = _shade
	patch.mesh = plane
	patch.position.y = .014
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end = 40
	car.add_child(patch)
	var box := BoxShape3D.new()
	box.size = size
	var hit := CollisionShape3D.new()
	hit.shape = box
	hit.set_meta("field", "vehicle/%d" % id)
	hit.position.y = size.y * .5
	car.add_child(hit)
	active[id] = car
	add_child(car)


static func ground(p: Vector3) -> float:
	var flat := Vector2(p.x, p.z)
	if Atlas.road_distance(flat) < 5.25 or Atlas.PAD.has_point(flat):
		return 0.0
	return Relief.height(flat)


# Pitch and roll from the height beneath all four wheels, including bridge decks.
static func pose(id: int, point: Vector3, yaw: float) -> Transform3D:
	var axles: Vector4 = AXLES[Garage.name_of(id)]
	var turn := Basis(Vector3.UP, yaw)
	var side := turn.x * axles.x
	var front := point + turn.z * axles.z
	var rear := point + turn.z * axles.w
	var fl := ground(front + side)
	var fr := ground(front - side)
	var rl := ground(rear + side)
	var rr := ground(rear - side)
	var along := turn.z + Vector3.UP * ((fl + fr - rl - rr) * .5 / (axles.z - axles.w))
	var across := turn.x + Vector3.UP * ((fl + rl - fr - rr) * .25 / axles.x)
	var up := along.cross(across).normalized()
	point.y = lerpf((rl + rr) * .5, (fl + fr) * .5, -axles.w / (axles.z - axles.w))
	return Transform3D(Basis(up.cross(along).normalized(), up, along.normalized()), point)
