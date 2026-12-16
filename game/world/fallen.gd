## Reuse the static rig poses without copying vertex data into each streamed cell.
extends RefCounted

const Atlas = preload("res://world/atlas.gd")
const Geometry = preload("res://world/geometry.gd")
# Name, ground position and heading. Each person on the first walk through
# the station and along Highway 17 has a distinct outfit and silhouette.
const ROAD := [
	["Female_Alternative", Vector3(2.94, .01, 9.6), 1.24],
	["Male_Shirt", Vector3(11.42, .01, -10.04), -.86],
	["Male_Suit_B", Vector3(-3.07, .01, -14.6), -1.73],
	["Female_Casual_B", Vector3(2.6, .01, -34.8), .74],
	["Male_LongSleeve", Vector3(-.81, .014, -59), .33],
	["Female_TankTop", Vector3(-3.49, .01, -62.1), -1.05],
	["Male_Casual_B", Vector3(2.47, .01, -84.4), 1.87],
	["Female_Dress", Vector3(7.41, .013, -98.36), .47],
	["Female_Casual", Vector3(-21, .015, -103), -.87],
	["Male_Casual", Vector3(-11, .015, -101.8), 1.69],
	["Male_Shirt_B", Vector3(-2.07, .01, -128.7), .58],
	["Female_Alternative_B", Vector3(2.8, .01, -161.1), 2.34],
	["Male_LongSleeve_B", Vector3(-156, .01, -102.7), -.4],
	["Female_TankTop_B", Vector3(-43.4, .01, -97.1), 2.05],
	["Male_Suit", Vector3(97.2, .01, 174.2), -1.38],
	["Female_Dress_B", Vector3(-2.46, .01, 57.3), .41],
	["Male_Casual", Vector3(302.3, .01, -90.6), -.6],
	["Female_TankTop", Vector3(-292, .01, 176.7), -.19],
	["Male_Suit_B", Vector3(2, .01, -360), 1.47],
	["Female_Dress", Vector3(-287, .01, -348.57), -1.1],
	["Male_Shirt", Vector3(282.32, .01, 401.81), 1.37],
	["Female_Casual_B", Vector3(-301.3, .01, 412.4), 2.46],
	["Male_LongSleeve", Vector3(-1.2, .01, 196.1), -.83],
	["Female_Alternative", Vector3(-296.9, .01, 75.5), -.25]
]
# Indoor coordinates are relative to the doorway, so rotating the whole
# building also rotates its occupants. Avoid the beds and search targets.
const HOMES := {
	"-17,-45": ["Male_Casual", Vector3(1.62, .038, 1.74), .32],
	"18,-52": ["Female_Dress_B", Vector3(-.31, .036, 2.32), .97],
	"-18,-73": ["Female_Alternative_B", Vector3(-1.62, .038, 1.94), -.6],
	"18,-77": ["Male_Suit", Vector3(.12, .036, -1.7), .68],
	"-44,-84": ["Male_Shirt_B", Vector3(.02, .036, 2.34), -.52],
	"44,-84": ["Female_TankTop_B", Vector3(-.53, .036, 1.96), .85],
	"-18,-119": ["Male_LongSleeve_B", Vector3(-.19, .036, 2.84), -1.2],
	"18,-146": ["Female_Dress", Vector3(1.79, .038, 2.18), -.1],
	"-17,54": ["Male_Suit_B", Vector3(-1.36, .038, 2.23), -.34],
	"-282,135": ["Female_Casual", Vector3(.44, .036, 2.4), .82],
	"319,-119": ["Male_Shirt", Vector3(-.13, .036, 2.57), -.72],
	"134,156": ["Female_Alternative", Vector3(-1.6, .038, 1.36), 1.25],
	"282,-119": ["Female_Casual_B", Vector3(.02, .036, -1.48), 1.01],
	"-319,-367": ["Male_LongSleeve", Vector3(.64, .036, 2.24), -.23],
	"318,417": ["Male_Casual_B", Vector3(0, .036, .58), 1.02],
	"-121,-193": ["Female_TankTop", Vector3(-1.79, .0, 2.69), -1.21]
}

static var _clothes := StandardMaterial3D.new()


static func outdoors(cell: Node3D, key: Vector2i) -> void:
	for entry in ROAD:
		var point: Vector3 = entry[1]
		if Atlas.cell_at(point) == key:
			_place(cell, entry[0], point - cell.position, entry[2])


static func indoors(home: Node3D, code: String) -> void:
	if HOMES.has(code):
		var entry: Array = HOMES[code]
		_place(home, entry[0], entry[1], entry[2])


static func _place(parent: Node3D, model: String, foot: Vector3, yaw: float) -> void:
	if not _clothes.vertex_color_use_as_albedo:
		_clothes.vertex_color_use_as_albedo = true
		_clothes.vertex_color_is_srgb = true
		_clothes.roughness = 1
	var person := MeshInstance3D.new()
	person.mesh = Geometry.model(model)
	person.material_override = _clothes
	person.position = foot
	person.rotation.y = yaw
	person.visibility_range_end = 35
	person.set_meta("fallen", model)
	Geometry.use_shadow_proxy(person, model)
	parent.add_child(person)
	var belongings := Geometry.new()
	if yaw > 0:
		belongings.stain(Vector3(0, -.004, .38), .30 + .12 * absf(sin(yaw * 4)))
	if absf(yaw) > .64:
		var point := Vector3(-.73, .008, -.14)
		belongings.box(point, Vector3(.17, .017, .23), Color("51392b"), Basis(Vector3.UP, yaw))
		belongings.box(point + Vector3(.06, .013, .06), Vector3(.12, .006, .079), Color("dbcfb1"))
	if yaw > 0 or absf(yaw) > .64:
		belongings.bake(person, true, false, 17)
