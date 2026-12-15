"""Bake static poses in Blender 4.3.2 in an isolated directory. See docs/assets.md."""

import math
import struct
from pathlib import Path

import bpy
from mathutils import Matrix, Vector


LENGTHS = {
    "Bus": 8.4, "Wolf": 1.85, "RedFox": 1.32, "Ambulance": 5.4,
    "TrafficCone": .72, "BasicCar": 4.34,
}
SHIRTS = {
    "Male_Casual": (.098, .16, .19),
    "Female_Casual": (.26, .081, .038),
    "Male_LongSleeve": (.18, .15, .09),
}
BUS_COLORS = {
    "Top": (.56, .38, .11), "Bottom": (.21, .14, .046),
    "Windows": (.046, .079, .089), "Window": (.046, .079, .089),
}


def pose(scene, name):
    if name not in SHIRTS:
        scene.frame_set(1)
        return
    rig = next(o for o in scene.objects if o.type == "ARMATURE")
    death = next(a for a in bpy.data.actions if "Death" in a.name)
    rig.animation_data_create().action = death
    rig.animation_data.use_nla = False
    scene.frame_set(int(death.frame_range[1]))
    rig.animation_data_clear()
    for key, angle in [("UpperArm.L", .23), ("UpperArm.R", -.34), ("Head", .21)]:
        bone = rig.pose.bones.get(key)
        if bone and name != "Male_Casual":
            rotation = -angle if name == "Female_Casual" else angle
            bone.rotation_quaternion.rotate(Matrix.Rotation(rotation, 3, "Y"))


def palette(name, material):
    if not material:
        return (.3, .24, .2)
    color = material.diffuse_color[:3]
    if material.use_nodes and name not in SHIRTS:
        for node in material.node_tree.nodes:
            if node.type in ("BSDF_DIFFUSE", "BSDF_PRINCIPLED"):
                color = node.inputs[0].default_value[:3]
    if name == "Bus":
        return BUS_COLORS.get(material.name, color)
    if material.name.startswith("Shirt"):
        return SHIRTS[name]
    return color


def triangles(scene, name):
    scene.view_layers[0].update()
    graph = bpy.context.evaluated_depsgraph_get()
    for source in scene.objects:
        if source.type != "MESH" or source.hide_render:
            continue
        obj = source.evaluated_get(graph)
        mesh = obj.to_mesh()
        mesh.calc_loop_triangles()
        mirrored = obj.matrix_world.to_3x3().determinant() < 0
        for tri in mesh.loop_triangles:
            material = mesh.materials[tri.material_index] if mesh.materials else None
            color = palette(name, material)
            points = [obj.matrix_world @ mesh.vertices[i].co for i in tri.vertices]
            if name == "BasicCar":
                if "Wheels" in source.name:
                    color = (.024, .021, .019)
                elif sum(v.z for v in points) / 3 > 1.0 and abs(tri.normal.z) < .75:
                    color = (.027, .055, .066)
                else:
                    color = (.27, .135, .093)
            if mirrored:
                points.reverse()
            yield points, color
        obj.to_mesh_clear()


def bounds(tris):
    vertices = [point for points, _ in tris for point in points]
    return [Vector(fn(p[i] for p in vertices) for i in range(3)) for fn in (min, max)]


def convert(source):
    name = source.stem.replace(" ", "")
    bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False, use_scripts=False)
    scene = bpy.context.scene
    pose(scene, name)
    tris = list(triangles(scene, name))
    animal = name in ("Wolf", "RedFox")
    if animal:
        lo, hi = bounds(tris)
        size = hi - lo
        turn = Matrix.Rotation(math.pi / 2, 3, "Y" if size.x < size.y else "X")
    elif name == "Bus":
        turn = Matrix.Rotation(math.pi / 2, 3, "Z") @ Matrix.Rotation(.17, 3, "X")
    if animal or name == "Bus":
        tris = [([turn @ p for p in points], color) for points, color in tris]
    lo, hi = bounds(tris)
    scale = LENGTHS.get(name, 1.81) / max(hi - lo)
    pivot = (lo + hi) / 2
    pivot.z = lo.z
    # Godot uses clockwise front faces and Y up. Export positions and RGB8.
    with open(name + ".bin", "wb") as stream:
        for points, color in tris:
            rgb = [int(222 * max(0, min(1, v)) ** .46) for v in color]
            for point in reversed(points):
                x, y, z = (point - pivot) * scale
                if animal:
                    z *= .76
                if name == "Bus":
                    x *= .78
                stream.write(struct.pack("<fffBBB", x, z, -y, *rgb))


if __name__ == "__main__":
    for path in sorted((Path.cwd() / "models").glob("*.blend")):
        convert(path)
