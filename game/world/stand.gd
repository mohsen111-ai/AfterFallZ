## Branch fans, coppiced crowns and ferns use a single cutout atlas. The outer
## index set keeps the same species silhouette as the detailed near mesh.
extends RefCounted
const Geometry = preload("res://world/geometry.gd")
const BARK := Color("594033")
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


func _limbs(pine: bool, far: bool, leaf: Color, spin: float, low: float, width: float) -> void:
	var top := Vector3.UP * 10
	var base := Vector3.UP * low
	_geo.beam(Vector3.DOWN * .25, top * .84, .23, BARK, .064, 3 if far else 6)
	if not far:
		for j in 6:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, spin + j * 2.38)
			var rib := axis.cross(Vector3.UP) * .16
			var foot := axis * (.67 + .21 * sin(j * 3.77)) - Vector3.UP * .14
			var knee := Vector3.UP * (.62 + .31 * sin(j * 1.91))
			_geo.tri(knee, foot, rib - Vector3.UP * .11, BARK)
			_geo.tri(knee, -rib - Vector3.UP * .11, foot, BARK.darkened(.22))
		# Overlapping, drooping boughs leave irregular gaps from underneath.
		if pine:
			for j in 5:
				var branch := Vector3.RIGHT.rotated(Vector3.UP, spin + j * TAU / 5)
				var side := branch.cross(Vector3.UP)
				var foot := base + Vector3.UP * (.14 + .36 * sin(j * 2.7))
				_fan(
					foot,
					foot + branch * width * .73 - Vector3.UP * .73,
					side * width * .32 + Vector3.UP * .31,
					leaf.darkened(.28),
					2
				)
		for i in 19 if pine else 8:
			var t := i / (19. if pine else 8.)
			var axis := Vector3.RIGHT.rotated(Vector3.UP, spin + i * 2.398)
			var p := base.lerp(top, .83 * t)
			var reach := width * (.84 + .19 * sin(i * 7.1)) * (1. - .71 * t if pine else .69)
			var end := p + axis * reach
			end.y += -.72 + .55 * sin(i * 4.72) + t * 1.39 if pine else 1.23
			if not pine or i % 5 == 0:
				_geo.beam(p, end.lerp(p, .34), .066 if pine else .13, BARK, .02, 3)
			var fan := axis.cross(Vector3.UP) * width * (.30 - .135 * t if pine else .62)
			var color := leaf.darkened(.18 * (1. - t))
			if pine:
				_fan(p, end, fan + Vector3.UP * (.52 - .34 * t), color, 2)
			else:
				_fan(end - Vector3.UP * 1.8, end + Vector3.UP * 1.78, fan, color, 1)
	for j in 2 if far else 3:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, spin + j * PI / (2 if far else 3))
		_fan(base - Vector3.UP * .49, top + axis * .17, axis * width, leaf, 0 if pine else 1)


func tree(key: String, height: float, mat: Material) -> ArrayMesh:
	var pine := key == "pine" or key.begins_with("tree_pine")
	var spin := (key.hash() % 250) * .01
	var leaf := Color("4c654f") if pine else Color("788344")
	if key.ends_with("_fall"):
		leaf = Color("b27538")
	if key == "tree_thin_dark":
		leaf = Color("597148")
	var low := 2.59 if key == "pine" else (4.0 if "Tall" in key else 1.7 + .67 * sin(spin * 5.))
	var width := 2.82 if pine else 3.65
	width *= .96 + .145 * sin(spin * 7.)
	_limbs(pine, false, leaf, spin, low, width)
	var split := _geo._vertices.size()
	_limbs(pine, true, leaf, spin, low, width)
	return _finish(mat, height / 10., split)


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
	return _finish(mat, 1., 0)


func fern(mat: Material) -> ArrayMesh:
	for j in 7:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, j * 2.398)
		var tip := axis * (.65 + .12 * sin(j)) + Vector3.UP * (.49 + .26 * cos(j * 2.58))
		_fan(Vector3.ZERO, tip, axis.cross(Vector3.UP) * .51, Color("72844b"), 3)
	_geo.beam(Vector3(-.73, .033, -.14), Vector3(.27, .071, -.6), .064, BARK, .034, 4)
	_geo.beam(Vector3(-.31, .066, -.34), Vector3(-.24, .14, -.68), .038, BARK, .009, 3)
	return _finish(mat, 1., 0)


func _finish(mat: Material, size: float, split: int) -> ArrayMesh:
	var arrays := _geo.mesh().surface_get_arrays(0)
	var total := _geo._vertices.size()
	while _uv.size() < total:
		_uv.append(Vector2(-1, -1))
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_VERTEX] = Transform3D.IDENTITY.scaled(Vector3.ONE * size) * _geo._vertices
	var lods := {}
	if split > 0:
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(split))
		lods[.082] = PackedInt32Array(range(split, total))
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	result.surface_set_material(0, mat)
	return result
