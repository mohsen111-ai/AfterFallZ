## Six buildings sharing the district's doorway, search keys and salvage rules.
## Local +Z faces the street. Floor heights include the finished wood surface.
extends "res://world/shelter.gd"

const WALKUP := 11
const ESTATE := 12
const RANGER := 13
const DEPOT := 14
const STUDIO := 15
const PUMP := 16
const H := 3.2
const SLATE := Color("354146")
const BRICK := Color("864e3b")
const OCHRE := Color("ba8854")
const INK := Color("1f3034")
const FINISH := [BRICK, Color("b2a58b"), Color("546253"), Color("707575"), Color("597578"), OCHRE]


func _paint() -> Color:
	return FINISH[_style - WALKUP]


func build(design: int) -> void:
	_style = design
	_design = (design - WALKUP) % 3
	_body = StaticBody3D.new()
	add_child(_body)
	_walls(true)
	if design != PUMP:
		_decay()
	match design:
		WALKUP:
			_apartments()
		ESTATE:
			_estate()
		RANGER:
			_loft()
		DEPOT:
			_depot()
		STUDIO:
			_studio()
		PUMP:
			_cellar()
	_yard()
	_finish(design)


func _slab(x1: float, x2: float, z1: float, z2: float, y: float, tint := WOOD) -> void:
	var p := Vector3((x1 + x2) * .5, y - .085, (z1 + z2) * .5)
	var size := Vector3(x2 - x1, .17, z2 - z1)
	_wall(p, size, tint)
	# Occlude only the actual solid parts, never a stair opening.
	if y >= H:
		var slab := BoxOccluder3D.new()
		slab.size = size - Vector3(.05, .065, .05)
		var node := OccluderInstance3D.new()
		node.occluder = slab
		node.position = p
		add_child(node)


func _flight(x: float, bottom: float, from: float, to: float, rise: float, width: float) -> void:
	# One flush collision ramp under the nosings, allowing both walkers and
	# infected to climb without discrete step impulses.
	var length := from - to
	var center := Vector3(x, bottom + rise * .5, (from + to) * .5)
	var angle := atan2(rise, length)
	var normal := Vector3.UP.rotated(Vector3.RIGHT, angle)
	var ramp := _block(center - normal * .065, Vector3(width, .13, Vector2(length, rise).length()))
	ramp.rotation.x = angle
	var n := ceili(rise / .19)
	for i in n:
		var p := Vector3(x, bottom + rise * (i + .5) / n, from - length * (i + .5) / n)
		_inside.box(p, Vector3(width, .18, length / n + .01), WOOD.lightened((i % 3) * .027))
		_inside.box(p + Vector3(0, .089, length / n * .45), Vector3(width, .049, .06), OCHRE)
		if i % 3 == 0:
			_inside.box(p + Vector3(-signf(x) * width * .46, .55, 0), Vector3(.058, 1, .058), IRON)
	var rail := _block(
		center + Vector3(-signf(x) * width * .47, .69, 0),
		Vector3(.075, .85, Vector2(length, rise).length())
	)
	rail.rotation.x = angle
	_inside.beam(
		center + Vector3(-signf(x) * width * .47, 1, 0) + Vector3(0, -rise * .5, length * .5),
		center + Vector3(-signf(x) * width * .47, 1, 0) + Vector3(0, rise * .5, -length * .5),
		.06,
		TRIM,
		.06,
		4
	)


