"""Export Zombie.blend and the adjacent ZombieTexture.png with Blender 4.3."""
from pathlib import Path
import sys

import bpy
from mathutils import Color

# Use the authored UV palette to identify fabric. The game supplies the shirt
# and trouser colors (white and black respectively) for each instance.
palette = {
    (203, 189, 171): "ffffff",
    (93, 112, 173): "000000",
    (228, 238, 176): "9d9e83",
    (209, 27, 54): "622d2e",
    (236, 239, 203): "e5dbb6",
    (174, 0, 13): "692b23",
    (220, 189, 116): "97715a",
}
mesh = bpy.data.objects["Zombie_Cylinder"].data
image = bpy.data.images["ZombieTexture.png"]
colors = mesh.color_attributes.new(name="Palette", type="BYTE_COLOR", domain="CORNER")
for loop in mesh.loops:
    u, v = mesh.uv_layers.active.data[loop.index].uv
    pixel = (int(v * image.size[1]) * image.size[0] + int(u * image.size[0])) * 4
    key = tuple(round(c * 255) for c in image.pixels[pixel:pixel + 3])
    rgb = Color([i / 255.0 for i in bytes.fromhex(palette[key])])
    colors.data[loop.index].color = (*rgb.from_srgb_to_scene_linear(), 1)
# Project onto the face in bind space. UVs deform with the head so the
# sockets stay in place even as the character hunches and turns.
# Store the rest pose for cloth patterns independently of the facial UVs.
# The second tile is the back of the garment, without pockets or fasteners.
cloth = mesh.uv_layers.new(name="Tailoring", do_init=False)
for face in mesh.polygons:
    x, y, z = face.center
    scalp = y > 7.4 or (y > 7.13 and x < 0) or (y > 6.91 and x < -.29)
    for i in face.loop_indices:
        point = mesh.vertices[mesh.loops[i].vertex_index].co
        cloth.data[i].uv = (.5 + point.z / 8 + int(x < -.13), point.y / 8)
        uv = mesh.uv_layers[0].data[i]
        uv.uv = (0, 0)
        if scalp:
            colors.data[i].color = (.01, .03, .75, 1)
        elif 6.57 < y < 7.41 and x > .065:
            uv.uv = (.5 + point.z, point.y - 6.5)
        elif colors.data[i].color[0] > .97 and (y < 4.32 or (y > 5.92 and z < -.26)):
            colors.data[i].color = (.6, .018, .62, 1)
mesh.uv_layers.active_index = 0
mesh.materials.clear()
mesh.color_attributes.active_color_index = 0
mesh.color_attributes.render_color_index = 0
rig = bpy.data.objects["Zombie"]
rig.animation_data_clear()
for action in list(bpy.data.actions):
    if action.name in {"ZombieCrawl", "ZombieBite"}:
        bpy.data.actions.remove(action)
        continue
    # Strip obsolete tracks left over from an earlier rig.
    for curve in list(action.fcurves):
        if curve.data_path.startswith('pose.bones["mixamorig_'):
            action.fcurves.remove(curve)
rig.animation_data_create().action = bpy.data.actions["ZombieIdle"]
bpy.context.scene.frame_set(0)
bpy.ops.export_scene.gltf(
    filepath=str(Path(sys.argv[-1]).resolve()),
    export_format="GLB",
    export_animations=True,
    export_animation_mode="ACTIONS",
    export_frame_step=2,
    export_skins=True,
    export_texcoords=True,
    export_materials="NONE",
    export_vertex_color="ACTIVE",
    export_active_vertex_color_when_no_material=True,
)
