## Seeded scenery for the small Phase 1 movement course.
extends Node3D

const Geometry = preload("res://world/geometry.gd")
var rng := RandomNumberGenerator.new()
var ground := Geometry.new()


func _ready() -> void:
	rng.seed = 4601
	_road()
	_ridges()
	_utility_lines()
	_woodland()
	_grass()
	ground.bake(self, true, false)


func _road() -> void:
	ground.box(Vector3(0, -0.12, 0), Vector3(420, 0.21, 420), Color("716348"))
	ground.box(Vector3(0, -0.05, 0), Vector3(10.5, 0.085, 220), Color("8c8067"))
	ground.box(Vector3(0, -0.05, 0), Vector3(8.5, 0.1, 220), Color("47484a"))
	ground.box(Vector3(13, -0.05, -4), Vector3(17.5, 0.1, 31), Color("807768"))
	for side in [-1, 1]:
		for i in range(-40, 40):
			var z := i * 2.5
			ground.box(Vector3(side * 3.85, 0.002, z), Vector3(.095, .004, 2.495), Color("bbb39d"))
			ground.box(Vector3(side * 0.145, 0.002, z), Vector3(.098, .004, 2.495), Color("d39938"))
	# Chipped paint, old tar repairs and loose roadside stone.
	for i in 750:
		var x := rng.randf_range(-4.2, 4.2)
		var z := rng.randf_range(-39, 39)
		if i % 4 == 0:
			x = rng.randf_range(-.35, .35)
		var w := rng.randf_range(.015, .35)
		ground.tri(
			Vector3(x, .007, z),
			Vector3(x + w, .007, z + .02),
			Vector3(x + w * .6, .007, z + w),
			Color("494848") if i % 3 else Color("393a3b")
		)
	for i in 39:
		var p := Vector3(rng.randf_range(-4, 4), .009, rng.randf_range(-29, 28))
		for j in 6:
			var q := p + Vector3(rng.randf_range(-.15, .45), 0, rng.randf_range(-.28, .28))
			ground.beam(p, q, .012, Color("292926"), .008, 3)
			p = q
	for i in 1000:
		var side := -1 if i % 2 else 1
		var p := Vector3(side * rng.randf_range(4.1, 6.4), .004, rng.randf_range(-36, 36))
		var s := rng.randf_range(.02, .18)
		ground.box(
			p,
			Vector3(s, s * .44, s * .75),
			Color("69604e").lightened(rng.randf_range(0, .24)),
			Basis(Vector3.UP, i)
		)


func _ridges() -> void:
	for layer in 3:
		var count := 100
		var points: Array[Vector3] = []
		var radius := 80.0 + layer * 46.0
		for i in count:
			var a := TAU * i / count
			var elevation := (
				0.06 + layer * .065 + .056 * sin(5 * a + layer) + rng.randf_range(-.024, .06)
			)
			var dir := Vector3(cos(a), 0, sin(a))
			# Keep a saddle in the mountains at sunset.
			elevation *= 1.0 - .6 * pow(maxf(0.0, dir.dot(Vector3(.18, 0, -.984))), 42)
			points.append(dir * radius + Vector3.UP * radius * elevation)
		for i in count:
			var a := points[i]
			var b := points[(i + 1) % count]
			var c := Vector3(a.x * .74, -2, a.z * .74)
			var d := Vector3(b.x * .74, -2, b.z * .74)
			var stone := Color("354349").lightened(.055 * layer)
			ground.tri(a, b, c, stone.lightened(rng.randf_range(0, .06)))
			ground.tri(c, b, d, stone.darkened(.06))


func _utility_lines() -> void:
	var props := Geometry.new()
	for i in range(-5, 5):
		var foot := Vector3(-5.6, 0, i * 14 + 3)
		props.beam(foot, foot + Vector3.UP * 8, .145, Color("4a3729"), .102)
		for h in [7.6, 6.8]:
			props.box(foot + Vector3.UP * h, Vector3(2.8, .13, .16), Color("493628"))
		for x in [-1.15, -.45, .45, 1.15]:
			var p := foot + Vector3(x, 7.72, 0)
			props.box(p, Vector3(.09, .24, .09), Color("798481"))
			var last := p
			for j in range(1, 9):
				var next := p + Vector3(0, -sin(j * PI / 8) * (.61 + x * .12), j * 14.0 / 8)
				props.beam(last, next, .018, Color("202328"), .018, 3)
				last = next
	props.bake(self)


func _woodland() -> void:
	for kind in 3:
		var pine := Geometry.new()
		var leaves := [Color("2d4840"), Color("48553b"), Color("304138")][kind] as Color
		pine.beam(Vector3.ZERO, Vector3.UP * 9.0, .21, Color("48342b"), .046)
		for level in 8:
			var base := 1.6 + level * .98
			var radius := (8.8 - level) * .30
			var tip := Vector3(0, base + 2.4 - level * .09, 0)
			var rim: Array[Vector3] = []
			for j in 16:
				var a := j * TAU / 16 + level * .35
				var r: float = radius * rng.randf_range(.86, 1.1) * (1 if j % 2 else .68)
				rim.append(
					Vector3(
						r * cos(a),
						base + (.38 if j % 2 == 0 else rng.randf_range(-.3, .08)),
						r * sin(a)
					)
				)
			for j in 16:
				var col := leaves.lightened(.019 * level).darkened(rng.randf_range(.05, .34))
				pine.tri(tip, rim[j], rim[(j + 1) % 16], col)
				pine.tri(Vector3(0, base + .32, 0), rim[(j + 1) % 16], rim[j], leaves.darkened(.37))
		var poses: Array[Transform3D] = []
		for i in 260:
			var x := rng.randf_range(-75, 75)
			var z := rng.randf_range(-79, 75)
			if absf(x) < 6.5 or (x > -10 and x < 26 and z > -34 and z < 25):
				continue
			var height := rng.randf_range(.48, 1.64)
			var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * height)
			poses.append(Transform3D(basis, Vector3(x, 0, z)))
		_instances(pine.mesh(true, true), poses)


func _grass() -> void:
	for tone in [Color("a99453"), Color("777e45"), Color("7f713f")]:
		var tuft := Geometry.new()
		for i in 11:
			var blade := Vector3(rng.randf_range(-.23, .23), -.02, rng.randf_range(-.23, .23))
			var edge := Vector3.RIGHT.rotated(Vector3.UP, i * 2.2) * .035
			tuft.tri(
				blade - edge,
				blade + edge,
				blade * 1.65 + Vector3.UP * rng.randf_range(.22, .7),
				tone.darkened(rng.randf() * .38)
			)
		var poses: Array[Transform3D] = []
		for i in 1550:
			var x := rng.randf_range(-23, 30)
			var z := rng.randf_range(-36, 31)
			if absf(x) < 4.45 or (x > 5.5 and x < 21.6 and z > -19 and z < 11 and i % 32):
				continue
			var scale_factor := rng.randf_range(.3, 1.5)
			poses.append(
				Transform3D(
					Basis(Vector3.UP, i * .35).scaled(Vector3.ONE * scale_factor), Vector3(x, 0, z)
				)
			)
		_instances(tuft.mesh(true, true), poses)


func _instances(surface: Mesh, poses: Array[Transform3D]) -> void:
	var group := MultiMeshInstance3D.new()
	group.multimesh = MultiMesh.new()
	group.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	group.multimesh.mesh = surface
	group.multimesh.instance_count = poses.size()
	for i in poses.size():
		group.multimesh.set_instance_transform(i, poses[i])
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(group)
