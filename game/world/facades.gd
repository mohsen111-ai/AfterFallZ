## Distinct roof lines stay in the shadow-casting shell. Brackets, flashing,
## transoms and shop fittings share the existing short-range interior batch.
extends RefCounted

const Geometry = preload("res://world/geometry.gd")
const STONE := Color("dbc69b")
const BRICK := Color("894532")
const METAL := Color("354448")
const GLASS := Color("24343b")
const OXIDE := Color("45786e")
const TIMBER := Color("50372a")


static func storefront(shell: Geometry, trim: Geometry, room: Geometry, design: int) -> void:
	match design:
		3:
			_market(shell, trim)
		4:
			_infirmary(shell, trim)
		5:
			_post(shell, trim)
	# A hanging price board, examination curtain or parcel pigeonholes.
	var accent: Color = [BRICK, OXIDE, METAL][design - 3]
	for s in [-1, 1]:
		room.box(Vector3(4.84 * s, 1.1, -1.98), Vector3(.05, .16, 5.8), accent)
	room.box(Vector3(0, 2.45, -4.83), Vector3(9.7, .17, .09), accent)
	match design:
		3:
			room.box(Vector3(2.79, 2.37, .55), Vector3(2.64, .64, .08), TIMBER)
			room.box(Vector3(2.79, 2.37, .6), Vector3(2.51, .54, .04), GLASS)
			for i in 3:
				for j in 3:
					room.box(
						Vector3(1.98 + i * .78, 2.52 - .14 * j, .63),
						Vector3(.27 + .12 * sin(i + j), .032, .01),
						STONE
					)
					room.box(
						Vector3(2.28 + i * .78, 2.52 - .14 * j, .63), Vector3(.11, .043, .01), STONE
					)
			for x in [1.82, 3.8]:
				room.box(Vector3(x, 2.91, .55), Vector3(.035, .57, .035), METAL)
		4:
			room.box(Vector3(4.79, 2.04, -2.3), Vector3(.09, 1.33, 1.3), STONE)
			for w in [.25, .91]:
				room.box(Vector3(4.73, 2.04, -2.3), Vector3(.04, w, 1.16 - w), OXIDE)
			# Bunched at the end of the rail so it leaves a clear aisle.
			room.box(Vector3(2.8, 2.88, -2.57), Vector3(4.13, .06, .06), METAL)
			for i in 7:
				room.box(
					Vector3(4.77 - .102 * i, 1.76, -2.57),
					Vector3(.142, 2.21, .04),
					OXIDE.lightened(.12 * (i % 2)),
					Basis(Vector3.UP, .67 if i % 2 else -.67)
				)
		5:
			room.box(Vector3(4.8, 1.72, -.94), Vector3(.14, 1.65, 2.8), TIMBER)
			for row in 5:
				for col in 6:
					var p := Vector3(4.72, 1.14 + row * .295, col * .43 - 2)
					room.box(p, Vector3(.06, .24, .38), METAL.darkened(.27))
					if (col * 3 + row) % 4 == 0:
						room.box(p - Vector3(.044, .04, 0), Vector3(.16, .08, .31), STONE)


static func _market(shell: Geometry, trim: Geometry) -> void:
	# A raised monitor roof with a long run of smoke-blackened lights.
	shell.box(Vector3(0, 4.05, -.21), Vector3(8.28, 1.6, 9), BRICK.darkened(.28))
	shell.box(Vector3(0, 4.63, -.21), Vector3(8.39, .72, 9.1), GLASS)
	for s in [-1, 1]:
		var tilt := Basis(Vector3.BACK, -s * .32)
		shell.box(Vector3(s * 2.25, 5.59, -.21), Vector3(4.84, .18, 9.54), METAL, tilt)
		shell.box(Vector3(s * 2.25, 5.59, 4.58), Vector3(4.84, .18, .17), STONE, tilt)
		shell.box(Vector3(s * 4.22, 4.34, -.21), Vector3(.17, .12, 9.32), STONE)
		for i in 10:
			trim.box(Vector3(s * 4.21, 4.67, i - 4.69), Vector3(.09, .68, .083), TIMBER)
			trim.box(
				Vector3(s * 2.25, 5.69, i - 4.69),
				Vector3(4.87, .064, .035),
				METAL.lightened(.12),
				tilt
			)
		shell.beam(Vector3(s * 4.41, 1.94, 5.13), Vector3(s * 4.41, 2.55, 7.15), .043, METAL)
		shell.tri(
			Vector3(-4.21 * s, 4.95, 4.56 * s - .21),
			Vector3(0, 6.34, 4.56 * s - .21),
			Vector3(4.21 * s, 4.95, 4.56 * s - .21),
			TIMBER
		)
	for i in 12:
		shell.box(Vector3(i * .74 - 4.07, 4.7, 4.35), Vector3(.086, .64, .11), STONE)
	# Scalloped, uneven canvas. A missing corner exposes the awning struts.
	for i in 16:
		var x := i * .592 - 4.44
		var cloth := STONE.darkened(.09) if i % 2 else Color("ae442c")
		var short := i in [12, 13, 14]
		var length := 1.52 if short else 2.35
		shell.box(
			Vector3(x, 3.12 - .116 * length, 5.02 + .485 * length),
			Vector3(.592, .069, length),
			cloth,
			Basis(Vector3.RIGHT, .235)
		)
		var p := Vector3(x, 3.12 - .233 * length, 5.02 + .972 * length)
		var end := p - Vector3.UP * (.23 + .043 * sin(4 * i))
		var edge := Vector3.RIGHT * .296
		trim.quad(end - edge, p - edge, p + edge, end + edge, cloth)
		trim.tri(end - edge, end + edge, end - Vector3.UP * (.086 if not short else .37), cloth)
	shell.box(Vector3(0, 2.54, 7.24), Vector3(9.52, .074, .074), METAL)


