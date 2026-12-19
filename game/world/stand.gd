## Near branches, distant silhouettes and ferns share one cutout atlas.
extends RefCounted
const Geometry = preload("res://world/geometry.gd")
const BARK := Color("594033")
var _chase := false
var _geo := Geometry.new()
var _uv := PackedVector2Array()


func _fan(base: Vector3, tip: Vector3, half: Vector3, color: Color, tile: int) -> void:
	while _uv.size() < _geo._vertices.size():
		_uv.append(Vector2(-1, -1))
	var start := Vector2(tile % 2, tile >> 1) * .5 + Vector2.ONE * .003
	var u := Vector2.RIGHT * .494
	var v := Vector2.DOWN * .494
	_geo.quad(base - half, tip - half, tip + half, base + half, color)
	_uv.append_array(
		PackedVector2Array([start + v, start, start + u, start + u, start + u + v, start + v])
	)


# Fold the outer edges of the lowest sprays down around the woody rib.
# Viewed edge-on, the branch keeps its thickness and its outline.
func _drape(base: Vector3, tip: Vector3, side: Vector3, tint: Color) -> void:
	while _uv.size() < _geo._vertices.size():
		_uv.append(Vector2(-1, -1))
	for sign_x in [-1., 1.]:
		var wing: Vector3 = side * sign_x - Vector3.UP * .41
		var start := Vector2(.25, .996)
		var end := Vector2(.25, .503)
		var uv: Vector2 = Vector2.RIGHT * sign_x * .247
		_geo.quad(base, tip, tip + wing, base + wing, tint)
		_uv.append_array(PackedVector2Array([start, end, end + uv, end + uv, start + uv, start]))


# Taper an open limb into the foliage. Ends are buried inside the sprays.
func _limb(base: Vector3, tip: Vector3, radius: float, end: float, sides: int) -> void:
	var axis := (tip - base).normalized()
	var ref := Vector3.RIGHT if absf(axis.x) < .9 else Vector3.BACK
	var arm := axis.cross(ref).normalized()
	for i in sides:
		var a := arm.rotated(axis, i * TAU / sides)
		var b := arm.rotated(axis, (i + 1) * TAU / sides)
		_geo.quad(base + radius * a, tip + end * a, tip + end * b, base + radius * b, BARK)


func _fir(leaf: Color, spin: float, low: float, width: float) -> void:
	# The leader grows upwards while older, heavier whorls hang down.
	# Stagger the branches so the player can see through to the inner trunk.
	for j in 8:
		# In the elevated chase view, adjacent upper tiers cover each
		# other. Keep the lower branches and the central leader intact.
		if _chase and (j == 3 or j == 6):
			continue
		var t := j / 8.
		var count := 7 if j == 0 else 6 - int(t * 3.)
		var reach := width * (1. - .82 * pow(t, 1.38))
		for i in count:
			var seed := i * 7.15 + j * 13.86 + spin
			var angle := spin + j * 2.39996 + i * TAU / count + .14 * sin(seed)
			var axis := Vector3.RIGHT.rotated(Vector3.UP, angle)
			var depth := reach * (1. + .21 * sin(seed * 3.98))
			var y := lerpf(low, 9.22, t) + .16 * sin(seed * 4.76)
			var foot := Vector3.UP * y
			var drop := lerpf(-.76, .55, t) + .39 * cos(seed * 3.45)
			var tip := foot + axis * depth + Vector3.UP * drop
			var half := axis.cross(Vector3.UP) * reach * (.42 + .084 * cos(seed))
			half.y = (.54 + .26 * t) * sin(seed * 6.37)
			var tint := leaf * (.78 + .23 * t + .13 * sin(seed * 2.1))
			if j < 2:
				_drape(foot, tip, half, tint)
			else:
				_fan(foot, tip, half, tint, 2)
			if j == 0 and i % 2 == 0:
				_limb(foot, foot.lerp(tip, .63), .048, .013, 3)
			if j > 0 and (i + j) % 2 == 1 and (not _chase or i < 2):
				# Shaded hanging shoots under the horizontal sprays give volume
				# when a tree is viewed in profile from the car.
				var skirt := half * .38 + Vector3.UP * (.91 + .25 * sin(seed))
				var offset := Vector3.UP * (.28 + .24 * cos(seed * 3.))
				_fan(foot + offset, tip * .86 + foot * .14 - offset, skirt, tint, 2)
	# Dense young growth around the leader leaves the lower limbs exposed.
	for j in 2:
		var side := Vector3.RIGHT.rotated(Vector3.UP, spin + j * PI / 2.)
		var bend := side.cross(Vector3.UP) * .20
		_fan(Vector3.UP * (low + .24) + bend, Vector3.UP * 10.21 + bend, side * width * .74, leaf, 0)
	for j in 3:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, j * TAU / 3.)
		_fan(Vector3.UP * 8.4, Vector3.UP * 10. + axis * .32, axis.cross(Vector3.UP) * .56, leaf, 2)


func _oak(leaf: Color, spin: float, low: float, width: float) -> void:
	for j in 10:
		var t := j * .1
		var axis := Vector3.RIGHT.rotated(Vector3.UP, spin + j * 2.39996)
		var reach := width * (.72 - .54 * t * t + .12 * sin(spin + j * 4.25))
		var start := Vector3.UP * (low + t * (7. - low))
		var elbow := start + axis * reach * .46 + Vector3.UP * (1. + .48 * sin(j * 5.))
		var tip := Vector3.UP * lerpf(6.82, 10.22, t) + axis * reach
		var fork := elbow.lerp(tip, .55)
		_limb(start, elbow, .155 - .09 * t, .079, 3)
		_limb(elbow, fork, .084, .036, 3)
		for k in 2 if _chase else 3:
			var rib := axis.rotated(Vector3.UP, k * 2.094)
			var end := tip + rib * (1.1 + .34 * sin(j + k)) + Vector3.UP * .38 * sin(3.3 * j + k)
			var crossbar := rib.cross(Vector3.UP) * (1.51 + .34 * sin(k * 4.6 + j))
			_fan(elbow, end, crossbar, leaf * (.77 + .25 * t + .09 * k), 1)


