## Seeded scenery for the small Phase 1 movement course.
extends Node3D

const Geometry = preload("res://world/geometry.gd")
# Contact zones and the meshes use the same dimensions.
const ASPHALT_HALF_WIDTH := 4.25
const SHOULDER_EDGE := 5.25
const FORECOURT := Rect2(4.25, -19.5, 17.5, 31)
const PLAY_AREA := Rect2(-10, -31, 34, 52)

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


static func surface_at(foot: Vector3) -> StringName:
	var x := absf(foot.x)
	if x <= ASPHALT_HALF_WIDTH:
		return &"asphalt"
	if FORECOURT.has_point(Vector2(foot.x, foot.z)):
		return &"concrete"
	if x <= SHOULDER_EDGE:
		return &"gravel"
	return &"grass"


func _road() -> void:
	ground.box(Vector3(0, -0.12, 0), Vector3(420, 0.21, 420), Color("716348"))
	ground.box(Vector3(0, -0.05, 0), Vector3(SHOULDER_EDGE * 2, 0.085, 220), Color("8c8067"))
	ground.box(Vector3(0, -0.05, 0), Vector3(ASPHALT_HALF_WIDTH * 2, 0.1, 220), Color("47484a"))
	var pad := FORECOURT.get_center()
	ground.box(
		Vector3(pad.x, -0.05, pad.y),
		Vector3(FORECOURT.size.x, .1, FORECOURT.size.y),
		Color("807768")
	)
	for side in [-1, 1]:
		for line in [Vector2(3.85, .095), Vector2(.145, .098)]:
			var x: float = side * line.x
			var w: float = line.y * .5
			var shade := Color("bbb39d") if line.x > 1 else Color("d39938")
			ground.quad(
				Vector3(x - w, .004, -100),
				Vector3(x + w, .004, -100),
				Vector3(x + w, .004, 100),
				Vector3(x - w, .004, 100),
				shade
			)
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
			var edge := (q - p).normalized().cross(Vector3.UP) * .012
			ground.quad(p - edge, q - edge, q + edge, p + edge, Color("292926"))
			p = q
	for i in 1000:
		var side := -1 if i % 2 else 1
		var p := Vector3(side * rng.randf_range(4.1, 6.4), .004, rng.randf_range(-36, 36))
		var s := rng.randf_range(.02, .18)
		var color := Color("69604e").lightened(rng.randf_range(0, .24))
		var offset := Vector3.RIGHT.rotated(Vector3.UP, i) * s * .57
		var peak := p + Vector3.UP * s * .24
		for j in 3:
			var next := offset.rotated(Vector3.UP, -TAU / 3)
			ground.tri(peak, p + offset, p + next, color)
			offset = next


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


# Distant pines never come within 12 m of the fenced course. Their silhouette
# stays fixed as the camera moves, with no visible LOD switch.
func _distant_pine(leaves: Color) -> Mesh:
	var pine := Geometry.new()
	pine.beam(Vector3.ZERO, Vector3.UP * 3, .2, Color("48342b"), .14, 4)
	for i in 5:
		var radius := 2.5 - i * .435
		var center := Vector3.UP * (1.55 + 1.6 * i)
		var top := center + Vector3.UP * (3.6 - i * .275)
		for side in 8:
			var a := i * .65 + side * TAU / 8
			var b := a + TAU / 8
			var rim_a := Vector3(cos(a), 0, sin(a)) * radius
			var rim_b := Vector3(cos(b), 0, sin(b)) * radius
			if side % 2:
				rim_a = rim_a * .8 + Vector3.UP * .31
			else:
				rim_b = rim_b * .8 + Vector3.UP * .31
			pine.tri(top, center + rim_a, center + rim_b, leaves.lightened(i * .034))
	return pine.mesh()


func _woodland() -> void:
	var far: Array[Transform3D] = []
	var tints := PackedColorArray()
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
		var near: Array[Transform3D] = []
		for i in 260:
			var x := rng.randf_range(-75, 75)
			var z := rng.randf_range(-79, 75)
			if absf(x) < 6.5 or (x > -10 and x < 26 and z > -34 and z < 25):
				continue
			var height := rng.randf_range(.48, 1.64)
			var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * height)
			var pose := Transform3D(basis, Vector3(x, 0, z))
			if PLAY_AREA.grow(12).has_point(Vector2(x, z)):
				near.append(pose)
			else:
				far.append(pose)
				tints.append(leaves / Color("485540"))
		_group_by_cell(pine.mesh(), near, 36.0)
	_group_by_cell(_distant_pine(Color("485540")), far, 39.0, tints)


func _grass() -> void:
	var tuft := Geometry.new()
	var poses: Array[Transform3D] = []
	var tints := PackedColorArray()
	for i in 10:
		var blade := Vector3(rng.randf_range(-.23, .23), -.02, rng.randf_range(-.23, .23))
		var edge := Vector3.RIGHT.rotated(Vector3.UP, i * 2.2) * .035
		tuft.tri(
			blade - edge,
			blade + edge,
			blade * 1.65 + Vector3.UP * rng.randf_range(.22, .7),
			Color.WHITE.darkened(rng.randf() * .38)
		)
	var tones := [Color("a99453"), Color("777e45"), Color("7f713f")]
	for i in 4500:
		var x := rng.randf_range(-23, 30)
		var z := rng.randf_range(-36, 31)
		var surface := surface_at(Vector3(x, 0, z))
		if (
			surface == &"asphalt"
			or (surface == &"concrete" and i % 32)
			or (surface == &"gravel" and i % 7)
		):
			continue
		var scale_factor := rng.randf_range(.3, 1.5)
		var basis := Basis(Vector3.UP, i * .35).scaled(Vector3.ONE * scale_factor)
		poses.append(Transform3D(basis, Vector3(x, 0, z)))
		tints.append(tones[i % 3])
	_group_by_cell(tuft.mesh(true, true), poses, 24.0, tints)


# A MultiMesh is culled as one bounding box. Each cell contains a subset of
# instances, with one draw per visible cell regardless of the number of tints.
func _group_by_cell(
	surface: Mesh, poses: Array[Transform3D], span: float, tints := PackedColorArray()
) -> void:
	var material: StandardMaterial3D = surface.surface_get_material(0)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	material.disable_receive_shadows = true
	var groups := {}
	for i in poses.size():
		var p := poses[i].origin
		var cell := Vector2i(floori(p.x / span), floori(p.z / span))
		if not groups.has(cell):
			groups[cell] = []
		groups[cell].append(i)
	for indices in groups.values():
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = surface
		batch.use_colors = not tints.is_empty()
		batch.instance_count = indices.size()
		for i in indices.size():
			batch.set_instance_transform(i, poses[indices[i]])
			if batch.use_colors:
				batch.set_instance_color(i, tints[indices[i]])
		var group := MultiMeshInstance3D.new()
		group.multimesh = batch
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(group)
