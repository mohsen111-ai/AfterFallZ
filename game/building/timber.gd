## Geometry and solid bounds use the same local frame. A raised shutter
## retains a header and jambs, while the passage itself has no solid collider.
extends RefCounted

const Geo = preload("res://world/geometry.gd")
const Home = preload("res://building/homestead.gd")
const FRAME := Color("503929")
const CEDAR := Color("9d6949")
const DARK := Color("303638")
const STEEL := Color("506264")
const OXIDE := Color("a54b34")
const MARK := Color("edb554")
const SLATE := Color("736d62")
static var _meshes := {}


static func model(part: Dictionary) -> ArrayMesh:
	var broken: bool = part.hp == 0
	var signature := "%s%d%d%d" % [part.kind, part.tier, int(part.opened), int(broken)]
	if _meshes.has(signature):
		return _meshes[signature]
	var geo := Geo.new()
	match part.kind:
		"deck":
			geo.box(Vector3(0, -.22, 0), Vector3(2.99, .32, 2.99), FRAME)
			for i in 15:
				geo.box(
					Vector3(i * .2 - 1.4, -.04, 0),
					Vector3(.196, .08, 2.996),
					CEDAR.darkened(.045 * ((i * 7) % 5))
				)
			for z in [-1.39, 1.39]:
				for x in [-1.38, -.45, .45, 1.38]:
					geo.box(Vector3(x, .002, z), Vector3(.04, .006, .04), DARK)
		"roof":
			geo.box(Vector3(0, .06, 0), Vector3(2.997, .12, 2.997), DARK)
			for z in [-1.462, 1.462]:
				geo.box(Vector3(0, .086, z), Vector3(2.994, .186, .085), STEEL)
				geo.box(Vector3(0, .139, z), Vector3(2.994, .037, .093), OXIDE)
			for x in [-1.34, 0, 1.34]:
				geo.box(Vector3(x, -.06, 0), Vector3(.105, .12, 2.88), FRAME)
			for i in 15:
				var color := OXIDE if i in [1, 9, 10] else STEEL
				geo.box(Vector3(i * .2 - 1.4, .137, 0), Vector3(.199, .04, 2.997), color)
				geo.box(
					Vector3(i * .2 - 1.49, .163, 0),
					Vector3(.021, .045, 2.997),
					color.lightened(.11)
				)
		"door", "gate":
			_shutter(geo, part, broken)
		_:
			_wall(geo, part, broken)
	var surface := geo.mesh()
	_meshes[signature] = surface
	return surface


static func _shutter(geo: Geo, part: Dictionary, broken: bool) -> void:
	var standalone: bool = part.kind == "door"
	var height := Home.RISE if standalone else 2.39
	var width := 2.99 if standalone else 1.97
	for side in [-1, 1]:
		var w := width * .5 - .84
		geo.box(Vector3(side * (.84 + w * .5), height * .5, 0), Vector3(w, height, .173), FRAME)
		geo.box(Vector3(side * .87, height * .5, 0), Vector3(.105, height, .218), STEEL)
		if standalone:
			for i in 3:
				geo.box(
					Vector3(side * (1.034 + i * .17), 1.29, 0),
					Vector3(.164, 2.48, .186),
					CEDAR.darkened(i * .08)
				)
		for y in [.23, 1.27, 2.05]:
			geo.box(Vector3(side * .87, y, 0), Vector3(.11, .07, .23), MARK)
	geo.box(Vector3(0, (height + 2.15) * .5, 0), Vector3(width, height - 2.15, .226), DARK)
	for i in 9:
		geo.box(
			Vector3((i - 4) * .17, 2.263, 0),
			Vector3(.088, .148, .241),
			OXIDE if broken else MARK,
			Basis(Vector3.BACK, -.49)
		)
	if not part.opened and not broken:
		geo.box(Vector3(0, 1.08, 0), Vector3(1.68, 2.15, .084), DARK)
		for i in 12:
			geo.box(
				Vector3(0, .09 + i * .18, 0),
				Vector3(1.67, .17, .108),
				STEEL.lightened(.022 * (i % 4))
			)
		for z in [-.085, .085]:
			geo.box(Vector3(0, .95, z), Vector3(.51, .21, .082), DARK)
			geo.box(Vector3(0, .965, z * 1.51), Vector3(.31, .052, .039), MARK)
			geo.box(Vector3(0, .115, z), Vector3(1.68, .16, .026), OXIDE)
	_reinforce(geo, part, width, standalone)


