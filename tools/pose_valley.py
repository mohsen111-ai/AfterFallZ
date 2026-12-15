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
    "Male_Casual": (.074, .17, .27),
    "Male_Suit": (.045, .05, .058),
    "Female_Alternative": (.068, .11, .086),
    "Female_Dress": (.14, .05, .14),
    "Female_TankTop": (.56, .46, .31),
    "Male_Shirt": (.45, .38, .24),
    "Female_Casual": (.26, .081, .038),
    "Male_LongSleeve": (.18, .15, .09),
}
BUS_COLORS = {
    "Top": (.56, .38, .11), "Bottom": (.21, .14, .046),
    "Windows": (.046, .079, .089), "Window": (.046, .079, .089),
}


# Offsets in degrees around each joint in the ground plane. Preserve the
# authored rig weights and bend directions. Each entry is a separate pose.
POSES = [
    (0, 0, 0, 0, 6), (12, 86, -8, -22, -11),
    (32, 124, -28, -118, 8), (-49, 44, -15, -101, -17),
    (19, 108, 48, -55, 19), (36, 114, 2, -5, -16),
    (-14, 55, -22, -104, 6), (13, 83, 14, -77, 17),
]
# Abduction around each hip. Move the IK target with the foot so leg
# lengths and the height of the knees above the floor stay consistent.
STANCE = [(3, 18), (24, 4), (5, 5), (8, 26), (15, 9), (2, 3), (22, 14), (5, 12)]
ALT_FABRIC = [
    (.24, .083, .042), (.048, .082, .102), (.148, .20, .24), (.16, .17, .08),
    (.05, .17, .145), (.23, .11, .06), (.28, .24, .12), (.08, .13, .17),
]


def pose(scene, name, alternate):
    if name not in SHIRTS:
        scene.frame_set(1)
        return
    rig = next(o for o in scene.objects if o.type == "ARMATURE")
    death = next(a for a in bpy.data.actions if "Death" in a.name)
    rig.animation_data_create().action = death
    rig.animation_data.use_nla = False
    scene.frame_set(int(death.frame_range[1]))
    rig.animation_data_clear()
    index = list(SHIRTS).index(name)
    offsets = POSES[(index + (3 if alternate else 0)) % len(POSES)]
    bones = ["UpperArm.L", "LowerArm.L", "UpperArm.R", "LowerArm.R", "Head"]
    world = rig.matrix_world.copy()
    left, right = STANCE[(index + (5 if alternate else 0)) % len(STANCE)]
    for side, angle in (("L", -left), ("R", right)):
        center = Matrix.Translation(world @ rig.pose.bones["UpperLeg." + side].head)
        rotation = Matrix.Rotation(math.radians(angle), 4, "Z")
        for control in ("Foot.", "PoleTarget."):
            bone = rig.pose.bones[control + side]
            matrix = world @ bone.matrix
            bone.matrix = world.inverted() @ center @ rotation @ center.inverted() @ matrix
        scene.view_layers[0].update()
    for key, degrees in zip(bones, offsets):
        bone = rig.pose.bones[key]
        matrix = world @ bone.matrix
        center = Matrix.Translation(matrix.translation)
        rotation = Matrix.Rotation(math.radians(degrees), 4, "Z")
        bone.matrix = world.inverted() @ center @ rotation @ center.inverted() @ matrix
        scene.view_layers[0].update()


def palette(name, material, alternate):
    if not material:
        return (.3, .24, .2)
    color = material.diffuse_color[:3]
    if material.use_nodes and name not in SHIRTS:
        for node in material.node_tree.nodes:
            if node.type in ("BSDF_DIFFUSE", "BSDF_PRINCIPLED"):
                color = node.inputs[0].default_value[:3]
    if name == "Bus":
        return BUS_COLORS.get(material.name, color)
    if name in SHIRTS:
        if material.name.startswith(("Shirt", "Dress", "Jacket", "LightJacket")):
            return ALT_FABRIC[list(SHIRTS).index(name)] if alternate else SHIRTS[name]
        if material.name.startswith("Pants") and alternate:
            return (.11, .092, .066)
        if name == "Female_Alternative" and material.name == "Hair":
            return (.092, .039, .013)
        if alternate and material.name.startswith("Hair"):
            return (.03, .023, .018)
    return color


def triangles(scene, name, alternate):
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
            color = palette(name, material, alternate)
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


def convert(source, alternate=False):
    name = source.stem.replace(" ", "")
    bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False, use_scripts=False)
    scene = bpy.context.scene
    pose(scene, name, alternate)
    tris = list(triangles(scene, name, alternate))
    animal = name in ("Wolf", "RedFox")
    if animal:
        lo, hi = bounds(tris)
        size = hi - lo
        turn = Matrix.Rotation(math.pi / 2, 3, "Y" if size.x < size.y else "X")
    elif name == "Bus":
        turn = Matrix.Rotation(math.pi / 2, 3, "Z") @ Matrix.Rotation(.17, 3, "X")
    elif name in SHIRTS:
        index = list(SHIRTS).index(name)
        turn = Matrix.Rotation(math.pi if ((index % 2 == 0) == alternate) else 0, 3, "Y")
    if animal or name == "Bus" or name in SHIRTS:
        tris = [([turn @ p for p in points], color) for points, color in tris]
    lo, hi = bounds(tris)
    length = 1.71 if name.startswith("Female") else 1.83
    scale = LENGTHS.get(name, length) / max(hi - lo)
    pivot = (lo + hi) / 2
    pivot.z = lo.z
    # Godot uses clockwise front faces and Y up. Export positions and RGB8.
    with open(name + ("_B" if alternate else "") + ".bin", "wb") as stream:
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
        if path.stem in SHIRTS:
            convert(path, True)
