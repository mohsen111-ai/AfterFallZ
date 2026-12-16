## Static road vehicles in this preview. Local +Z points toward the hood.
extends RefCounted

const Atlas = preload("res://world/atlas.gd")
const Geometry = preload("res://world/geometry.gd")
const FLEET := {
	"Conquer": preload("res://art/vehicles/conquer-field.glb"),
	"Doutrive": preload("res://art/vehicles/doutrive-field.glb"),
	"Bokaroo": preload("res://art/vehicles/bokaroo-field.glb"),
	"Shvan": preload("res://art/vehicles/shvan-field.glb")
}
const PARKED := [
	["Conquer", Vector3(8, 0, 6.7), -1.07, Vector3(1.86, 1.66, 5.13)],
	["Doutrive", Vector3(-6.6, -.03, -15), .58, Vector3(1.73, 1.34, 4.66)],
	["Bokaroo", Vector3(-1.9, 0, -66), 1.07, Vector3(1.88, 1.76, 4.29)],
	["Shvan", Vector3(14, 0, -102), -1.3, Vector3(1.96, 1.9, 4.84)],
	["Doutrive", Vector3(-283, 0, 172), 1.53, Vector3(1.73, 1.34, 4.66)],
	["Bokaroo", Vector3(303, 0, 392), 2.85, Vector3(1.88, 1.76, 4.29)],
	["Shvan", Vector3(-315, 0, -347), 1.6, Vector3(1.96, 1.9, 4.84)],
	["Conquer", Vector3(291, 0, -103), 1.5, Vector3(1.86, 1.66, 5.13)]
]

static var _shade := ShaderMaterial.new()


static func populate(cell: Node3D, key: Vector2i) -> void:
	for entry in PARKED:
		var p: Vector3 = entry[1]
		if Atlas.cell_at(p) != key:
			continue
		var model: String = entry[0]
		var car := StaticBody3D.new()
		car.name = model
		car.position = p - cell.position
		car.rotation.y = entry[2]
		var scene: Node3D = FLEET[model].instantiate()
		car.add_child(scene)
		for mesh in scene.find_children("*", "MeshInstance3D", true, false):
			mesh.visibility_range_end = 108
			mesh.lod_bias = .63
			Geometry.use_shadow_proxy(mesh, model)
		var size: Vector3 = entry[3]
		# Only place contact shading on the flat road and station pad.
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
		hit.set_meta("field", "gcar%d,%d/scrap" % [p.x, p.z])
		hit.position.y = size.y * .5
		car.add_child(hit)
		cell.add_child(car)
