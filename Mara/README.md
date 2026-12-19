# Mara · Face study 04

Open [the packed project](sources/Mara-Face.blend) in Blender 4.3.2 or inspect the [GLB](sources/Mara-Face.glb). The four neutral studio views were rendered from this project with Cycles on CPU. The [glTF report](sources/Mara-Face.glb.json) covers export validity. The model has no in-game performance measurements yet.

The proportions, midline profile, eye and lid placement are in [anatomy.py](src/anatomy.py). The head and hair builders add lashes, brows, lip geometry and hair locks. The UV skin set includes 2K base color, normal and roughness. The earlier full-character iterations are in [Previous](../Previous).

To regenerate from this directory in a clean copy, use Blender 4.3.2, Python 3.12, NumPy, Pillow and SciPy. The following commands overwrite the outputs.

```sh
python3 src/verify.py
(cd src && python3 paint.py && python3 materials.py)
./review save
```

To render the packed project using Blender 5.2's Python module with native Open Image Denoise, run the following command in an environment with bpy 5.2.0.

```sh
HEIGHT=1728 SAMPLES=24 python3.13 src/portraits.py -- Check Angle Side Front
```

[Source manifest](SOURCES.md)
