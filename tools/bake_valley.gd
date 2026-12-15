## Run after pose_valley.py in the isolated staging project described in docs/assets.md.
extends SceneTree


func _initialize() -> void:
	var kit := MeshLibrary.new()
	for file in DirAccess.get_files_at("res://"):
		if not file.ends_with(".bin"):
			continue
		var f := FileAccess.open("res://" + file, FileAccess.READ)
		if not f or f.get_length() == 0 or f.get_length() % 45 != 0:
			push_error("Expected complete triangles in " + file)
			quit(1)
			return
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		while f.get_position() < f.get_length():
			var i := vertices.size()
			for j in 3:
				vertices.append(Vector3(f.get_float(), f.get_float(), f.get_float()))
				colors.append(Color8(f.get_8(), f.get_8(), f.get_8()))
			var n := (
				(vertices[i + 2] - vertices[i]).cross(vertices[i + 1] - vertices[i]).normalized()
			)
			for j in 3:
				normals.append(n)
		var mesh := ArrayMesh.new()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = vertices
		a[Mesh.ARRAY_NORMAL] = normals
		a[Mesh.ARRAY_COLOR] = colors
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var id := kit.get_last_unused_item_id()
		kit.create_item(id)
		kit.set_item_name(id, file.get_basename())
		kit.set_item_mesh(id, mesh)
	if kit.get_item_list().size() != 9:
		push_error("Expected all nine meshes")
		quit(1)
		return
	quit(ResourceSaver.save(kit, "res://valley.res", ResourceSaver.FLAG_COMPRESS))