func tree(key: String, height: float, mat: Material, chase := false) -> ArrayMesh:
	_chase = chase
	var pine := key == "pine" or key.begins_with("tree_pine")
	var spin := (key.hash() % 250) * .01
	var leaf := Color("627659") if pine else Color("808648")
	if key.ends_with("_fall"):
		leaf = Color("c28344")
	if key == "tree_thin_dark":
		leaf = Color("62764b")
	var low := 2.82 if key == "pine" else (4. if "Tall" in key else 1.93 + .52 * sin(spin * 5.))
	var width := (3.16 if pine else 3.8) * (.96 + .145 * sin(spin * 7.))
	if "Tall" in key or "thin" in key:
		width *= .79
	elif "Round" in key:
		width *= 1.18
	var foot := Vector3.DOWN * .37
	var knee := Vector3.UP * .63
	var crown := Vector3.UP * (8.84 if pine else 7.85)
	_limb(foot, knee, .345, .209, 7)
	_limb(knee, crown, .209, .047, 7)
	if pine:
		_fir(leaf, spin, low, width)
	else:
		_oak(leaf, spin, low, width)
	var model := _finish(mat, height / 10.)
	var bottom := low - 1.19 if pine else low
	model.set_meta("profile", Vector3(width * height * .1, height, bottom))
	model.set_meta("dye", leaf)
	model.set_meta("broadleaf", not pine)
	return model


func skyline(mat: Material) -> ArrayMesh:
	var v := Vector3.RIGHT
	var shaft := Vector3.UP * 4.
	var foot := Vector3.DOWN * .37
	_geo.quad(foot - v * .21, shaft - v * .14, shaft + v * .14, foot + v * .21, BARK)
	_fan(Vector3.ZERO, Vector3.UP * 10., v * 3., Color.WHITE, 0)
	for i in _uv.size():
		_uv[i].x += 3.
	return _finish(mat, 1.)


# Split sapwood, a hollow heart and splayed roots on a snapped trunk.
func snag(tall: bool, mat: Material) -> ArrayMesh:
	var h := .65 if tall else .31
	var peak := Vector3.UP * h
	var bark := Color("645342")
	for i in 9:
		var u := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 9)
		var v := u.rotated(Vector3.UP, TAU / 9)
		var a := peak + u * .164 + Vector3.UP * .092 * sin(i * 2.3)
		var b := peak + v * .164 + Vector3.UP * .092 * sin(((i + 1) % 9) * 2.3)
		var foot := u * .226 - Vector3.UP * .063
		var other := v * .226 - Vector3.UP * .063
		_geo.quad(foot, a, b, other, bark.darkened(.11 * (i % 3)))
		var core := peak - Vector3.UP * .19
		var inner := core.lerp(a, .64)
		var end := core.lerp(b, .64)
		_geo.quad(a, b, end, inner, Color("b39165"))
		_geo.tri(inner, end, core, Color("3e3027"))
		if i % 2 == 0:
			var root := (u + v) * (.28 + .061 * cos(i * 1.4)) - Vector3.UP * .074
			var knee := peak * .57 + (u + v) * .096
			_geo.tri(foot, knee, root, bark)
			_geo.tri(root, knee, other, bark.darkened(.16))
			_geo.tri(a, a + (u + v) * .034 + Vector3.UP * .137, a.lerp(b, .34), Color("ba9162"))
	if tall:
		_geo.beam(Vector3(.059, .22, .08), Vector3(.23, .48, .32), .056, bark, .034, 5)
	return _finish(mat, 1.)


func fern(mat: Material) -> ArrayMesh:
	for j in 7:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, j * 2.398)
		var tip := axis * (.65 + .12 * sin(j)) + Vector3.UP * (.49 + .26 * cos(j * 2.58))
		_fan(Vector3.ZERO, tip, axis.cross(Vector3.UP) * .51, Color("72844b"), 3)
	_geo.beam(Vector3(-.73, .033, -.14), Vector3(.27, .071, -.6), .064, BARK, .034, 4)
	_geo.beam(Vector3(-.31, .066, -.34), Vector3(-.24, .14, -.68), .038, BARK, .009, 3)
	return _finish(mat, 1.)


func _finish(mat: Material, size: float) -> ArrayMesh:
	var arrays := _geo.mesh().surface_get_arrays(0)
	var total := _geo._vertices.size()
	while _uv.size() < total:
		_uv.append(Vector2(-1, -1))
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_VERTEX] = Transform3D.IDENTITY.scaled(Vector3.ONE * size) * _geo._vertices
	var flags := 0
	if _chase:
		# All six vertices of one spray share its local bounds. The shader
		# can clear an entire bough before rasterization without per-pixel
		# transparency, including during camera orbit.
		var bounds := PackedFloat32Array()
		bounds.resize(total * 4)
		for i in range(0, total, 6):
			if _uv[i].x < 0.:
				continue
			var center := (_geo._vertices[i] + _geo._vertices[i+2]) * .5 * size
			var radius := .5 * size * _geo._vertices[i].distance_to(_geo._vertices[i+2])
			for j in range(i, i + 6):
				bounds[4*j] = center.x
				bounds[4*j+1] = center.y
				bounds[4*j+2] = center.z
				bounds[4*j+3] = radius
		arrays[Mesh.ARRAY_CUSTOM0] = bounds
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	result.surface_set_material(0, mat)
	return result