func _stairs(level: int) -> void:
	var y := level * H
	var s := 1. if level == 1 else -1.
	_slab(-5. if s > 0 else -2.88, 2.88 if s > 0 else 5., -5., 5., y)
	_slab(3.94 * s - 1.06, 3.94 * s + 1.06, -5., -2.7, y)
	_slab(3.94 * s - 1.06, 3.94 * s + 1.06, 2.79, 5., y)
	_flight(3.91 * s, y - H, 2.73, -2.72, H, 1.96)
	_wall(Vector3(2.88 * s, y + .52, .03), Vector3(.09, 1.04, 5.46), WOOD)
	_wall(Vector3(3.91 * s, y + .52, 2.79), Vector3(2., 1.04, .09), WOOD)
	_trim.box(Vector3(2.88 * s, y + 1.06, .03), Vector3(.16, .11, 5.58), TRIM)
	# No solid wall across the lower landing.
	_block(Vector3(2.88 * s, y - H + 1.38, .05), Vector3(.09, 2.76, 5.35))
	_inside.box(Vector3(2.88 * s, y - H + 1.38, .05), Vector3(.09, 2.76, 5.35), PLASTER)


func _storey(level: int, balcony: bool) -> void:
	var y := H * level
	_stairs(level)
	_wall(Vector3(0, y + 1.6, -5), Vector3(10., H, .18), _paint())
	for side in [-1., 1.]:
		var x: float = side * 5
		_block(Vector3(x, y + 1.6, 0), Vector3(.19, H, 10.))
		for pair in [Vector2(.52, 1.04), Vector2(2.87, .66)]:
			_shell.box(Vector3(x, y + pair.x, 0), Vector3(.21, pair.y, 10.), _paint())
		for z in [-4., 0., 4.]:
			_shell.box(Vector3(x, y + 1.79, z), Vector3(.21, 1.5, 2.), _paint())
		for z in [-2., 2.]:
			_shell.box(Vector3(x, y + 1.79, z), Vector3(.32, 1.5, .086), TRIM)
			_shell.box(Vector3(x, y + 1.04, z), Vector3(.39, .114, 2.26), TRIM)
		_wall(Vector3(side * 3., y + .52, 5), Vector3(4., 1.04, .2), _paint())
		_block(Vector3(side * 3., y + 1.79, 5), Vector3(4., 1.5, .12))
		for offset in [1.41, 4.58]:
			_shell.box(Vector3(side * offset, y + 1.79, 5), Vector3(.84, 1.5, .2), _paint())
		_shell.box(Vector3(side * 3., y + 1.83, 5), Vector3(.108, 1.62, .36), TRIM)
		_shell.box(Vector3(side * 3., y + 1., 5), Vector3(2.64, .15, .51), TRIM)
		_shell.box(Vector3(side * 4.92, y + 1.61, 5), Vector3(.19, H, .27), TRIM)
		# Teeth of glass still caught in the upper sash.
		for i in 6:
			var p := Vector3(side * (1.86 + i * .37), y + 2.54, 5.04)
			_trim.tri(
				p,
				p + Vector3(.123 * side, -.11 - .26 * absf(sin(i * 43.)), 0),
				p + Vector3(.26 * side, 0, 0),
				Color("839794")
			)
	_wall(Vector3(0, y + 2.87, 5), Vector3(10., .66, .2), _paint())
	_shell.box(Vector3(0, y - .09, 5.1), Vector3(10.63, .16, .36), SLATE)
	if balcony:
		_slab(-4.61, 4.61, 5., 7., y)
		_wall(Vector3(0, y + .55, 6.97), Vector3(9.18, .11, .12), IRON)
		_block(Vector3(0, y + .58, 6.97), Vector3(9.18, 1.16, .1))
		for s in [-1., 1.]:
			_wall(Vector3(s * 4.57, y + .57, 6), Vector3(.09, 1.14, 2.), WOOD)
		_shell.box(Vector3(0, y + 1.11, 6.97), Vector3(9.32, .12, .16), TRIM)
		for i in 23:
			_shell.box(Vector3(-4.46 + i * .402, y + .55, 6.97), Vector3(.063, 1.1, .072), IRON)
		_trim.stamp("chair", Vector3(-3.56, y, 6.16), 2.14, .77)
		_trim.stamp("pottedPlant", Vector3(3.9, y, 6.24), 2.54)
	else:
		_wall(Vector3(0, y + 1.27, 5), Vector3(2., 2.54, .2), _paint())


