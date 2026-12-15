## Traversal landmarks. The sites live and die with their owning cell.
extends Node3D

const Geometry = preload("res://world/geometry.gd")
const Atlas = preload("res://world/atlas.gd")
const Relief = preload("res://world/relief.gd")
const BROWN := Color("53443a")
const IRON := Color("344546")
const PALE := Color("e9ddbd")
const RED := Color("a2442b")
const ENTRIES := {
	"Last convoy": Vector2(2, -61),
	"Willow Bridge": Vector2(-169, -100),
	"Mill Pond": Vector2(78, -36),
	"Flooded farm": Vector2(102, 156),
	"Relay 6": Vector2(118, -179),
	"Lake Gray": Vector2(171, -248),
	"Pine camp": Vector2(-78, 294),
	"South pool": Vector2(105, 293)
}
const NOTES := {
	"bus":
	(
		"17 OCT   /   DRIVER’S LOG\n"
		+ "The bridge is still open. They moved the last families west.\n"
		+ "I left a bag behind the bus. Look for the orange cones."
	),
	"farm":
	(
		"19 OCT   /   TORN PAGE\n"
		+ "The water came up over the boards. We took the children to Pine camp.\n"
		+ "There’s a sealed tin out back if you need it."
	),
	"ridge":
	(
		"21 OCT   /   RELAY 6\n"
		+ "A voice on the line at sunrise. Always the same three numbers.\n"
		+ "The hatch won’t open. Someone changed the locks."
	),
	"camp":
	(
		"22 OCT   /   FIELD BOOK\n"
		+ "We watched the lake from the ridge. The lights below came on in order.\n"
		+ "Look for the antenna northeast of the crossroads."
	)
}
const WILDLIFE := [
	Vector2(-52, -41),
	Vector2(66, 19),
	Vector2(-71, 115),
	Vector2(163, -156),
	Vector2(254, 104),
	Vector2(-376, -183),
	Vector2(-238, 238),
	Vector2(416, 305),
	Vector2(125, -371),
	Vector2(-88, -276),
	Vector2(207, 413),
	Vector2(48, 89)
]
var _art := Geometry.new()
var _details := Geometry.new()
var _body := StaticBody3D.new()
var _large := false
var _small := false


func build(cell: Node3D, key: Vector2i) -> void:
	position = -cell.position
	add_child(_body)
	for z in Atlas.STREETS:
		var origin := Vector3(Relief.river_x(z), 0, z)
		if Atlas.cell_at(origin) == key:
			_bridge(origin)
	if key == Vector2i(0, -1):
		_convoy()
	if key == Vector2i(-1, -2):
		_clinic_route()
	if key == Vector2i(1, -2):
		_bunker()
	if key == Vector2i(1, 1):
		_farm()
	if key == Vector2i(-1, 2):
		_camp()
	for i in WILDLIFE.size():
		var p: Vector2 = WILDLIFE[i]
		var foot := Vector3(p.x, Relief.height(p), p.y)
		if Atlas.cell_at(foot) == key:
			_details.fallen("RedFox" if i % 2 == 0 else "Wolf", foot, .82 * i)
			_small = true
	if _large:
		_art.bake(self, true, true, 176)
	if _small:
		_details.bake(self, true, false, 49)
	_art = null
	_details = null
	if _large or _small:
		cell.add_child(self)
	else:
		queue_free()


func _solid(p: Vector3, size: Vector3, yaw := 0.0, tag := "") -> void:
	var node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	node.shape = shape
	node.position = p + Vector3.UP * size.y * .5
	node.rotation.y = yaw
	if tag != "":
		node.set_meta("field", tag)
	_body.add_child(node)


func _cache(p: Vector3, key: String, yaw := 0.0) -> void:
	_small = true
	var size := _details.supply(p, yaw, key.get_slice("/", 1))
	_solid(p, size, yaw, key)


func _sign(p: Vector3, label: String, size: float) -> void:
	var text := Label3D.new()
	text.font = preload("res://fonts/Anton-Regular.ttf")
	text.font_size = 84
	text.pixel_size = size / 80.0
	text.text = label
	text.outline_size = 0
	text.modulate = PALE
	text.position = p
	text.visibility_range_end = 62
	add_child(text)


func _note(p: Vector3, id: String) -> void:
	_small = true
	_details.box(p + Vector3.UP * .85, Vector3(.12, 1.7, .12), BROWN)
	_details.box(p + Vector3.UP * 1.32, Vector3(.72, .86, .1), IRON)
	_details.box(
		p + Vector3(0, 1.34, .065), Vector3(.49, .66, .04), PALE, Basis(Vector3.BACK, -.08)
	)
	for i in 6:
		_details.box(
			p + Vector3(0, 1.56 - i * .08, .091),
			Vector3(.34, .019 if i else .057, .008),
			BROWN if i else RED
		)
	_solid(p, Vector3(.73, 1.75, .15), 0, id + "/Read note")


