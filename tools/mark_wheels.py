"""Tag connected wheel surfaces on the four simplified CC BY 4.0 vehicles.

Run after bake_vehicles.mjs. Source and attribution are in docs/assets.md.
UV.x is a binary animation mask. Never rotate just one corner of a triangle.
"""
import json
from math import hypot
from pathlib import Path
from struct import pack, unpack_from

AXLES = {
    "conquer": (.706, .355, 1.743, -1.271),
    "doutrive": (.729, .286, 1.404, -1.323),
    "bokaroo": (.782, .390, 1.429, -1.184),
    "shvan": (.828, .350, 1.778, -1.357),
}


def mark(name, track, radius, front, rear):
    path = Path("game/art/vehicles") / (name + "-field.glb")
    raw = path.read_bytes()
    size, = unpack_from("<I", raw, 12)
    doc = json.loads(raw[20:20 + size])
    data = raw[28 + size:]
    mesh = doc["meshes"][0]["primitives"][0]
    attrs = mesh["attributes"]
    pos = doc["accessors"][attrs["POSITION"]]
    idx = doc["accessors"][mesh["indices"]]
    views = doc["bufferViews"]
    assert pos["componentType"] == 5126 and idx["componentType"] == 5123
    view = views[pos["bufferView"]]
    offset = view.get("byteOffset", 0) + pos.get("byteOffset", 0)
    verts = [unpack_from("<3f", data, offset + i * view["byteStride"])
             for i in range(pos["count"])]
    start = views[idx["bufferView"]]["byteOffset"] + idx.get("byteOffset", 0)
    indices = unpack_from("<%dH" % idx["count"], data, start)
    parent = list(range(len(verts)))

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for i in range(0, len(indices), 3):
        a, b, c = indices[i:i+3]
        parent[root(a)] = parent[root(b)] = root(c)
    fixed = set()
    for i, (x, y, z) in enumerate(verts):
        distance = hypot(y-radius, z-(front if z > 0 else rear))
        if abs(abs(x)-track) > radius*.52 or distance > radius*1.025:
            fixed.add(root(i))
    flags = [root(i) not in fixed for i in range(len(verts))]
    for axis in (front, rear):
        for side in (-1, 1):
            assert sum(f and x*side > 0 and z*axis > 0
                       for f, (x, y, z) in zip(flags, verts)) > 100
    mask = b"".join(pack("<2f", flag, 0) for flag in flags)
    if "TEXCOORD_0" in attrs:
        uv = views[doc["accessors"][attrs["TEXCOORD_0"]]["bufferView"]]
        assert data[uv["byteOffset"]:] == mask, "Regenerate clean meshes before changing masks"
        return
    attrs["TEXCOORD_0"] = len(doc["accessors"])
    doc["accessors"].append(dict(bufferView=len(views), componentType=5126,
                                 count=len(flags), type="VEC2"))
    views.append(dict(buffer=0, byteOffset=len(data), byteLength=len(mask), target=34962))
    data += mask
    doc["buffers"][0]["byteLength"] = len(data)
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    path.write_bytes(pack("<4s4I", b"glTF", 2, 28+len(header)+len(data),
                          len(header), 0x4E4F534A) + header
                     + pack("<II", len(data), 0x004E4942) + data)
    print(name, sum(flags), "wheel vertices")


if __name__ == "__main__":
    for model, params in AXLES.items():
        mark(model, *params)