func _gable(y: float, rise: float, color: Color) -> void:
	for sign0 in [-1., 1.]:
		var tilt: float = -sign0 * atan2(rise, 5.62)
		var slope := Vector3(Vector2(5.62, rise).length() + .09, .2, 11.5)
		var p := Vector3(sign0 * 2.81, y + rise * .5, 0)
		_shell.box(p, slope, color, Basis(Vector3.BACK, tilt))
		var sheet := _block(p, slope)
		sheet.rotation.z = tilt
		var a := Vector3(-5.62 * sign0, y, 5.02 * sign0)
		var peak := Vector3(0, y + rise, a.z)
		var corner := Vector3(-a.x, y, a.z)
		_shell.tri(a, peak, corner, _paint())
		_shell.tri(corner, peak, a, WOOD)
		var vent := Vector3(0, y + rise * .38, a.z + sign0 * .06)
		_shell.box(vent, Vector3(1.13, .62, .11), SLATE)
		for j in 4:
			_trim.box(
				vent + Vector3(0, .225 - j * .15, sign0 * .086), Vector3(1.22, .047, .11), TRIM
			)
		_block(Vector3(0, y + .84, a.z), Vector3(6.5, 1.68, .1))
		_shell.beam(a, Vector3(0, y + rise, a.z), .107, TRIM, .107, 4)
		_shell.beam(Vector3(-a.x, y, a.z), Vector3(0, y + rise, a.z), .107, TRIM, .107, 4)


func _signboard(text: String, at: Vector3, width: float, tone: Color) -> void:
	_shell.box(at, Vector3(width, .72, .16), tone)
	var label := Label3D.new()
	label.font = SIGN
	label.text = text
	label.font_size = 84
	label.pixel_size = .0053
	label.outline_size = 0
	label.modulate = TRIM
	label.position = at + Vector3.BACK * .091
	label.visibility_range_end = 52
	add_child(label)


func _kitchen(x: float, z: float, y := .024) -> void:
	_prop("kitchenFridge", Vector3(x, y, z), 2.2, 0, "Refrigerator")
	_prop("kitchenSink", Vector3(x + 1, y, z), 2.18)
	_prop("kitchenCabinetDrawer", Vector3(x + 1.97, y, z), 2.2, 0, "Kitchen drawers")
	_prop("kitchenStove", Vector3(x + 2.94, y, z), 2.16)
	# Tiled splashback with a missing corner and the last mugs on the counter.
	for i in 12:
		for j in 3:
			if i == _style % 12 and j == 1:
				continue
			var pos := Vector3(x + .63 + i * .246, y + 1.139 + .23 * j, -4.843)
			_inside.quad(
				pos + Vector3(-.119, -.11, 0),
				pos + Vector3(-.119, .11, 0),
				pos + Vector3(.119, .11, 0),
				pos + Vector3(.119, -.11, 0),
				Color("769189") if j == 2 else TRIM
			)
	for j in 2:
		_inside.stamp("kitchenCabinetUpper", Vector3(x + 1.03 + .989 * j, y + 1.76, -4.621), 2.22)
	_inside.box(Vector3(x + 2.94, y + 1.97, -4.553), Vector3(.92, .15, .63), IRON)
	_inside.box(Vector3(x + 2.94, y + 2.56, -4.695), Vector3(.41, 1.08, .29), SLATE)
	_inside.stamp("mug", Vector3(x + 1.84, y + .996, z + .18), .54)
	_inside.stamp("can-open", Vector3(x + 2.07, y + .997, z - .03), .51)


func _desk(p: Vector3) -> void:
	_prop("desk", p, 2.07, 0, "Writing desk")
	_inside.stamp("radio", p + Vector3(.29, .789, 0), 1.86)
	_inside.stamp("books", p + Vector3(-.38, .79, .084), .91)
	_prop("chair", p + Vector3(.31, 0, 1.08), 2.2, PI - .37)


