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
var _models: Array[ArrayMesh] = []
var _selected := PackedByteArray()
# Dense per-species lists, with one extra list for the shared skyline batch.
var _members: Array[Array] = []
var _slots := PackedInt32Array()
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
	_models.append(model)


func set_chase(enabled: bool) -> void:
	for i in _near.size():
		_near[i].mesh = _models[i].get_meta("chase_mesh") if enabled else _models[i]


func finish(mesh: Mesh) -> void:
	multimesh = _batch(mesh, _poses.size(), true)
	_selected.resize(_poses.size())
	_slots.resize(_poses.size())
	for group in _near.size() + 1:
		_members.append([])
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
		if not first and close == _selected[i]:
			continue
		if not first:
			# Fill the vacated instance with the last member of its batch.
			# A crossing now rewrites at most two transforms.
			var old := _types[i] if _selected[i] else _near.size()
			var tail: int = _members[old].pop_back()
			if tail != i:
				_members[old][_slots[i]] = tail
				_place(old, _slots[i], tail)
		var group := _types[i] if close else _near.size()
		_place(group, _members[group].size(), i)
		_members[group].append(i)
		_selected[i] = close
		dirty = true
	if dirty:
		for k in _near.size():
			_near[k].visible_instance_count = _members[k].size()
		multimesh.visible_instance_count = _members.back().size()
		_count = _poses.size() - _members.back().size()


func _place(group: int, slot: int, id: int) -> void:
	_slots[id] = slot
	if group == _near.size():
		multimesh.set_instance_transform(slot, _far[id])
		multimesh.set_instance_color(slot, _tints[id])
		multimesh.set_instance_custom_data(slot, _profiles[id])
	else:
		_near[group].set_instance_transform(slot, _poses[id])
		_near[group].set_instance_color(slot, _tints[id])
