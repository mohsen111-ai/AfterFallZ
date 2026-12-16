## Small details for the route from home to the last bus. These join the
## host site's near mesh and leave all paths and interactions unchanged.
extends RefCounted

const Geometry = preload("res://world/geometry.gd")
const LEATHER := Color("482f26")
const PAPER := Color("dbcbab")
const INK := Color("453d39")
const STEEL := Color("424849")
const BRASS := Color("cb9957")
const OCHRE := Color("d79235")


static func suitcase(art: Geometry, foot: Vector3, angle: float, color: Color) -> void:
	var turn := Basis(Vector3.UP, angle)
	var p := foot + Vector3.UP * .202
	art.box(p, Vector3(.65, .404, .268), color, turn)
	art.box(p, Vector3(.666, .42, .023), LEATHER, turn)
	for side in [-1, 1]:
		art.box(p + turn.x * (.199 * side), Vector3(.046, .419, .284), LEATHER, turn)
		art.box(p + turn * Vector3(.199 * side, .081, .145), Vector3(.056, .056, .009), BRASS, turn)
		art.box(p + turn * Vector3(.084 * side, .239, 0), Vector3(.024, .072, .035), STEEL, turn)
	art.box(p + Vector3.UP * .27, Vector3(.19, .031, .038), LEATHER, turn)
	art.box(
		p + turn * Vector3(-.051, .155, .143),
		Vector3(.09, .163, .008),
		PAPER,
		turn * Basis(Vector3.BACK, -.38)
	)


static func papers(art: Geometry, start: Vector3, finish: Vector3, count: int) -> void:
	for i in count:
		var p := start.lerp(finish, float(i) / count)
		p += Vector3(sin(i * 34.9) * .38, .001 * (i % 3), cos(i * 7.4) * .26)
		var x := Vector3.RIGHT.rotated(Vector3.UP, i * 2.43) * .112
		var z := x.rotated(Vector3.UP, -PI * .5) * 1.45
		var corner := p + x + z + Vector3.UP * (.064 if i % 3 == 1 else 0.0)
		art.quad(p - x - z, p + x - z, corner, p - x + z, PAPER.darkened(.069 * (i % 4)))
		if i % 3 != 1:
			for j in 3:
				var a := p - x * .74 + z * (j * .28 - .65) + Vector3.UP * .002
				var b := a + x * (1.12 if j == 0 else 1.52)
				art.quad(a, b, b + z * .094, a + z * .094, INK if j else Color("992e21"))


static func ivy(art: Geometry, top: Vector3, width: float, length: float) -> void:
	# A broken fringe along the eaves with a few hanging stems.
	for i in 19:
		var tip := top + Vector3.RIGHT * (width * i / 19.0)
		var extent := length * (.17 + .82 * pow(absf(cos(i * 1.74)), 6))
		var stem := tip + Vector3(sin(i) * .15, -extent, .052)
		art.tri(tip, tip + Vector3.RIGHT * .048, stem, Color("36351e"))
		for j in 5:
			var p := tip.lerp(stem, j * .184) + Vector3.UP * (.056 * sin(i * 12.9 + j))
			var side := Vector3.RIGHT * (-1 if (j + i) % 2 else 1)
			var tail := p + side * .127 + Vector3(0, -.216, .059)
			var rim := p + Vector3(0, -.11, .06)
			var green := Color("535833").darkened(.083 * ((i + j) % 5))
			var a := rim - side * .03
			var b := rim + side * .209
			art.tri(p, a if side.x > 0 else b, tail, green)
			art.tri(p, tail, b if side.x > 0 else a, green.lightened(.08))