func _bed(p: Vector3, twin: bool) -> void:
	_prop("bedSingle" if twin else "bedDouble", p, 2.04)
	_prop("sideTableDrawers", p + Vector3(1.57, 0, -.78), 1.87, 0, "Nightstand")
	_inside.stamp("lampRoundTable", p + Vector3(1.57, .718, -.78), 1.51)
	_inside.stamp("rugRectangle", p + Vector3(.49, .026, 2.12), 2.24)


func _letter(key: String, p: Vector3) -> void:
	_inside.box(p, Vector3(.56, .71, .036), TRIM, Basis(Vector3.BACK, .07))
	for i in 6:
		_inside.box(
			p + Vector3(-.027, .21 - i * .075, .024),
			Vector3(.3 if i else .42, .026, .014),
			RUST if not i else WOOD
		)
	_block(p, Vector3(.63, .79, .065)).set_meta("field", key + "/Read note")


func _apartments() -> void:
	_storey(1, true)
	_storey(2, false)
	_slab(-5.27, 5.27, -5.34, 5.38, 9.65, SLATE)
	for s in [-1., 1.]:
		_shell.box(Vector3(s * 5., 9.83, 0), Vector3(.26, .69, 10.), BRICK)
		_shell.box(Vector3(0, 9.83, s * 5.), Vector3(10.28, .69, .27), BRICK)
		_shell.box(Vector3(0, 10.21, s * 5.), Vector3(10.54, .13, .41), TRIM)
	_shell.box(Vector3(-2.41, 10.05, -2.16), Vector3(3., 1.2, 2.35), IRON)
	_signboard("ALDER   /   FLATS", Vector3(0, 2.71, 5.29), 4.56, INK)
	_kitchen(-4.19, -4.39)
	_wall(Vector3(-3., 1.54, -1.22), Vector3(3.86, 3.06, .16), PLASTER)
	_prop("loungeSofa", Vector3(-4.09, .026, 1.76), 2.27, PI / 2)
	_prop("table", Vector3(-2.27, .027, 1.5), 1.72, PI / 2)
	_inside.stamp("books", Vector3(-2.18, .593, 1.29), 2.26, .43)
	_inside.stamp("mug", Vector3(-2.28, .593, 1.97), .61)
	_inside.stamp("pottedPlant", Vector3(-4.53, .029, 4.29), 2.14)
	_inside.stamp("rugRectangle", Vector3(-2.31, .032, 1.79), 1.86, PI / 2)
	for j in 2:
		var pic := Vector3(-4.22 + j * .58, 1.91, -1.081)
		var turn := Basis(Vector3.BACK, .13 if j == 1 else 0.)
		_inside.box(pic, Vector3(.53, .62, .061), WOOD, turn)
		_inside.box(pic + Vector3.BACK * .041, Vector3(.464, .53, .026), Color("829997"), turn)
		Evacuation.photograph(_inside, pic, turn, j)
	_letter("flats", Vector3(-2.56, 1.58, -1.11))
	# The second flat was used as a radio room.
	_desk(Vector3(-.78, H + .015, -4.39))
	_prop("box-large", Vector3(1.76, H + .016, 3.66), 1., .23, "Supply crate")
	_prop("bookcaseOpen", Vector3(-4.21, H + .018, -4.56), 2.5)
	_inside.stamp("books", Vector3(-4.14, H + 2.23, -4.56), 1.6)
	_wall(Vector3(-.91, H + 1.5, .6), Vector3(.16, 3, 4.77), PLASTER)
	_prop("bedSingle", Vector3(-1.89, H + .014, .11), 2.05)
	_bed(Vector3(-1.48, 2 * H + .02, -3.59), true)
	_prop("bedSingle", Vector3(2.76, 2 * H + .02, -3.48), 2.)
	_wall(Vector3(.28, 2 * H + 1.55, 1.51), Vector3(4.62, 3.07, .14), Color("627676"))
	for i in 4:
		_inside.stamp(
			"cardboardBoxOpen",
			Vector3(3.64 - 1.13 * (i % 2), 2 * H + .015, 4.21 - floori(i / 2.)),
			1.51,
			.21 * i
		)
	_inside.stamp("rugRectangle", Vector3(.06, 2 * H + .027, 3.14), 2.47)


