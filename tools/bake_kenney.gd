## Run in an isolated staging project with the Kenney models from docs/assets.md.
## Converts static GLBs into a single mesh per prop, baking child transforms
## and palette textures into vertex colors so all props share one material.
extends SceneTree

const KITS := {
	"Furniture":
	(
		"kitchenFridge kitchenStove kitchenSink kitchenCabinet kitchenCabinetDrawer"
		+ " kitchenCabinetUpper bedSingle bedDouble bookcaseOpen books chair desk "
		+ "rugRectangle loungeSofa sideTableDrawers lampRoundTable cardboardBoxOpen "
		+ "televisionVintage radio table pottedPlant"
	),
	"Nature":
	(
		"rock_largeA log_stack stump_old plant_bushDetailed tree_detailed_fall "
		+ "tree_oak_dark tent_detailedOpen campfire_logs "
		+ "rock_largeD rock_tallB rock_smallFlatC log_large tree_pineTallB_detailed "
		+ "tree_pineRoundC tree_pineDefaultB tree_thin_dark tree_detailed tree_oak_fall "
		+ "plant_bushLarge grass_leafsLarge flower_yellowA stump_oldTall"
	),
	"Survival": "box-large barrel",
	"Food": "can can-open mug"
}

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()


func _initialize() -> void:
	var library := MeshLibrary.new()
	for kit in KITS:
		var folder := "GLTF" if kit in ["Furniture", "Nature"] else "GLB"
		var base := "res://%s Kit/Models/%s format/" % [kit, folder]
		for prop in KITS[kit].split(" "):
			var scene: Node3D = load(base + prop + ".glb").instantiate()
			vertices.clear()
			normals.clear()
			colors.clear()
			_visit(scene, Transform3D.IDENTITY)
			scene.free()
			var bounds := AABB(vertices[0], Vector3.ZERO)
			for point in vertices:
				bounds = bounds.expand(point)
			var pivot := bounds.get_center()
			pivot.y = bounds.position.y
			for i in vertices.size():
				vertices[i] -= pivot
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = vertices
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_COLOR] = colors
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var id := library.get_last_unused_item_id()
			library.create_item(id)
			library.set_item_name(id, prop)
			library.set_item_mesh(id, mesh)
			print(prop, " ", bounds.size, " ", vertices.size() / 3, " ", colors[0])
	var result := ResourceSaver.save(library, "res://kenney.res", ResourceSaver.FLAG_COMPRESS)
	quit(result)


func _visit(node: Node3D, parent: Transform3D) -> void:
	var pose := parent * node.transform
	if node is MeshInstance3D:
		var mesh: Mesh = node.mesh
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var mat: StandardMaterial3D = mesh.surface_get_material(surface)
			var palette: Image
			if mat.albedo_texture:
				palette = mat.albedo_texture.get_image()
				if palette.is_compressed():
					palette.decompress()
			for i in arrays[Mesh.ARRAY_INDEX]:
				vertices.append(pose * arrays[Mesh.ARRAY_VERTEX][i])
				normals.append(
					(pose.basis.inverse().transposed() * arrays[Mesh.ARRAY_NORMAL][i]).normalized()
				)
				var tone := mat.albedo_color if palette else mat.albedo_color.srgb_to_linear()
				if palette:
					var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV][i]
					var pixel := Vector2i(uv * Vector2(palette.get_size()))
					tone *= palette.get_pixelv(
						pixel.clamp(Vector2i.ZERO, palette.get_size() - Vector2i.ONE)
					)
				# Fade the original saturated colors to fit the weathered district.
				tone = tone.lerp(Color.WHITE * tone.get_luminance(), .39)
				if tone.g > tone.r * 1.45 and tone.b > tone.r * 1.3:
					tone = Color("788047")
				tone.a = 1
				colors.append(tone.darkened(.14))
	for child in node.get_children():
		_visit(child, pose)
