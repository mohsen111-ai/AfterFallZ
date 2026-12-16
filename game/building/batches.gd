## One instanced draw per repeated model in a 24 m block. Collision and
## interaction stay per piece. Coalesce a cell load into one buffer update.
extends Node3D

var groups: Dictionary = {}
var _dirty: Dictionary = {}


func insert(id: String, body: StaticBody3D, model: Mesh) -> void:
	var p := body.position
	var key := "%d/%d/%d" % [floori(p.x / 24), floori(p.z / 24), model.get_instance_id()]
	body.set_meta("batch", key)
	if not groups.has(key):
		var node := MultiMeshInstance3D.new()
		var stream := MultiMesh.new()
		stream.transform_format = MultiMesh.TRANSFORM_3D
		stream.mesh = model
		node.multimesh = stream
		node.visibility_range_end = 84
		groups[key] = {"node": node, "poses": {}}
		add_child(node)
	groups[key].poses[id] = body.transform
	_mark(key)


func erase(id: String, body: StaticBody3D) -> void:
	var key: String = body.get_meta("batch")
	groups[key].poses.erase(id)
	_mark(key)


func _mark(key: String) -> void:
	if _dirty.is_empty():
		_flush.call_deferred()
	_dirty[key] = true


func _flush() -> void:
	for key in _dirty:
		var group: Dictionary = groups[key]
		if group.poses.is_empty():
			group.node.free()
			groups.erase(key)
			continue
		var stream: MultiMesh = group.node.multimesh
		stream.instance_count = group.poses.size()
		var i := 0
		for pose in group.poses.values():
			stream.set_instance_transform(i, pose)
			i += 1
	_dirty.clear()
