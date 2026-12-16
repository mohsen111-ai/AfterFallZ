"""Crop a first-person sleeve from the CC0 Quaternius Male_LongSleeve rig."""
from pathlib import Path
import sys

import bmesh
import bpy

rig = bpy.data.objects["HumanArmature"]
mesh = bpy.data.objects["BaseHuman"].data
rig.animation_data_clear()
for action in list(bpy.data.actions):
    if action.name != "Man_Punch":
        bpy.data.actions.remove(action)
rig.animation_data_create().action = bpy.data.actions["Man_Punch"]
bpy.context.scene.frame_set(0)

# Keep the authored weights and finger motion. Trim in bind space so the
# shoulder cut remains behind the camera throughout the visible motion.
arm = bmesh.new()
arm.from_mesh(mesh)
cut = [v for v in arm.verts if v.co.x > -.69 or not 3.3 < v.co.z < 4.11]
bmesh.ops.delete(arm, geom=cut, context="VERTS")
arm.to_mesh(mesh)
arm.free()
mesh.update()
while mesh.uv_layers:
    mesh.uv_layers.remove(mesh.uv_layers[0])
uv = mesh.uv_layers.new(name="Cuff")
for face in mesh.polygons:
    hand = mesh.materials[face.material_index].name == "Skin"
    face.use_smooth = False
    for i in face.loop_indices:
        v = mesh.vertices[mesh.loops[i].vertex_index]
        uv.data[i].uv = (-v.co.x / 3, .8 if hand else .2)
mesh.materials.clear()
bpy.ops.export_scene.gltf(
    filepath=str(Path(sys.argv[-1]).resolve()),
    export_format="GLB",
    export_animations=True,
    export_animation_mode="ACTIONS",
    export_skins=True,
    export_texcoords=True,
    export_materials="NONE",
)