func _estate() -> void:
	_storey(1, true)
	_slab(-5.2, 5.2, -5.33, 5.33, 6.4)
	_gable(6.4, 2.92, Color("4f3935"))
	# Sunrooms on both sides flank the stone portico. Each opens to the garden.
	for s in [-1., 1.]:
		var x: float = s * 7.2
		_wall(Vector3(x, 1.81, -4), Vector3(4.45, 3.62, .2), _paint())
		var outer: float = s * 9.32
		_block(Vector3(outer, 1.81, -.5), Vector3(.23, 3.62, 7.2))
		for a in [-1., 1.]:
			_shell.box(Vector3(outer, 1.81 + a * 1.39, -.5), Vector3(.23, .84, 7.2), _paint())
			_shell.box(Vector3(outer, 1.81, -.5 + a * 2.95), Vector3(.23, 1.94, 1.3), _paint())
			_shell.box(Vector3(outer, 1.81 + a * .97, -.5), Vector3(.45, .12, 4.86), TRIM)
		for k in range(-2, 3):
			_shell.box(Vector3(outer, 1.81, -.5 + k * 1.15), Vector3(.31, 1.97, .14), TRIM)
		_slab(x - 2.22, x + 2.22, -4.12, 3.23, .022)
		_wall(Vector3(x, 3.7, -.41), Vector3(4.86, .21, 7.66), SLATE)
		for j in [-1., 1.]:
			_wall(Vector3(x + j * 1.64, 1.76, 3.09), Vector3(1., 3.52, .29), _paint())
		_wall(Vector3(x, 3.05, 3.1), Vector3(2.29, 1.04, .29), _paint())
		_shell.box(Vector3(x, 3.85, 3.22), Vector3(4.94, .19, .44), TRIM)
		if s < 0:
			_prop("loungeSofa", Vector3(x, .025, -3.23), 2.25)
			_prop("table", Vector3(x, .025, -1.39), 2.4)
			_inside.stamp("pottedPlant", Vector3(x, .826, -1.39), 2.)
			_prop("chair", Vector3(x - .17, .025, -.37), 2.29, .53)
			_inside.stamp("rugRectangle", Vector3(x, .034, .35), 2.)
		else:
			_prop("bookcaseOpen", Vector3(x + 1.49, .025, -1.44), 2.58, -PI / 2)
			for j in 3:
				_inside.stamp("books", Vector3(x + 1.41, .46 + j * .54, -1.46), 1.29, PI / 2)
			_prop("chair", Vector3(x - 1.39, .025, -.37), 2.29, 1.39)
		for u in [1.68, 4.36]:
			_wall(Vector3(s * u, 1.53, 6.48), Vector3(.34, 3.06, .34), TRIM)
			_shell.box(Vector3(s * u, .34, 6.48), Vector3(.52, .68, .52), SLATE)
			_shell.box(Vector3(s * u, 2.86, 6.48), Vector3(.54, .29, .54), SLATE)
		_shell.box(Vector3(s * 4.61, 6.15, -1.84), Vector3(.82, 4.46, .89), BRICK)
		_shell.box(Vector3(s * 4.61, 8.34, -1.84), Vector3(1., .29, 1.08), IRON)
	_kitchen(-4.16, -4.37)
	_prop("table", Vector3(-2.61, .025, .56), 2.59, PI / 2)
	for i in 4:
		_prop(
			"chair",
			Vector3(-3.71 + (i % 2) * 2.16, .025, .04 + floori(i / 2.) * 1.14),
			2.44,
			PI / 2 - i % 2 * PI
		)
		_inside.stamp("mug", Vector3(-2.95 + .68 * (i % 2), .88, .14 + floori(i / 2.) * .87), .51)
	_bed(Vector3(-3.37, H + .024, -3.39), false)
	_desk(Vector3(-2.09, H + .024, .16))
	_wall(Vector3(-2.87, H + 1.51, -.67), Vector3(4., 3., .17), PLASTER)
	_letter("estate", Vector3(-2.16, H + 1.59, -.557))
	_prop("box-large", Vector3(7.1, .024, -3.31), 1., -.37, "Supply crate")
	_inside.stamp("rugRectangle", Vector3(.26, H + .025, 3.65), 2.07)