static func _wall(geo: Geo, part: Dictionary, broken: bool) -> void:
	var height := 1.25 if part.kind == "fence" else Home.RISE
	for x in [-1.404, 1.404]:
		geo.box(Vector3(x, height * .5, 0), Vector3(.18, height, .193), FRAME)
		geo.box(Vector3(x, height - .11, 0), Vector3(.196, .17, .214), DARK)
	for i in 12:
		var x := (i - 5.5) * .22
		var color := CEDAR.darkened(.05 * ((i * 3) % 5))
		if broken and absf(x) < .97:
			continue
		if part.kind == "window" and absf(x) < .86:
			geo.box(Vector3(x, .53, 0), Vector3(.217, 1.06, .11), color)
			geo.box(Vector3(x, 2.32, 0), Vector3(.217, .46, .11), color)
		else:
			geo.box(Vector3(x, height * .5, 0), Vector3(.216, height - .03, .117), color)
	if part.kind == "window" and not broken:
		for y in [1.055, 2.09]:
			geo.box(Vector3(0, y, 0), Vector3(1.99, .083, .259), FRAME)
		for x in [-.85, 0, .85]:
			geo.box(Vector3(x, 1.59, 0), Vector3(.061, 1.07, .143), DARK)
	if not broken:
		for y in [.19, height - .21]:
			geo.box(Vector3(0, y, 0), Vector3(2.83, .119, .17), FRAME)
			for x in [-1.24, 1.24]:
				geo.box(Vector3(x, y, 0), Vector3(.048, .048, .191), STEEL)
		if part.kind == "wall":
			geo.box(
				Vector3(0, 1.29, 0),
				Vector3(3.21, .123, .178),
				FRAME.lightened(.08),
				Basis(Vector3.BACK, .677)
			)
	_reinforce(geo, part, 2.99, true)


static func _reinforce(geo: Geo, part: Dictionary, width: float, wide: bool) -> void:
	if not part.tier:
		return
	var high := 1.25 if part.kind == "fence" else 2.34
	for side in [-1, 1]:
		var x: float = side * (width * .5 - (.195 if wide else .088))
		for i in 4:
			geo.box(
				Vector3(x, .11 + i * .22, 0),
				Vector3(.38 if wide else .194, .213, .32),
				SLATE.lightened(.04 * ((i + side + 2) % 3))
			)
		if part.tier == 2:
			geo.box(Vector3(x, high * .5, 0), Vector3(.147, high, .345), STEEL)
			for y in [.11, high - .15]:
				geo.box(Vector3(x, y, 0), Vector3(.163, .095, .363), OXIDE)
	if part.tier == 2 and not part.opened and part.hp > 0:
		geo.box(Vector3(0, .51, 0), Vector3(width - .3, .43, .204), STEEL)
		for y in [.37, .65]:
			geo.box(Vector3(0, y, 0), Vector3(width - .3, .052, .225), DARK)


static func build(part: Dictionary, id: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = part.at
	body.rotation.y = part.yaw
	body.set_meta("piece", id)
	match part.kind:
		"deck":
			body.set_meta("floor_tile", true)
			_box(body, id, Vector3(0, -.16, 0), Vector3(3, .32, 3))
		"roof":
			_box(body, id, Vector3(0, .035, 0), Vector3(3, .22, 3))
		_:
			var height := (
				1.25 if part.kind == "fence" else (2.39 if part.kind == "gate" else Home.RISE)
			)
			var width := 1.97 if part.kind == "gate" else 3.0
			if part.opened or part.hp == 0:
				for side in [-1, 1]:
					var w := width * .5 - .81
					_box(
						body,
						id,
						Vector3(side * (.81 + w * .5), height * .5, 0),
						Vector3(w, height, .205)
					)
				if part.kind in ["door", "gate"]:
					_box(
						body,
						id,
						Vector3(0, (height + 2.15) * .5, 0),
						Vector3(1.7, height - 2.15, .21)
					)
				var trigger := StaticBody3D.new()
				trigger.collision_layer = 4
				trigger.collision_mask = 0
				body.add_child(trigger)
				_box(trigger, id, Vector3(0, height * .5, 0), Vector3(1.63, height, .06))
			elif part.kind == "window":
				_box(body, id, Vector3(0, .54, 0), Vector3(3, 1.08, .18))
				_box(body, id, Vector3(0, 2.32, 0), Vector3(3, .52, .18))
				for x in [-1.18, 1.18]:
					_box(body, id, Vector3(x, 1.58, 0), Vector3(.64, 1, .18))
			else:
				_box(body, id, Vector3(0, height * .5, 0), Vector3(width, height, .19))
	return body


static func _box(body: StaticBody3D, id: String, at: Vector3, size: Vector3) -> void:
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = size
	hit.position = at
	hit.set_meta("field", id)
	body.add_child(hit)