func _bridge(p: Vector3) -> void:
	_large = true
	_art.box(p + Vector3.DOWN * .22, Vector3(41, .39, 10.8), IRON)
	for side in [-1, 1]:
		var edge: Vector3 = p + Vector3.BACK * side * 5.18
		for i in range(-20, 21, 4):
			var base := edge + Vector3.RIGHT * i
			_art.box(base, Vector3(.31, 2.62, .31), BROWN)
			_art.box(base + Vector3.UP * 1.26, Vector3(.33, .13, .33), PALE)
			if i < 20:
				_art.beam(base + Vector3.UP * .22, base + Vector3(4, 1.16, 0), .08, IRON)
		_art.box(edge + Vector3.UP * 1.14, Vector3(41, .22, .2), RED)
		_solid(edge, Vector3(41, 1.28, .29))


func _convoy() -> void:
	_large = true
	var bus := Vector3(2.2, -.19, -61)
	_art.stamp("Bus", bus, 1, -.32)
	_solid(bus, Vector3(2.8, 3.4, 8.25), -.32)
	_art.stamp("BasicCar", Vector3(-1.9, 0, -66), 1, 1.07)
	_solid(Vector3(-1.9, 0, -66), Vector3(2, 1.58, 4.28), 1.07)
	for i in 6:
		_art.stamp("TrafficCone", Vector3(-2.5 + .67 * i, .01, -53 - i * .52), .9)
	_details.fallen("Male_LongSleeve", Vector3(-.81, .018, -59), .33)
	_cache(Vector3(3.62, .012, -55.56), "bus/Driver’s satchel", -.7)
	_note(Vector3(2.1, 0, -54.94), "bus")
	for i in 24:
		var p := Vector3(2.45 * sin(i * 11.1), .012, -56.1 + sin(i * 4.8) * 2)
		_art.box(p, Vector3(.13, .014, .24), IRON if i % 3 else PALE, Basis(Vector3.UP, i * 1.43))


func _clinic_route() -> void:
	_large = true
	_small = true
	var p := Vector3(-17, 0, -103)
	_art.stamp("Ambulance", p, 1, 1.27)
	_solid(p, Vector3(2.65, 2.61, 5.26), 1.27)
	_details.fallen("Female_Casual", Vector3(-21, .015, -103), -.87)
	_details.fallen("Male_Casual", Vector3(-11, .015, -101.8), 1.69)
	for i in 4:
		_art.stamp("TrafficCone", Vector3(-12 + i * 1.21, .01, -103), 1)


func _bunker() -> void:
	_large = true
	var p := Vector3(118, 0, -179)
	_art.box(p + Vector3.UP * 1.6, Vector3(9, 3.2, 6), Color("646961"))
	_solid(p, Vector3(9, 3.2, 6))
	_art.box(p + Vector3.UP * 3.18, Vector3(9.5, .35, 6.6), IRON)
	_art.box(p + Vector3(0, 1.32, 3.09), Vector3(2.46, 2.65, .19), IRON)
	for i in 6:
		_art.box(p + Vector3(0, .22 + i * .35, 3.2), Vector3(2.08, .089, .06), BROWN)
	_sign(p + Vector3(0, 2.39, 3.24), "RELAY   /   6", .31)
	_art.beam(p + Vector3.UP * 3.21, p + Vector3.UP * 11, .13, RED, .047)
	for i in 4:
		_art.box(p + Vector3.UP * (8 + .8 * i), Vector3(2.6 - i * .4, .06, .07), IRON)
	_note(p + Vector3(-2.33, 0, 3.84), "ridge")
	_cache(p + Vector3(4.99, 0, -1.62), "ridge/Emergency locker", PI / 2)


func _farm() -> void:
	_large = true
	var p := Vector3(102, 0, 156)
	Relief.water(self, p + Vector3.UP * .18, Vector2(15, 15))
	for i in 3:
		_art.stamp("barrel", p + Vector3(6.31, 0, 2.0 - i * 1.46), 3)
	_note(p + Vector3(-2, 0, 8.2), "farm")
	_cache(p + Vector3(2, 0, -8.48), "farm/Sealed tin", PI)


func _camp() -> void:
	_large = true
	var p := Vector3(-78, 0, 294)
	_art.stamp("tent_detailedOpen", p + Vector3(5, 0, 0), 4.6, PI + .48)
	_art.stamp("log_stack", p + Vector3(4, 0, 4), 2.82)
	_note(p + Vector3(-2, 0, 4.77), "camp")
	_cache(p + Vector3(-4, 0, -1), "camp/Trail pack")