static func forecourt(art: Geometry) -> void:
	# A pickup point painted over the boarded shop window.
	art.box(Vector3(9.3, 2.06, -11.59), Vector3(3.71, 1.47, .08), PAPER)
	art.box(Vector3(9.3, 2.06, -11.54), Vector3(3.59, 1.35, .04), Color("254747"))
	art.box(Vector3(9.3, 1.67, -11.51), Vector3(3.56, .47, .04), Color("b5492c"))
	art.box(Vector3(8.18, 2.23, -11.51), Vector3(.64, .134, .02), PAPER)
	art.tri(
		Vector3(7.67, 2.23, -11.49), Vector3(8.12, 2.56, -11.49), Vector3(8.12, 1.9, -11.49), PAPER
	)
	ivy(art, Vector3(18.42, 3.79, -11.54), 2.51, 1.89)
	suitcase(art, Vector3(8.6, .005, -11.02), -.31, Color("935037"))
	suitcase(art, Vector3(9.37, .005, -10.78), .22, Color("526366"))
	papers(art, Vector3(9.61, .01, -10.52), Vector3(11, .01, -.91), 14)
	papers(art, Vector3(15, .01, -1.87), Vector3(19, .01, 4.26), 9)
	for x in [8.1, 15.4]:
		var island := Vector3(x, 0, -5)
		for side in [-1, 1]:
			art.box(island + Vector3(side * .683, .15, 0), Vector3(.023, .09, 5.27), OCHRE)
			art.box(island + Vector3(side * 1.02, .005, 0), Vector3(.082, .006, 6.25), PAPER)
		for i in 6:
			art.box(
				island + Vector3(-.54 + i * .212, .15, 2.66),
				Vector3(.121, .269, .016),
				STEEL if i % 2 else OCHRE,
				Basis(Vector3.BACK, -.38)
			)
		# Banded concrete columns, hose grips, panel seams and grade plates.
		for h in [.74, 1.12, 3.34]:
			art.box(Vector3(x, h, -5), Vector3(.455, .101, .455), OCHRE)
		for z in [-6.7, -3.3]:
			var p := Vector3(x, 0, z)
			art.box(p + Vector3.UP * .35, Vector3(.82, .136, .609), STEEL)
			art.box(p + Vector3.UP * 1.236, Vector3(.867, .067, .62), STEEL)
			art.box(
				p + Vector3(.41, 1.09, .207),
				Vector3(.126, .33, .111),
				OCHRE,
				Basis(Vector3.BACK, -.23)
			)
			if z > -5:
				art.box(p + Vector3(0, .909, .292), Vector3(.48, .317, .027), PAPER)
				art.box(p + Vector3(0, .909, .312), Vector3(.437, .263, .018), STEEL)
			for i in 3:
				art.box(p + Vector3(0, .50 + i * .049, .287), Vector3(.51, .021, .016), LEATHER)
	# Drain covers at the foot of the forecourt.
	for z in [-8.6, 2.02]:
		var p := Vector3(5.43, .006, z)
		art.box(p, Vector3(.58, .01, .92), STEEL)
		for i in 8:
			art.box(
				p + Vector3(0, .007, i * .111 - .389), Vector3(.46, .006, .052), Color("171a1a")
			)
	# Exposed rafters under the canopy.
	for i in 5:
		art.box(Vector3(11.75, 4.0, -2.01 - i * 1.49), Vector3(11.8, .084, .13), STEEL)


static func crossing(art: Geometry) -> void:
	var bus := Basis(Vector3.UP, -.32)
	var origin := Vector3(2.2, -.19, -61)
	var rear := origin + bus.z * 4.165
	# The stranded bus lists towards the verge. Match its windshield and
	# lower fascia, including the slight setback above the bumper.
	var tilt := bus * Basis(Vector3.BACK, -.214)
	var panel := origin + bus * Vector3(.147, 1.579, 4.093)
	art.box(panel, Vector3(2.16, .383, .05), STEEL, tilt)
	for i in 3:
		art.box(panel + tilt * Vector3(0, .096 - i * .1, .032), Vector3(1.21, .025, .02), INK, tilt)
	for s in [-1, 1]:
		art.box(panel + tilt * Vector3(s * .859, 0, .032), Vector3(.326, .205, .03), PAPER, tilt)
		var wiper := origin + bus * Vector3(.171 + s * .532, 2.26, 3.935)
		art.box(wiper, Vector3(.842, .042, .047), STEEL, tilt * Basis(Vector3.BACK, .4 * s))
	art.box(origin + bus * Vector3(.268, 3.39, 3.78), Vector3(1.914, .282, .12), INK, tilt)
	for s in [-1, 1]:
		art.box(
			origin + bus * Vector3(.268, 3.39, 3.78) + tilt * Vector3(s * .769, 0, .075),
			Vector3(.18, .144, .021),
			OCHRE,
			tilt
		)
	art.box(rear + Vector3.UP * .84, Vector3(2.53, .18, .034), STEEL, bus)
	for side in [-1, 1]:
		for h in [.96, 1.21]:
			art.box(
				rear + bus * Vector3(side * 1.04, h, 0),
				Vector3(.219, .163, .044),
				Color("922e22") if h < 1 else OCHRE,
				bus
			)
	suitcase(art, Vector3(2.69, .006, -56.05), -.32, Color("895243"))
	suitcase(art, Vector3(1.25, .006, -55.74), .36, Color("927038"))
	papers(art, Vector3(.63, .021, -55.17), Vector3(3.48, .021, -49.52), 11)


