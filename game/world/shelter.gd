## Built once per design. Instances share meshes and collision shapes. A loot
## key combines the lot coordinates with the container name, never a node ID.
extends Node3D

const Geometry = preload("res://world/geometry.gd")
const SIGN = preload("res://fonts/Anton-Regular.ttf")
const PAINT := [
	Color("8d4a39"),
	Color("577573"),
	Color("af9865"),
	Color("b5a888"),
	Color("5c777b"),
	Color("91845d")
]
const WOOD := Color("594234")
const TRIM := Color("d7c7a4")
const IRON := Color("384747")
const RUST := Color("993f2c")
const PLASTER := Color("b6a785")

var _shell := Geometry.new()
var _inside := Geometry.new()
var _body: StaticBody3D
var _design := 0


func build(design: int) -> void:
	_design = design if design < 7 else 2
	_body = StaticBody3D.new()
	add_child(_body)
	if design == 6:
		_camp()
	else:
		_walls()
		_decay()
		if design == 7:
			_ruin()
		elif design < 3:
			_home()
		else:
			_shop()
	_shell.bake(self, true, true, 168)
	_inside.bake(self, true, false, 46)
	# Only mesh resources are needed after baking the reusable design.
	_shell = null
	_inside = null


func _block(p: Vector3, size: Vector3, yaw := 0.0) -> CollisionShape3D:
	var node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	node.shape = shape
	node.position = p
	node.rotation.y = yaw
	_body.add_child(node)
	return node


func _wall(p: Vector3, size: Vector3, tone: Color) -> void:
	_shell.box(p, size, tone)
	_block(p, size)


func _prop(key: String, foot: Vector3, factor: float, angle := 0.0, cache := "") -> void:
	var size := (
		_inside.supply(foot, angle, cache)
		if key == "box-large"
		else _inside.stamp(key, foot, factor, angle)
	)
	var shape := _block(foot + Vector3.UP * size.y * .5, size, angle)
	if _design != 6:
		# Baked contact patches ground furniture even with shadows disabled.
		_inside.box(
			Vector3(foot.x, .024, foot.z),
			Vector3(size.x + .06, .004, size.z + .07),
			Color("49392f"),
			Basis(Vector3.UP, angle)
		)
	if key.begins_with("bed"):
		shape.set_meta("field", "rest/Sleep until morning")
	if cache != "":
		shape.set_meta("cache", cache)


