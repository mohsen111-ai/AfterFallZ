## One shared, flat-shaded mesh per prop, including the placement preview.
extends RefCounted

const Geometry = preload("res://world/geometry.gd")
const METAL := Color("33444a")
const BRASS := Color("dc9949")
const WOOD := Color("80573a")
const CANVAS := Color("718071")
const RED := Color("9f472e")
const SIZE := {
	"bench": Vector3(1.89, 1.22, .99),
	"fire": Vector3(1.28, .47, 1.28),
	"chest": Vector3(1.20, .69, .66),
	"drop": Vector3(.77, .36, .49),
	"wood": Vector3(1.1, .61, .75),
	"stone": Vector3(.94, .38, .72),
	"cloth": Vector3(.87, .45, .62),
	"scrap": Vector3(.97, .64, .69)
}

static var _meshes := {}


static func model(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var art := Geometry.new()
	match kind:
		"fire":
			art.stamp("campfire_logs", Vector3.ZERO, 3.2)
			for i in 11:
				var turn := Basis(Vector3.UP, i * TAU / 11)
				var point := turn.z * .51
				art.beam(
					point - Vector3.UP * .025,
					point + Vector3.UP * (.12 + .02 * (i % 3)),
					.165,
					Color("6b665e").darkened(.074 * (i % 4)),
					.113,
					5
				)
		"bench":
			_worktable(art)
		"chest":
			for i in 5:
				art.box(
					Vector3(0, .07 + .117 * i, 0),
					Vector3(1.16, .11, .62),
					WOOD.lightened(.025 * (i % 3))
				)
			art.box(Vector3(0, .62, 0), Vector3(1.2, .084, .66), CANVAS)
			for x in [-.48, .48]:
				art.box(Vector3(x, .33, 0), Vector3(.073, .675, .66), METAL)
				for y in [.13, .55]:
					art.box(Vector3(x, y, .334), Vector3(.039, .036, .02), BRASS)
			art.box(Vector3(0, .55, .344), Vector3(.17, .19, .051), METAL)
			art.box(Vector3(0, .54, .382), Vector3(.087, .073, .034), BRASS)
		"drop":
			art.box(Vector3(0, .15, 0), Vector3(.66, .28, .4), CANVAS)
			art.box(Vector3(0, .29, 0), Vector3(.58, .085, .35), CANVAS.lightened(.15))
			for x in [-.21, .21]:
				art.box(Vector3(x, .18, 0), Vector3(.044, .35, .41), METAL)
			art.box(Vector3(0, .17, .223), Vector3(.32, .18, .07), BRASS)
		"wood":
			art.stamp("log_stack", Vector3.ZERO, 1.52, PI / 2)
		"stone":
			for i in 6:
				var offset := Vector3(cos(i * 2.38), 0, sin(i * 2.38)) * (.26 if i < 3 else .115)
				art.stamp(
					"rock_smallFlatC", offset + Vector3.UP * (.067 * floori(i / 2.0)), 1.31, i
				)
		"cloth":
			for i in 3:
				var y := .12 if i < 2 else .31
				var point := Vector3(0, y, .13 - i * .26 if i < 2 else 0.0)
				art.beam(
					point - Vector3.RIGHT * .39,
					point + Vector3.RIGHT * .39,
					.13,
					[CANVAS, RED, Color("c9bda0")][i],
					.13,
					9
				)
				for x in [-.24, .24]:
					var side: Vector3 = point + Vector3.RIGHT * x
					art.beam(side, side + Vector3.RIGHT * .043, .137, METAL, .137, 9)
		"scrap":
			art.stamp("box-large", Vector3.ZERO, 1.68, PI / 2)
			for i in 6:
				var end := Vector3(-.28 + i * .106, .39, .09 * sin(i * 2.13))
				art.beam(
					end,
					end + Vector3(.12, .19 + .057 * (i % 3), 0),
					.049,
					RED if i % 2 else METAL,
					.048,
					6
				)
		"flame":
			# The flame tips and sparks share a single animated surface.
			for i in 8:
				var radial := Vector3(sin(i * 2.4), 0, cos(i * 2.4))
				var foot := radial * .16 + Vector3.UP * .14
				var mid := foot * .77 + Vector3.UP * (.15 + .025 * (i % 3))
				var tip := (
					mid
					+ radial.rotated(Vector3.UP, .96) * .096
					+ Vector3.UP * (.12 + .092 * (i % 4))
				)
				art.beam(foot, mid, .14, Color("ffcc53"), .094, 5)
				art.beam(mid, tip, .094, Color("ff822c"), .003, 5)
				var spark := radial * (.16 + .03 * (i % 4)) + Vector3.UP * (.35 + .13 * i)
				art.beam(spark, spark + Vector3.UP * .043, .013, Color("ffe986", 0), .004, 3)
			art.beam(Vector3.UP * .14, Vector3.UP * .59, .214, Color("fff2ae"), .017, 7)
	var mesh := art.mesh()
	if kind == "flame":
		var material := ShaderMaterial.new()
		material.shader = preload("res://world/campfire.gdshader")
		mesh.surface_set_material(0, material)
	_meshes[kind] = mesh
	return mesh


static func _worktable(art: Geometry) -> void:
	art.stamp("table", Vector3.ZERO, 2.21)
	art.box(Vector3(0, .74, 0), Vector3(1.89, .082, .99), WOOD)
	for x in [-.85, .85]:
		art.box(Vector3(x, .98, -.45), Vector3(.09, .61, .072), METAL)
	for i in 3:
		art.box(Vector3(0, .86 + i * .154, -.403), Vector3(1.88, .139, .04), CANVAS)
	art.box(Vector3(.49, .95, -.007), Vector3(.52, .337, .36), RED)
	art.box(Vector3(.49, 1.04, -.007), Vector3(.54, .026, .38), METAL)
	art.box(Vector3(.49, 1.01, .193), Vector3(.094, .12, .03), BRASS)
	art.stamp("mug", Vector3(-.69, .782, .21), .59)
	art.stamp("radio", Vector3(-.48, .782, -.18), 1.37, .13)
	art.box(
		Vector3(-.053, .79, .17), Vector3(.41, .015, .29), Color("d2c09a"), Basis(Vector3.UP, .19)
	)