static func home(inside: Geometry, trim: Geometry, side: int, design: int) -> void:
	# Differently painted dado rails lead into the three surviving kitchens.
	var paint: Color = [Color("466164"), Color("55583c"), Color("805037")][design]
	for x in [-1, 1]:
		inside.box(Vector3(x * 4.839, .497, 0), Vector3(.047, .94, 9.72), paint)
		inside.box(Vector3(x * 4.807, .98, 0), Vector3(.063, .066, 9.72), LEATHER)
		inside.box(Vector3(x * 4.807, .093, 0), Vector3(.063, .13, 9.72), LEATHER)
		for j in 14:
			inside.box(
				Vector3(x * 4.809, .55, j * .7 - 4.54),
				Vector3(.038, .81, .043),
				paint.lightened(.12)
			)
	inside.box(Vector3(2.96 * side, .48, -.784), Vector3(3.86, .912, .032), paint)
	inside.box(Vector3(2.96 * side, .97, -.764), Vector3(3.86, .06, .048), LEATHER)
	for j in 7:
		inside.box(
			Vector3((1.15 + j * .602) * side, .49, -.759),
			Vector3(.043, .88, .037),
			paint.lightened(.12)
		)
	# Enamel tile backsplash, exhaust hood and a missing section.
	inside.box(Vector3(-2.34 * side, 1.32, -4.849), Vector3(2.95, .7, .032), INK)
	for x in 12:
		for y in 3:
			if x == 4 + design and y == 1:
				continue
			var p := Vector3((-3.68 + x * .244) * side, 1.088 + y * .23, -4.824)
			inside.quad(
				p - Vector3(.118, .11, 0),
				p + Vector3(-.118, .11, 0),
				p + Vector3(.118, .11, 0),
				p + Vector3(.118, -.11, 0),
				paint.lightened(.17 if (x + y) % 2 else .4)
			)
	inside.box(Vector3(-1.32 * side, 1.91, -4.58), Vector3(.95, .195, .53), STEEL)
	inside.box(Vector3(-1.32 * side, 2.49, -4.68), Vector3(.37, 1.02, .31), STEEL)
	# A paper district map, a marked route and pinned snapshots.
	var wall := Vector3(-4.797 * side, 1.985, -1.31)
	var turn := Basis(Vector3.UP, PI * .5 * side)
	inside.box(wall, Vector3(2.26, 1.57, .088), LEATHER, turn)
	inside.box(wall + turn.z * .05, Vector3(2.13, 1.44, .038), Color("956b45"), turn)
	var chart := wall + turn * Vector3(-.239, 0, .08)
	inside.box(chart, Vector3(1.37, 1.123, .015), PAPER, turn)
	for i in 4:
		inside.box(
			chart + turn * Vector3(.31 * i - .481, 0, .012),
			Vector3(.018, 1.11, .006),
			Color("927c5b"),
			turn
		)
		inside.box(
			chart + turn * Vector3(0, .246 * i - .381, .012),
			Vector3(1.37, .021, .006),
			Color("927c5b"),
			turn
		)
		var base := chart + turn * Vector3(.32 * i - .49, sin(i * 4.1) * .147, .029)
		inside.box(
			base,
			Vector3(.351, .047, .008),
			Color("a72b1e"),
			turn * Basis(Vector3.BACK, cos(i) * .45)
		)
		inside.box(base + turn.z * .012, Vector3(.081, .081, .027), INK, turn)
	for j in 3:
		var p := wall + turn * Vector3(.746, .406 - .404 * j, .09)
		var slant := turn * Basis(Vector3.BACK, .23 - j * .169)
		inside.box(p, Vector3(.414, .337, .018), PAPER, slant)
		inside.box(p + turn.z * .015, Vector3(.32, .24, .018), paint, slant)
	# Before the evacuation, somebody was still setting the table.
	for j in 2:
		var p := Vector3(-side * (3.067 + j * .56), .73, -1.85)
		inside.beam(p, p + Vector3.UP * .025, .139, PAPER, .173, 9)
		inside.beam(p + Vector3.UP * .025, p + Vector3.UP * .033, .122, paint, .122, 9)
	inside.stamp("books", Vector3(side * 1.89, .798, -.35), 1.29)
	if design == 0:
		suitcase(inside, Vector3(-4.367, .03, .046), .224, Color("9a5e34"))
		papers(inside, Vector3(-4.21, .039, .26), Vector3(-1.04, .039, 1.86), 6)
		ivy(trim, Vector3(-4.51, 2.527, 5.35), 1.545, 1.949)
	elif design == 1:
		papers(inside, Vector3(-2.42, .038, .34), Vector3(-1.24, .037, 2.89), 7)
		ivy(trim, Vector3(2.42, 2.52, 5.32), 2.4, 1.013)
	else:
		suitcase(inside, Vector3(4.126, .03, -.167), -.168, paint)
		ivy(trim, Vector3(1.5, 3.03, 5.361), 3.24, 1.947)
	for x in [-1, 1]:
		# Crooked blinds with broken slats on one side.
		for j in range(3 + design if x < 0 else 2):
			trim.box(
				Vector3(3 * x, 2.312 - j * .118, 4.842),
				Vector3(2.16, .075, .049),
				PAPER.darkened(.26),
				Basis(Vector3.BACK, .026 * j * x)
			)
		for j in 5:
			trim.box(Vector3(x * 3, .213 + j * .164, 5.103), Vector3(3.778, .024, .029), INK)