func _walls() -> void:
	var paint: Color = PAINT[_design]
	# Timber shell, sun-bleached siding, cut-out entrance and boarded windows.
	_shell.box(Vector3(0, -.055, 0), Vector3(10.2, .14, 10.2), WOOD)
	_shell.box(Vector3(0, 3.24, 0), Vector3(10.6, .22, 10.6), IRON)
	_wall(Vector3(0, 1.6, -5), Vector3(10, 3.2, .18), paint)
	_wall(Vector3(0, 2.82, 5), Vector3(10, .76, .18), paint)
	for side in [-1, 1]:
		_wall(Vector3(5 * side, 1.6, 0), Vector3(.2, 3.2, 10.1), paint)
		_wall(Vector3(3 * side, .51, 5), Vector3(4, 1.02, .18), paint)
		_wall(Vector3(1.44 * side, 1.73, 5), Vector3(.88, 1.42, .18), paint)
		_wall(Vector3(4.54 * side, 1.73, 5), Vector3(.92, 1.42, .18), paint)
		_block(Vector3(3 * side, 1.73, 5), Vector3(2.4, 1.42, .1))
		for y in [1.02, 2.44]:
			_shell.box(Vector3(3 * side, y, 5), Vector3(2.5, .12, .37), TRIM)
		for x in [1.88, 3, 4.08]:
			_shell.box(Vector3(x * side, 1.73, 5), Vector3(.09, 1.45, .25), TRIM)
		for i in 1 + (_design + int(side) + 1) % 3:
			_shell.box(
				Vector3(3 * side, 1.33 + i * .39, 5.19),
				Vector3(2.67, .16, .055),
				WOOD.lightened(.07 * i),
				Basis(Vector3.BACK, side * (.21 - .16 * i))
			)
		for x in [1.02, 4.94]:
			_shell.box(
				Vector3(x * side, 1.6 if x > 2 else 1.24, 5),
				Vector3(.13, 3.2 if x > 2 else 2.5, .28),
				TRIM
			)
		_shell.box(Vector3(4.89 * side, 1.53, 0), Vector3(.03, 3.06, 9.84), PLASTER)
		_shell.box(Vector3(4.85 * side, .13, 0), Vector3(.1, .24, 9.83), WOOD)
		for i in 12:
			_shell.box(
				Vector3(5.105 * side, .19 + .26 * i, 0),
				Vector3(.022, .032, 10.04),
				paint.darkened(.18)
			)
		_shell.box(Vector3(side * 3, .5, 5.105), Vector3(4, .17, .05), paint.darkened(.24))
	_shell.box(Vector3(0, 1.52, -4.89), Vector3(9.8, 3.04, .03), PLASTER)
	_shell.box(Vector3(0, 2.45, 5), Vector3(2.22, .16, .31), TRIM)
	# Hand-laid boards and exposed beams.
	for i in 25:
		_inside.box(
			Vector3(-4.8 + i * .4, .015, 0),
			Vector3(.393, .016, 9.8),
			Color("806047").darkened(.028 * ((i * 7) % 5))
		)
	for i in 6:
		_inside.box(Vector3(0, 3.04, 2 * i - 4.97), Vector3(9.86, .21, .16), WOOD)
	_shell.box(Vector3(0, .005, 7.65), Vector3(2.24, .026, 5.3), Color("91846c"))
	_shell.box(Vector3(0, .03, 5.49), Vector3(1.62, .03, .72), WOOD)
	for side in [-1, 1]:
		_wall(Vector3(side * 4.26, 1.39, 6.6), Vector3(.17, 2.78, .17), WOOD)
	_shell.box(Vector3(0, 2.78, 5.97), Vector3(9.1, .16, 2.47), IRON, Basis(Vector3.RIGHT, .077))
	_shell.box(Vector3(0, 2.66, 7.16), Vector3(9.12, .18, .16), TRIM)
	_shell.stamp("plant_bushDetailed", Vector3(5.03, 0, 5.74), 2.24)
	_shell.stamp("plant_bushDetailed", Vector3(-3.28, 0, 5.55), 1.58)
	# An abandoned yard with a gap at the lane.
	for x in [-8, 8]:
		for z in [-6, -3, 0, 3, 6]:
			_shell.box(Vector3(x, .69, z), Vector3(.15, 1.38, .15), WOOD)
		for y in [.48, 1.02]:
			_shell.box(Vector3(x, y, 0), Vector3(.11, .13, 12), WOOD.lightened(.1))
		_block(Vector3(x, .61, 0), Vector3(.16, 1.22, 12))
	_wall(Vector3(-6.02, .78, 7.84), Vector3(.14, 1.56, .14), WOOD)
	_shell.box(Vector3(-6.02, 1.52, 7.84), Vector3(.4, .36, .62), RUST)


func _decay() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 691 + _design
	for i in 42:
		var x := rng.randf_range(-4.78, 4.78)
		var p := Vector3(x, .027, rng.randf_range(-4.78, 4.78))
		var length := rng.randf_range(.04, .42)
		_inside.tri(p, p + Vector3(.027, 0, length * .6), p + Vector3(.008, 0, length), WOOD)
		if i % 7 == 0:
			_inside.box(
				p + Vector3.UP * .006,
				Vector3(.23, .004, .29),
				TRIM.darkened(.12 * i / 7),
				Basis(Vector3.UP, i)
			)
		# Chipped paint along the front sill and damp streaks high on the back wall.
		if absf(x) > 1.2:
			var chip := Vector3(x, rng.randf_range(.08, .73), 5.094)
			_shell.tri(
				chip,
				chip + Vector3(.022, length, 0),
				chip + Vector3(.15, .03, 0),
				WOOD.lightened(.11)
			)
		var stain := Vector3(x, 3.08, -4.869)
		_inside.tri(
			stain,
			stain + Vector3(.26, 0, 0),
			stain + Vector3(.12, -length * 2.8, 0),
			PLASTER.darkened(.17)
		)
	# A faded evacuation notice by the door and a crooked exterior light.
	for side in [-1, 1]:
		_shell.box(
			Vector3(side * 1.45, 1.69, 5.13),
			Vector3(.37, .53, .016),
			TRIM,
			Basis(Vector3.BACK, side * .086)
		)
		for i in 4:
			_shell.box(
				Vector3(side * 1.45, 1.86 - i * .08, 5.144),
				Vector3(.26, .025 if i else .08, .01),
				WOOD if i else RUST
			)
	_shell.box(Vector3(0, 2.59, 5.22), Vector3(.57, .14, .31), IRON)
	_shell.box(Vector3(0, 2.53, 5.29), Vector3(.42, .08, .15), TRIM)
	# A worn lane, irregular tufts and paint flakes around the entry.
	for i in 48:
		var side := -1 if i % 2 else 1
		var p := Vector3(side * rng.randf_range(1.24, 6.97), -.013, rng.randf_range(5.41, 9.86))
		for j in 4:
			var base := p + Vector3(j * .07, 0, j * .022)
			var blade := base + Vector3(rng.randf_range(-.18, .18), rng.randf_range(.13, .54), 0)
			_inside.tri(base, blade, base + Vector3(.054, 0, 0), Color("696335").darkened(.08 * j))
		var stone := Vector3(side * rng.randf_range(.1, 1.08), .019, p.z)
		_inside.tri(
			stone, stone + Vector3(.09, 0, .03), stone + Vector3(-.03, 0, .08), Color("6d604d")
		)


