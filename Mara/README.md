# Mara • paused art study

The latest portrait is an unapproved, static head and shoulders study. Open sources/Mara-Face.blend in Blender 4.3.2. Textures are packed. Front, Profile and Three-quarter are the last studio views. Other renders are earlier work in progress. Skin-Sculpt-Normal.png is an experimental, untested bake for the unsubdivided cage.

To rebuild from Mara/ on Linux with Blender 4.3.2, Python 3.12, NumPy 2.3.5, Pillow 12.3.0 and SciPy 1.17.0, run the commands below in a fresh copy. They overwrite the outputs.

```
python3 src/verify.py
(cd src && python3 paint.py && python3 materials.py)
HEIGHT=2048 SAMPLES=104 ./review Front Three-quarter Profile save
./runbake
```

See [source credits](SOURCES.md). Earlier full-character iterations are archived separately in Previous.