func _loft() -> void:
	_stairs(1)
	# A steep, habitable attic with a ridge above the head of the stairs.
	for s in [-1., 1.]:
		# Wide attic casements under the ridge.
		var wall := Vector3(0, H + 1.25, s * 5.)
		_block(wall, Vector3(10., 2.5, .17))
		for side in [-1., 1.]:
			_shell.box(wall + Vector3(side * 3.18, 0, 0), Vector3(3.64, 2.5, .17), _paint())
			_shell.box(wall + Vector3(0, side * 1., 0), Vector3(2.72, .5, .17), _paint())
			_shell.box(wall + Vector3(0, side * .75, 0), Vector3(3., .12, .46), TRIM)
		for k in range(-2, 3):
			_shell.box(wall + Vector3(k * .68, 0, 0), Vector3(.089, 1.52, .34), TRIM)
		_wall(Vector3(s * 5, H + 1.25, 0), Vector3(.2, 2.5, 10.), _paint())
		for i in 7:
			_trim.box(Vector3(s * 5.12, H + .2 + .332 * i, 0), Vector3(.09, .075, 9.9), WOOD)
		_shell.box(Vector3(s * 4.91, H + 1.25, 5.15), Vector3(.28, 2.56, .28), WOOD)
	_gable(H + 2.5, 3.61, Color("4a4944"))
	for z in [-4.46, -.12, 3.56]:
		_inside.box(Vector3(0, 5.64, z), Vector3(9.87, .24, .22), WOOD)
	_inside.box(Vector3(-3.11, 4.84, 4.84), Vector3(1.92, .83, .074), Color("705139"))
	_garage()
	_kitchen(-4.18, -4.38)
	_wall(Vector3(-3.43, 1.49, -2.42), Vector3(3.04, 2.97, .19), WOOD)
	_desk(Vector3(-3.59, .023, -1.71))
	_letter("warden", Vector3(-3.42, 1.68, -2.29))
	_bed(Vector3(-2.86, H + .015, -3.35), true)
	for i in 3:
		_prop("bookcaseOpen", Vector3(-4.58, H + .01, .71 + i * 1.08), 2.12, PI / 2)
	_inside.stamp("log_stack", Vector3(-2.92, .023, 6.51), 3.21)
	_prop("box-large", Vector3(7.26, .026, -3.59), 1., .28, "Supply crate")


func _garage() -> void:
	_slab(5., 9.42, -4.39, 4.59, .017, Color("827e70"))
	_wall(Vector3(7.21, 1.65, -4.35), Vector3(4.47, 3.3, .18), SLATE)
	_wall(Vector3(9.39, 1.65, .11), Vector3(.2, 3.3, 9.), _paint())
	_wall(Vector3(7.21, 3.35, .08), Vector3(4.89, .2, 9.54), IRON)
	for i in 4:
		_wall(Vector3(7.21, 3.13 - i * .191, 4.58), Vector3(4.4, .18, .13), Color("7e827a"))
	_prop("barrel", Vector3(8.62, .024, -2.18), 3.04)
	_prop("table", Vector3(5.82, .023, -1.38), 2., PI / 2)
	_inside.stamp("can", Vector3(5.77, .678, -1.19), 1.1)


