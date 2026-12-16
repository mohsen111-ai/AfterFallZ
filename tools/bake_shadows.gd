## Run with the Godot editor after importing the project. Only positions and
## triangle indices are needed for the shadows of opaque, static meshes.
extends SceneTree

const Geometry = preload("res://world/geometry.gd")
const Vehicles = preload("res://world/vehicles.gd")
const Fallen = preload("res://world/fallen.gd")

var library := MeshLibrary.new()


func _initialize() -> void:
	for key in Vehicles.FLEET:
		var scene: Node3D = Vehicles.FLEET[key].instantiate()
		var model: MeshInstance3D = scene.find_children("*", "MeshInstance3D")[0]
		_bake(key, model.mesh, 2100)
		scene.free()
	for entry in Fallen.ROAD + Fallen.HOMES.values():
		var key: String = entry[0]
		if library.find_item_by_name(key) < 0:
			_bake(key, Geometry.model(key), 360)
	quit(ResourceSaver.save(library, "res://art/shadows.res", ResourceSaver.FLAG_COMPRESS))


func _bake(key: String, source: Mesh, budget: int) -> void:
	# Weld across color and normal seams before simplifying.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point in source.get_faces():
		surface.add_vertex(point)
	surface.index()
	var arrays := surface.commit_to_arrays()
	var levels := ImporterMesh.new()
	levels.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	levels.generate_lods(75, 0, [])
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for level in levels.get_surface_lod_count(0):
		indices = levels.get_surface_lod_indices(0, level)
		if indices.size() <= budget * 3:
			break
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var reduced := SurfaceTool.new()
	reduced.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in indices:
		reduced.add_vertex(vertices[index])
	reduced.index()
	var id := library.get_last_unused_item_id()
	library.create_item(id)
	library.set_item_name(id, key)
	library.set_item_mesh(id, reduced.commit())
	print(key, "  ", indices.size() / 3, " triangles")