static func _infirmary(shell: Geometry, trim: Geometry) -> void:
	shell.box(Vector3(0, 3.78, -.33), Vector3(10.21, 1.01, 9.69), OXIDE)
	shell.box(Vector3(0, 4.32, -.33), Vector3(10.52, .18, 9.85), STONE)
	shell.box(Vector3(0, 2.75, 6.21), Vector3(8.7, .24, 2.52), STONE)
	shell.box(Vector3(0, 2.86, 6.21), Vector3(8.84, .13, 2.62), OXIDE)
	# Stepped stair tower. The enamel cross reads from both approaches.
	var hub := Vector3(-3.33, 6.67, 3.25)
	shell.box(hub - Vector3.UP * 1.11, Vector3(2.79, 4.65, 3.43), STONE)
	for i in 3:
		shell.box(
			hub + Vector3.UP * (1.2 + i * .23),
			Vector3(3.06 - i * .49, .23, 3.68 - i * .47),
			OXIDE if i == 0 else STONE
		)
	for yaw in [0, -PI / 2, PI / 2]:
		var rot := Basis(Vector3.UP, yaw)
		var face := hub + rot * Vector3.BACK * (1.73 if yaw == 0 else 1.41)
		shell.box(face, Vector3(1.97, 1.93, .095), OXIDE, rot)
		for w in [.52, 1.55]:
			shell.box(
				face + rot * Vector3.BACK * .12, Vector3(w, 2.07 - w, .17), Color("f3e8c3"), rot
			)
		for i in 3:
			trim.box(
				face + rot * Vector3(.47 * (i - 1), -1.76, 0), Vector3(.29, 1.18, .064), GLASS, rot
			)
	for s in [-1, 1]:
		shell.box(Vector3(s * 5.1, .42, 0), Vector3(.21, .84, 10.2), OXIDE)
		for y in [2.76, 3.02]:
			trim.box(Vector3(5.14 * s, y, 0), Vector3(.16, .117, 10.23), STONE)