func _depot() -> void:
	_garage()
	# A clerestory above the loading hall and a fenced dispatch room.
	for s in [-1., 1.]:
		_wall(Vector3(s * 5, 4.31, 0), Vector3(.18, 2.26, 10.), SLATE)
		_wall(Vector3(0, 4.31, s * 5), Vector3(10., 2.26, .18), _paint())
		for j in 8:
			var p := Vector3(j * 1.21 - 4.23, 4.58, s * 5.13)
			_shell.box(p, Vector3(1.17, 1.05, .09), IRON)
			_shell.box(p + Vector3.BACK * s * .063, Vector3(1.06, .92, .04), Color("465860"))
	_gable(5.42, 1.62, SLATE)
	_signboard("RIDGE   FREIGHT", Vector3(0, 3.51, 5.22), 5.37, RUST)
	for z in [-3.81, -.31, 3.58]:
		_inside.box(Vector3(0, 4.62, z), Vector3(10., .21, .16), IRON)
		for s in [-1., 1.]:
			_inside.beam(Vector3(4.64 * s, 4.59, z), Vector3(0, 6.67, z), .14, IRON, .14, 4)
	for x in [-4.19, -2.79]:
		for z in [-3.4, -1.56, .28]:
			_prop("bookcaseOpen", Vector3(x, .024, z), 3.69, PI / 2)
			_inside.stamp("cardboardBoxOpen", Vector3(x, 3.28, z), 1.94, z)
	_wall(Vector3(1.34, 1.47, -2.88), Vector3(.17, 2.94, 4.14), PLASTER)
	_wall(Vector3(4.13, 1.47, -.83), Vector3(1.72, 2.94, .17), PLASTER)
	_desk(Vector3(2.43, .024, -4.31))
	_letter("freight", Vector3(2.3, 1.63, -4.805))
	_prop("sideTableDrawers", Vector3(4.14, .024, -4.44), 1.88, 0, "Nightstand")
	_prop("kitchenFridge", Vector3(4.16, .024, 3.47), 2., -PI / 2, "Refrigerator")
	_prop("kitchenCabinetDrawer", Vector3(4.21, .024, 2.37), 2.1, -PI / 2, "Kitchen drawers")
	_prop("box-large", Vector3(7.28, .018, .42), 1., .11, "Supply crate")
	for i in 3:
		_prop("barrel", Vector3(-4.21 + i * .83, .025, 3.57), 2.86)


func _studio() -> void:
	_storey(1, false)
	_slab(-5.38, 5.38, -5.27, 5.27, H * 2, SLATE)
	_signboard("LETTERPRESS", Vector3(0, 3.05, 5.33), 4.83, INK)
	for i in 13:
		_shell.box(
			Vector3(-4.5 + .75 * i, 2.49, 5.93),
			Vector3(.75, .08, 1.72),
			TRIM if i % 2 else RUST,
			Basis(Vector3.RIGHT, .22)
		)
	for x in [-4.19, -3.05, -1.91]:
		_prop("bookcaseOpen", Vector3(x, .024, -4.42), 2.56)
		for j in 3:
			_inside.stamp("books", Vector3(x, .46 + .54 * j, -4.31), 1.46)
	_desk(Vector3(-2.9, .024, 1.09))
	_wall(Vector3(-2.89, .54, .54), Vector3(3.96, 1.08, .18), WOOD)
	_prop("box-large", Vector3(-4.05, .028, 3.66), 1., -.03, "Supply crate")
	_kitchen(-.78, -4.35, H + .024)
	_bed(Vector3(-3.63, H + .024, -3.33), true)
	_wall(Vector3(-1.42, H + 1.48, -2.68), Vector3(.21, 2.96, 4.5), PLASTER)
	_prop("loungeSofa", Vector3(-3.96, H + .02, 2.09), 2.2, PI / 2)
	_letter("press", Vector3(-2.16, 1.81, -4.08))