func _ruin() -> void:
	# Gutted shell, partially collapsed roof, no remaining furnishings.
	for i in 8:
		_shell.box(Vector3(-4.8 + i * 1.26, 3.63, 0), Vector3(.24, .32, 10.6), Color("322e2c"))
	for side in [-1, 1]:
		for i in 3:
			_shell.box(
				Vector3(3.0 * side, 1.62, 5.28 + i * .05),
				Vector3(2.7, .18, .08),
				Color("352d27"),
				Basis(Vector3.BACK, .45 - i * .42)
			)
		_inside.box(
			Vector3(3 * side, .21, -1.31),
			Vector3(.21, .23, 4.4),
			Color("38322c"),
			Basis(Vector3.UP, .42)
		)
	_shell.box(
		Vector3(0, 3.55, -2.6), Vector3(10.4, .21, 5.47), Color("43362c"), Basis(Vector3.RIGHT, .07)
	)
	for i in 15:
		var p := Vector3(4.4 * sin(i * 1.91), .05, 4.2 * cos(i * 2.57))
		_inside.box(p, Vector3(.43, .08, .89), IRON.darkened(.42), Basis(Vector3.UP, i))


func _home() -> void:
	for side in [-1, 1]:
		_shell.box(
			Vector3(2.71 * side, 4.17, 0),
			Vector3(5.76, .18, 11.06),
			Color("493e38"),
			Basis(Vector3.BACK, -side * .317)
		)
		_shell.tri(
			Vector3(-5.26 * side, 3.24, 5 * side),
			Vector3(0, 5.12, 5 * side),
			Vector3(5.26 * side, 3.24, 5 * side),
			PAINT[_design]
		)
		_shell.box(
			Vector3(2.71 * side, 4.16, 5.54),
			Vector3(5.77, .23, .14),
			TRIM,
			Basis(Vector3.BACK, -side * .317)
		)
	_shell.box(Vector3(-3.28, 4.33, -2.86), Vector3(.75, 3.1, .77), RUST)
	_shell.box(Vector3(-3.28, 5.92, -2.86), Vector3(.93, .17, .96), IRON)
	_shell.stamp("log_stack", Vector3(3, .01, 5.82), 2.48, PI / 2)
	var side := -1 if _design == 1 else 1
	# Family photographs above the desk. The cracked frames differ across homes.
	for i in 3:
		var center := Vector3(side * (1.68 + i * .74), 2.08 + .13 * (i % 2), -.785)
		var tilt := Basis(Vector3.BACK, .15 if i == _design else 0)
		_inside.box(center, Vector3(.58, .72, .05), WOOD, tilt)
		_inside.box(center + Vector3.BACK * .03, Vector3(.51, .65, .016), TRIM, tilt)
		_inside.box(
			center + Vector3.BACK * .047,
			Vector3(.43, .56, .02),
			PAINT[(i + _design) % 3].darkened(.22),
			tilt
		)
		_inside.box(
			center + Vector3.BACK * .068 + Vector3.DOWN * .14, Vector3(.38, .19, .013), IRON, tilt
		)
	_wall(Vector3(2.97 * side, 1.54, -.88), Vector3(3.91, 3.08, .16), PLASTER)
	_wall(Vector3(.98 * side, 1.54, -3.78), Vector3(.16, 3.08, 2.24), PLASTER)
	_prop("bedDouble" if _design == 2 else "bedSingle", Vector3(side * 3.42, .024, -3.53), 1.94)
	_prop("sideTableDrawers", Vector3(2.01 * side, .024, -4.51), 1.66, 0, "Nightstand")
	_inside.stamp("lampRoundTable", Vector3(2.01 * side, .669, -4.47), 1.47)
	_prop("kitchenFridge", Vector3(-4.22 * side, .025, -4.47), 2.14, 0, "Refrigerator")
	_prop("kitchenSink", Vector3(-3.24 * side, .025, -4.37), 2.11)
	_prop("kitchenCabinetDrawer", Vector3(-2.29 * side, .025, -4.37), 2.11, 0, "Kitchen drawers")
	_prop("kitchenStove", Vector3(-1.34 * side, .025, -4.37), 2.11)
	for x in [2.29, 3.24]:
		_inside.stamp("kitchenCabinetUpper", Vector3(-x * side, 1.65, -4.63), 2.12)
	_inside.stamp("can-open", Vector3(-2.38 * side, .98, -4.12), .54)
	_prop("table", Vector3(-3.32 * side, .025, -1.73), 2.12)
	_prop("chair", Vector3(-2.31 * side, .025, -1.45), 2.2, .94 * side)
	_inside.stamp("mug", Vector3(-3.21 * side, .722, -1.48), .56)
	_inside.stamp("rugRectangle", Vector3(2.47 * side, .03, 2.29), 1.85, PI / 2)
	_prop("loungeSofa", Vector3(4.33 * side, .025, 2.12), 2.1, -side * PI / 2)
	_prop("desk", Vector3(2.61 * side, .025, -.29), 2.01, 0, "Writing desk")
	_inside.stamp(
		"radio" if _design == 1 else "televisionVintage", Vector3(2.64 * side, .8, -.32), 1.78
	)
	_prop("bookcaseOpen", Vector3(-4.52 * side, .025, 2.13), 2.22, side * PI / 2)
	_inside.stamp("books", Vector3(-4.52 * side, 1.99, 2.1), 1.78)
	_inside.stamp("pottedPlant", Vector3(-3.71 * side, .024, 4.21), 1.94)
	_prop("box-large", Vector3(-2.28 * side, .03, 3.84), 2.3, PI / 2, "Supply crate")
	_inside.stamp("cardboardBoxOpen", Vector3(-2.41 * side, .03, 2.82), 1.74, .34)


