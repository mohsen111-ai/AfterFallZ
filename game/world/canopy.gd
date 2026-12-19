## A 100 m cell is too wide to use one LOD for every tree. Keep all distant
## species in one draw and move only nearby trees into full branch batches.
extends MultiMeshInstance3D

const Atlas = preload("res://world/atlas.gd")

var _poses: Array[Transform3D] = []
var _far: Array[Transform3D] = []
var _tints := PackedColorArray()
var _profiles := PackedColorArray()
var _types := PackedInt32Array()
var _near: Array[MultiMesh] = []
var _selected := PackedByteArray()
var _count := 0
var _eye := Vector2.INF
var _radius := 0.


func _batch(mesh: Mesh, count: int, distant: bool) -> MultiMesh:
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.mesh = mesh
	group.use_colors = true
	group.use_custom_data = distant
	group.instance_count = count
	group.visible_instance_count = 0
	return group


func include(model: ArrayMesh, poses: Array[Transform3D], colors: PackedColorArray) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = _batch(model, poses.size(), false)
	node.cast_shadow = SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var shape: Vector3 = model.get_meta("profile")
	var dye: Color = model.get_meta("dye")
	var broadleaf: bool = model.get_meta("broadleaf")
	for i in poses.size():
		var pose := poses[i]
		_types.append(_near.size())
		_poses.append(pose)
		_tints.append(colors[i])
		# The distant mesh has a six metre span and ten metre height.
		var scale := Vector3(shape.x / 3., shape.y / 10., shape.x / 3.)
		_far.append(pose.scaled_local(scale))
		_profiles.append(Color(dye.r, dye.g, dye.b, shape.z + (10. if broadleaf else 0.)))
	_near.append(node.multimesh)


func finish(mesh: Mesh) -> void:
	multimesh = _batch(mesh, _poses.size(), true)
	_selected.resize(_poses.size())
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	set_meta("reach", 205.)
	set_meta("cover", false)


func follow(point: Vector2, radius: float) -> void:
	var first := _eye == Vector2.INF
	if not first and radius == _radius and point.distance_squared_to(_eye) < 4.:
		return
	_eye = point
	_radius = radius
	# Skip whole cells when even the nearest corner is out of range.
	var nearest := point.clamp(Vector2.ZERO, Vector2.ONE * Atlas.CELL)
	if not first and _count == 0 and point.distance_squared_to(nearest) > radius * radius:
		return
	var dirty := first
	for i in _poses.size():
		var p := _poses[i].origin
		var limit := radius + (4. if _selected[i] else 0.)
		var close := int(point.distance_squared_to(Vector2(p.x, p.z)) < limit * limit)
		if close != _selected[i]:
			_selected[i] = close
			dirty = true
	if not dirty:
		return
	var counts := PackedInt32Array()
	counts.resize(_near.size())
	var far_count := 0
	for i in _poses.size():
		if _selected[i]:
			var k := _types[i]
			_near[k].set_instance_transform(counts[k], _poses[i])
			_near[k].set_instance_color(counts[k], _tints[i])
			counts[k] += 1
		else:
			multimesh.set_instance_transform(far_count, _far[i])
			multimesh.set_instance_color(far_count, _tints[i])
			multimesh.set_instance_custom_data(far_count, _profiles[i])
			far_count += 1
	for k in _near.size():
		_near[k].visible_instance_count = counts[k]
	multimesh.visible_instance_count = far_count
	_count = _poses.size() - far_count