func _cellar() -> void:
	# Local x = -3..2, z = -2..3 maps to Atlas.CELLAR at the pump house.
	_slab(-5.1, -2.8, -5.1, 5.1, .022)
	_slab(-1.09, 5.1, -5.1, 5.1, .022)
	_slab(-2.8, -1.09, -5.1, -1.84, .022)
	_slab(-2.8, -1.09, 1.79, 5.1, .022)
	_slab(-3.01, 2.01, -2.01, 3.01, -2.64, SLATE)
	_wall(Vector3(-3.02, -1.32, .5), Vector3(.15, 2.65, 5.2), IRON)
	_wall(Vector3(2.02, -1.32, .5), Vector3(.15, 2.65, 5.2), IRON)
	for z in [-2.04, 3.04]:
		_wall(Vector3(-.5, -1.32, z), Vector3(5.2, 2.65, .16), Color("706b5d"))
	_flight(-1.95, -2.64, 1.71, -1.73, 2.682, 1.61)
	for x in [-2.83, -1.04]:
		_wall(Vector3(x, .48, 0), Vector3(.089, .96, 3.69), WOOD)
	_wall(Vector3(-1.94, .48, 1.84), Vector3(1.82, .96, .08), WOOD)
	_prop("box-large", Vector3(.89, -2.62, -.97), 1., .05, "Supply crate")
	_letter("pump", Vector3(.94, -1.26, -1.92))
	for j in 3:
		_prop("barrel", Vector3(1.27, -2.63, .3 + j * .86), 2.69)
		_inside.beam(
			Vector3(1.79, -2.1, .39 + j * .86), Vector3(1.79, -.23, .39 + j * .86), .086, RUST
		)
	_kitchen(-.31, -4.37)
	_bed(Vector3(2.09, .023, -1.22), true)
	_wall(Vector3(2.99, 1.48, 1.), Vector3(3.88, 2.96, .16), PLASTER)
	_desk(Vector3(2.66, .024, 1.52))
	_slab(-5.24, 5.24, -5.24, 5.24, H, SLATE)
	_gable(H, 1.97, Color("574234"))
	_porch()


func _yard() -> void:
	# A sealed service door on the garden side. The street entrance stays open.
	var rear := Vector3(-1.96 if _style % 2 else 1.1, 1.16, -5.13)
	_trim.box(rear, Vector3(1.45, 2.32, .12), TRIM)
	_trim.box(rear + Vector3.FORWARD * .08, Vector3(1.29, 2.23, .09), INK)
	for i in 3:
		_trim.box(
			rear + Vector3(0, (i - 1) * .49, -.19 - .053 * i),
			Vector3(1.84, .19, .056),
			WOOD.lightened(.081 * i),
			Basis(Vector3.BACK, .38 - .33 * i)
		)
	if _style == DEPOT:
		for i in 5:
			_trim.stamp("barrel", Vector3(-4.02 + i * .87, .016, -6.16), 2.84)
		return
	var planters := 2 if _style in [STUDIO, WALKUP] else 4
	for i in planters:
		var at := Vector3(-3.69 + i * 2.19, .13, -7.06)
		_trim.box(at, Vector3(1.64, .26, 3.34), WOOD)
		_trim.box(at + Vector3.UP * .14, Vector3(1.45, .047, 3.15), Color("3f372a"))
		for j in 6:
			_trim.sorrel(
				at + Vector3(.31 if j % 2 else -.31, .16, j * .49 - 1.29),
				1.9 + .48 * sin(j * 3.4),
				i + j
			)
	for i in 3:
		var board := Vector3(3.02, 1.33 + i * .38, 5.39)
		_trim.box(board, Vector3(2.55, .19, .095), WOOD, Basis(Vector3.BACK, (i - 1) * .19))