static func _post(shell: Geometry, trim: Geometry) -> void:
	shell.box(Vector3(0, 3.85, -.32), Vector3(10.17, 1.22, 9.61), BRICK)
	shell.box(Vector3(0, 4.45, -.32), Vector3(10.62, .25, 10.1), STONE)
	shell.box(Vector3(0, 2.98, 6.04), Vector3(10.52, .25, 2.33), STONE)
	shell.box(Vector3(0, 3.15, 6.04), Vector3(10.68, .13, 2.52), METAL)
	for x in [-4.26, -1.46, 1.46, 4.26]:
		shell.box(Vector3(x, 1.46, 6.6), Vector3(.33, 2.82, .35), STONE)
		for y in [.28, 2.68]:
			trim.box(Vector3(x, y, 6.6), Vector3(.51, .48, .49), STONE.darkened(.18))
			trim.box(Vector3(x, y + .23, 6.6), Vector3(.57, .12, .53), STONE)
	for i in 24:
		trim.box(Vector3(i * .43 - 4.95, 2.77, 7.08), Vector3(.21, .18, .19), STONE)
	var hub := Vector3(0, 6.03, 2.54)
	shell.box(hub - Vector3.UP * .17, Vector3(2.7, 2.85, 2.7), BRICK)
	shell.box(hub + Vector3.UP * 1.28, Vector3(3.25, .26, 3.25), STONE)
	shell.beam(hub + Vector3.UP * 1.4, hub + Vector3.UP * 3.35, 2.27, OXIDE.darkened(.3), .095, 4)
	shell.beam(hub + Vector3.UP * 3.24, hub + Vector3.UP * 4.12, .076, METAL, .02, 4)
	for i in 4:
		var rot := Basis(Vector3.UP, i * PI / 2)
		var normal := rot * Vector3.BACK
		var dial := hub + normal * 1.44
		shell.beam(dial - normal * .13, dial, 1.12, GLASS, 1.12, 12)
		shell.beam(dial, dial + normal * .03, .94, STONE, .94, 12)
		# Both hands stopped when the power failed.
		for angle in [-.98, 2.32]:
			var hand := rot * Basis(Vector3.BACK, angle)
			shell.box(
				dial + normal * .08 + hand * Vector3.UP * .32, Vector3(.089, .77, .054), GLASS, hand
			)
		if i == 0:
			for h in 12:
				var tick := rot * Basis(Vector3.BACK, h * PI / 6)
				trim.box(
					dial + normal * .045 + tick * Vector3.UP * .806,
					Vector3(.053, .14, .018),
					GLASS,
					tick
				)


static func garden(trim: Geometry, style: int) -> void:
	# Slope the plants along each fence line and keep the path open.
	for s in [-1, 1]:
		if style == 12 or (style in [13, 14] and s > 0):
			continue
		for i in 7:
			var w := sin(i * 1.72 + style * 4.92 + s)
			var p := Vector3(s * (7.39 + .37 * w), -.052, 6.82 - i * 1.51)
			if i % 3 == 0 and w > -.54:
				trim.stamp("plant_bushLarge", p, 2.9 + .89 * w, i * 2.18)
			else:
				trim.sorrel(p, 1.94 + .59 * w, i * 1.12)
		for i in 4:
			var p := Vector3(s * (1.53 + i * 1.45), -.032, 7.27 + .58 * cos(i + style))
			trim.sorrel(p, 1.3 + .52 * sin(i * 1.67 + style), i * 2.71)
			if (style + i) % 3 == 0:
				trim.sorrel(p + Vector3.BACK * .28, 2.17, i)


static func house(shell: Geometry, trim: Geometry, style: int) -> void:
	for s in [-1, 1]:
		trim.box(Vector3(s * 5.14, 1.54, -4.78), Vector3(.12, 3.18, .13), METAL)
		trim.box(Vector3(s * 5.11, .28, 0), Vector3(.12, .56, 10.17), Color("655947"))
		trim.box(Vector3(s * 3, .28, 5.12), Vector3(4, .56, .11), Color("655947"))
	if style == 0:
		shell.box(Vector3(0, 3.99, 5.06), Vector3(1.28, .78, .14), STONE)
		for i in 5:
			trim.box(Vector3(0, 3.73 + i * .125, 5.14), Vector3(1.08, .084, .07), GLASS)
		for s in [-1, 1]:
			shell.box(Vector3(s * 4.26, .44, 6.6), Vector3(.49, .88, .49), BRICK.darkened(.31))
			shell.box(Vector3(s * 4.26, .93, 6.6), Vector3(.58, .14, .58), STONE)
			shell.beam(
				Vector3(s * 4.26, 1.83, 6.6), Vector3(s * 3.42, 2.68, 6.6), .112, TIMBER, .112, 4
			)
			trim.box(Vector3(s * 4.49, 1.74, 5.18), Vector3(.57, 1.68, .104), OXIDE.darkened(.38))
			for j in 6:
				trim.box(
					Vector3(s * 4.49, 1.19 + .22 * j, 5.25),
					Vector3(.5, .123, .051),
					OXIDE.darkened(.17)
				)
	elif style == 1:
		# Pair of inset dormers on the hipped bungalow.
		for s in [-1, 1]:
			var p := Vector3(s * 2.11, 4.32, 4.04)
			shell.box(p - Vector3.BACK * 1.2, Vector3(1.62, 1.56, 2.4), STONE)
			shell.box(p + Vector3.BACK * .04, Vector3(1.35, 1.17, .07), GLASS)
			shell.box(
				p + Vector3(.0, .84, -1.12),
				Vector3(1.99, .17, 2.87),
				METAL,
				Basis(Vector3.RIGHT, .08)
			)
			for j in [-1, 1]:
				trim.box(p + Vector3(.235 * j, 0, .088), Vector3(.05, 1.19, .068), STONE)
