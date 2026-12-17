## Traversal landmarks. The sites live and die with their owning cell.
extends Node3D

const Evacuation = preload("res://world/evacuation.gd")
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
	"18,-146": "20 OCT   /   FLAT 6\nWe drew numbers for the last two seats on the bus. I got one. I gave it to the woman who carried Mum up here.",
	"-17,54": "14 OCT   /   NIGHT SHIFT\nIf you take my truck, leave the keys at the petrol station. The spare tyre is good for another fifty miles.",
	"18,86": "16 OCT   /   PRINT ORDER\nThirty handbills for a little black dog. The owner came back just before closing. She wants the picture changed to one of her husband.",
	"134,156": "18 OCT   /   HIGH WATER\nThe farmer is still there. Saw his torch from the attic last night. Two flashes, then three. Take the rope if you go.",
	"319,-119": "17 OCT   /   EASTGATE\nI finally took the covers off the dining chairs. We had twelve people for supper. Everyone brought a tin.",
	"282,-79": "19 OCT   /   MANIFEST\nThe crates marked blankets are full of bottled water. The loading door sticks. Do not let it close behind you.",
	"-282,-330": "16 OCT   /   RIDGE PATROL\nHal took the dogs and left his keys in the lock. Smoke is close enough to taste now. I am heading south.",
	"-319,-367": "15 OCT   /   CALL FOR COPY\nThe clinic wants numbered tickets. Start at 400 this time. The queue goes round the corner.",
	"280,380": "20 OCT   /   LOWFIELDS\nWe sleep in the old library now. It has its own way out. Leave one chair facing the window for the watch.",
	"-18,416": "19 OCT   /   THIRD FLOOR\nThe children painted a white cross on the roof, just like the one on the clinic. No helicopters today.",

	"flats": "17 OCT   /   TENANT LIST\nRoom 3 is empty. Mrs. Ellis took both boys to the market. The radio upstairs still picks up the relay at dawn. Leave it on.\n— Caretaker",
	"estate": "18 OCT   /   HOUSE BOOK\nSet the table for four again. The ambulance came back with no one in it. I left the last case in the sunroom by the bookcase.",
	"warden": "16 OCT   /   FIRE WATCH\nSmoke on the north ridge. Three cars stalled on the logging road. I took the dogs to the far side of Willow Bridge.\n— Hal",
	"freight": "17 OCT   /   WAYBILL 39\nReturn the empty drums. Keep one in the yard for clean water. The last shipment is still sitting under the half-open door.",
	"press": "18 OCT   /   LAST EDITION\nDo not print the evacuation route. The bridge was closed at noon. We are running the missing persons list on both sides.",
	"pump": "19 OCT   /   MAINTENANCE CARD\nWest intake shut off. We filled the three barrels before the river turned. The taps upstairs run dry now.",
	"dispatch":
	(
		"17 OCT   /   LAST MILE DISPATCH\n"
		+ "One bag per person. Leave the rest by the pumps.\n"
		+ "The driver can’t get the bus down here. Walk north to the red house.\n"
		+ "Mara, if you’re reading this, your keys are still in the blue pickup.\n— Len"
	),
	"atlas":
	(
		"17 OCT   /   ON THE BACK OF THE MAP\n"
		+ "Len, I took Dad’s small case and left yours by the map. I can see the bus from the porch.\n"
		+ "If you get here after six, check the cones. The driver posts changes there.\n— Mara"
	),
	"bus":
	(
		"17 OCT   /   DRIVER’S LOG\n"
		+ "The bridge is still open. They moved the last families west.\n"
		+ "My bag is behind the bus, near the cones.\n"
		+ "Orange X means someone was still inside. The post office kept spare work gloves."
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
		_readable("dispatch", Vector3(9.3, 2.06, -11.495), Vector3(3.69, 1.47, .088))
	if key == Vector2i(-1, -1):
		_readable("atlas", Vector3(-18.31, 1.985, -40.33), Vector3(2.26, 1.57, .1))
	if key == Vector2i(-1, -2):
		_clinic_route()
		_junction()
	if key == Vector2i(1, -2):
		_bunker()
	if key == Vector2i(1, 1):
		_farm()
	if key == Vector2i(-1, 2):
		_camp()
	for lot in Atlas.LOTS:
		var site := Vector3(lot[0], 0, lot[1])
		if Atlas.cell_at(site) == key and Atlas.GUARDED.has("%d,%d" % [lot[0], lot[1]]):
			_evacuation(site, lot[2], lot[3])
	for i in WILDLIFE.size():
		var p: Vector2 = WILDLIFE[i]
		var foot := Vector3(p.x, Relief.height(p), p.y)
		if Atlas.cell_at(foot) == key:
			_details.fallen("RedFox" if i % 2 == 0 else "Wolf", foot, .82 * i)
			_small = true
	if _large:
		_art.bake(self, true, true, 176, Relief.weathered())
	if _small:
		_details.bake(self, true, false, 49)
	_art = null
	_details = null
	if _large or _small or get_child_count() > 1:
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


# Reading a wall sign must never add a solid lip to a wall or the road.
func _readable(id: String, p: Vector3, size: Vector3) -> void:
	var target := StaticBody3D.new()
	target.collision_layer = 4
	target.collision_mask = 0
	var bounds := BoxShape3D.new()
	bounds.size = size
	var shape := CollisionShape3D.new()
	shape.shape = bounds
	shape.position = p
	shape.set_meta("field", id + "/Read note")
	target.add_child(shape)
	add_child(target)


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


# A common evacuation mark links the driver's note to the occupied lots.
# These details share the existing cell batch and leave the doorway clear.
func _evacuation(site: Vector3, turn: int, design: int) -> void:
	_small = true
	var angle := turn * PI / 2
	var front := Basis(Vector3.UP, angle)
	var board := site + front * Vector3(-1.46, 1.62, 5.195)
	_details.box(board, Vector3(.68, .86, .058), Color("2b3634"), front)
	for side in [-1, 1]:
		var tilt := front * Basis(Vector3.BACK, side * .68)
		_details.box(
			board + front.z * (.035 + side * .003), Vector3(.109, .81, .005), Color("eb702e"), tilt
		)
	if design not in [4, 5]:
		return
	# Abandoned clinic waiting room or the last undelivered mail run.
	for i in 9:
		var page := site + front * Vector3(2.2 + sin(i * 3.97), .038 + .001 * i, 2.4 + cos(i * 1.3))
		var spin := Basis(Vector3.UP, i * 1.43)
		_details.box(page, Vector3(.23, .003, .31), PALE, spin)
		_details.box(page + spin * Vector3(0, .003, .09), Vector3(.16, .002, .03), RED, spin)
	if design == 4:
		for i in 2:
			var foot := site + front * Vector3(-4.28, .031, 2.1 + i * 1.35)
			var yaw := angle + PI / 2 - i * .44
			var size := _details.stamp("chair", foot, 2.16, yaw)
			_solid(foot, size, yaw)
	else:
		for i in 3:
			var foot := site + front * Vector3(3.94 - i * .53, .031, 4.03 - (i % 2) * .86)
			var yaw := angle + i * .53
			var size := _details.stamp("cardboardBoxOpen", foot, 1.41, yaw)
			_solid(foot, size, yaw)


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
	Evacuation.crows(self, Vector3(-5, 15, -60))
	Evacuation.crossing(_details)
	var bus := Vector3(2.2, -.19, -61)
	_art.stamp("Bus", bus, 1, -.32)
	_solid(bus, Vector3(2.8, 3.4, 8.25), -.32)
	for i in 6:
		_art.stamp("TrafficCone", Vector3(-2.5 + .67 * i, .01, -53 - i * .52), .9)
	_cache(Vector3(3.62, .012, -55.56), "bus/Driver’s satchel", -.7)
	_note(Vector3(2.1, 0, -54.94), "bus")
	for i in 24:
		var p := Vector3(2.45 * sin(i * 11.1), .012, -56.1 + sin(i * 4.8) * 2)
		_art.box(p, Vector3(.13, .014, .24), IRON if i % 3 else PALE, Basis(Vector3.UP, i * 1.43))


func _clinic_route() -> void:
	_large = true
	var p := Vector3(-17, 0, -103)
	_art.stamp("Ambulance", p, 1, 1.27)
	_solid(p, Vector3(2.65, 2.61, 5.26), 1.27)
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


# The junction spans four cells. Stream it as a unit with the ambulance
# so it never duplicates poles or draws a wire without its support.
func _junction() -> void:
	_large = true
	_small = true
	for side in [-1, 1]:
		var foot := Atlas.TOWN + Vector3(6.62 * side, 0, -6.64 * side)
		_solid(foot, Vector3(.29, 7.41, .29))
		_art.beam(foot, foot + Vector3.UP * 7.42, .156, IRON, .108, 6)
		_art.box(foot + Vector3.UP * .38, Vector3(.45, .76, .45), Color("635f53"))
		_art.box(foot + Vector3.UP * 1.66, Vector3(.43, .94, .38), Color("756f5d"))
		for j in 4:
			_details.box(foot + Vector3(0, 1.44 + j * .074, .208), Vector3(.31, .029, .02), IRON)
		var corner := foot + Vector3.UP * 7.31
		var mid := Atlas.TOWN + Vector3.UP * 6.21
		var sag := corner.lerp(mid, .58) - Vector3.UP * .24
		_art.beam(corner, sag, .029, IRON, .029, 3)
		_art.beam(sag, mid, .029, IRON, .029, 3)
		var pivot := mid.lerp(sag, .67)
		for j in 2:
			var spin := Basis(Vector3.UP, PI * .5 * j + (.0 if side > 0 else PI))
			var bracket := pivot + spin.z * .21
			_art.box(bracket - Vector3.UP * .22, Vector3(.076, .52, .086), IRON, spin)
			var head := bracket - Vector3.UP * 1.03
			_art.box(head, Vector3(.61, 1.47, .32), Color("ac732b"), spin)
			_art.box(head + spin.z * .165, Vector3(.526, 1.36, .04), Color("252e2f"), spin)
			for k in 3:
				var center := head + spin.z * .19 + Vector3.UP * ((1 - k) * .43)
				var lens: Color = [Color("7d2e1e"), Color("674a29"), Color("244b3b")][k]
				_details.beam(center, center + spin.z * .04, .16, lens, .16, 7)
				_details.box(
					center + spin.z * .116 + Vector3.UP * .178, Vector3(.38, .055, .25), IRON, spin
				)
	# A weathered detour sign, viewed from the convoy.
	var plate := Atlas.TOWN + Vector3(-6.62, 3.39, 6.82)
	_art.box(plate, Vector3(3.66, 1.26, .09), PALE)
	_art.box(plate + Vector3.BACK * .054, Vector3(3.54, 1.14, .029), Color("335348"))
	_sign(plate + Vector3.BACK * .079, "←   WILLOW BRIDGE", .41)
	# Broken sidewalks on both approaches. The player and cars step
	# straight over the low lips, without extra physics shapes.
	for s in [-1, 1]:
		for j in 32:
			var p := Vector3(s * 5.46, 0, -94.14 + j * 1.89)
			_paving(p, j, Basis.IDENTITY)
		for j in 14:
			_paving(Vector3(s * (6.46 + j * 1.89), 0, -105.57), j, Basis(Vector3.UP, PI / 2))


func _paving(p: Vector3, i: int, axes: Basis) -> void:
	var tone := Color("8c826d").darkened(.14 * absf(sin(p.x + p.z)))
	var x := axes.x * 1.08
	var z := axes.z * .929
	var top := p + Vector3.UP * (.038 + .009 * cos(i * 1.84))
	# Missing slabs expose the weeds in the verge.
	if i % 11 != 4:
		_art.quad(top - x - z, top + x - z, top + x + z, top - x + z, tone)
		var outer := x if (p.x < 0 and p.z > -100) else -x
		var end := z if outer == x else -z
		_details.quad(
			top + outer + end,
			top + outer - end,
			p + outer - end + Vector3.DOWN * .04,
			p + outer + end + Vector3.DOWN * .04,
			tone.darkened(.38)
		)
		_details.tri(
			top - z + Vector3.UP * .003,
			top + axes.z * .28 + Vector3.UP * .003,
			top - axes.x * .061 + Vector3.UP * .003,
			tone.darkened(.39)
		)
	if i % 7 == 0:
		_details.sorrel(p + axes.z * .929, 1.63, i * .99)