static func photograph(art: Geometry, p: Vector3, tilt: Basis, number: int) -> void:
	# Miniature river, sun and mountain silhouettes in the old family frames.
	var back := p + Vector3.BACK * .065
	art.beam(
		back + tilt * Vector3(.091, .122, 0),
		back + tilt * Vector3(.091, .122, .009),
		.064,
		Color("f4b451"),
		.064,
		8
	)
	for i in 3:
		var q := back + tilt * Vector3(i * .121 - .121, -.104, .018 + .004 * i)
		art.tri(
			q - tilt.x * .092,
			q + tilt.y * (.124 + .108 * ((number + i) % 2)),
			q + tilt.x * .092,
			Color("283738").lightened(.068 * i)
		)
	art.box(back + tilt * Vector3(0, -.134, .036), Vector3(.411, .021, .005), BRASS, tilt)


static func crows(parent: Node3D, center: Vector3) -> void:
	var flock := Geometry.new()
	for i in 7:
		var seed := Color(float(i) / 7, 0, 0)
		var front := Vector3(0, .033, .352)
		var tail := Vector3(0, 0, -.398)
		for side in [-1, 1]:
			var root := Vector3(side * .138, 0, .024)
			var elbow := Vector3(side * .42, .059, .18)
			var tip := Vector3(side * .787, -.071, -.184)
			var back := Vector3(side * .433, .008, -.15)
			flock.tri(front, root, tail, seed)
			flock.quad(Vector3(0, 0, .121), elbow, back, Vector3(0, 0, -.122), seed)
			flock.tri(back, elbow, tip, seed)
	var birds := MeshInstance3D.new()
	birds.mesh = flock.mesh()
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/crows.gdshader")
	birds.material_override = material
	birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	birds.visibility_range_end = 129
	birds.custom_aabb = AABB(Vector3(-19, -2, -19), Vector3(38, 10, 38))
	birds.position = center
	parent.add_child(birds)