func _shop() -> void:
	var color: Color = [RUST, Color("28655d"), Color("ac6c2f")][_design - 3]
	_shell.box(Vector3(0, 3.75, 5.14), Vector3(10.16, 1.26, .3), color)
	_shell.box(Vector3(0, 4.39, 5.14), Vector3(10.3, .11, .4), TRIM)
	var label := Label3D.new()
	label.text = ["ALDER  MARKET", "+   CLINIC", "POST   OFFICE"][_design - 3]
	label.font = SIGN
	label.font_size = 96
	label.pixel_size = .008
	label.modulate = TRIM
	label.outline_size = 0
	label.position = Vector3(0, 3.77, 5.32)
	label.visibility_range_end = 110
	add_child(label)
	for i in 14:
		_shell.box(
			Vector3(i * .65 - 4.22, 2.794, 6.12),
			Vector3(.65, .12, 2.32),
			TRIM if i % 2 else color,
			Basis(Vector3.RIGHT, .11)
		)
	_prop("kitchenFridge", Vector3(-4.1, .025, -4.46), 2.28, 0, "Refrigerator")
	for i in 4:
		_prop("bookcaseOpen", Vector3(-2.7 + i * 1.2, .03, -4.52), 2.38)
		for h in [.48, .92]:
			_inside.stamp("can", Vector3(-2.7 + i * 1.2, h, -4.37), .64)
	_prop(
		"box-large",
		Vector3(-2.1, .03, .71),
		2.72,
		PI / 2,
		["Produce crate", "Medical case", "Parcel bin"][_design - 3]
	)
	_prop("desk", Vector3(2.26, .025, .51), 2.22, 0, "Front desk")
	_inside.stamp("radio", Vector3(2.26, .894, .57), 1.71)
	_prop("kitchenCabinet", Vector3(3.69, .025, .51), 2.07, 0, "Store cabinet")
	_prop("chair", Vector3(2.2, .025, -.86), 2.3, PI)
	_prop("box-large", Vector3(3.86, .03, -3), 2.72, 0, "Supply crate")
	_inside.stamp("barrel", Vector3(-4.72, 0, 6.32), 3.2)


func _camp() -> void:
	_shell.stamp("tent_detailedOpen", Vector3(0, 0, 0), 4, PI)
	_block(Vector3(0, 1, 0), Vector3(3.25, 2, 2.33))
	_prop("box-large", Vector3(2.57, 0, 1.74), 2.5, PI / 2, "Camp trunk")
	_inside.stamp("campfire_logs", Vector3(0, 0, 3.76), 3.28)
	_shell.stamp("log_stack", Vector3(-2.52, 0, 1.46), 2.88)
	_shell.stamp("barrel", Vector3(-2.61, 0, -1.11), 3.14)
