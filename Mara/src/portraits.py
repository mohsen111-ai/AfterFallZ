"""Render the saved portrait through Cycles, with its native OIDN pass. Blender 5.2."""
from pathlib import Path
import bpy as B
import math,os,sys
root=Path(__file__).resolve().parents[1]
args=sys.argv[sys.argv.index('--')+1:]
B.ops.wm.open_mainfile(filepath=str(root/'sources/Mara-Face.blend'),load_ui=False,use_scripts=False)
sc=B.context.scene
sc.render.engine='CYCLES'
sc.render.threads_mode='FIXED'
sc.render.threads=4
sc.cycles.device='CPU'
sc.cycles.use_denoising=True
sc.cycles.denoiser='OPENIMAGEDENOISE'
sc.cycles.denoising_input_passes='RGB_ALBEDO_NORMAL'
sc.cycles.denoising_prefilter='ACCURATE'
sc.cycles.samples=int(os.getenv('SAMPLES',48))
sc.cycles.adaptive_min_samples=min(10,sc.cycles.samples)
sc.cycles.adaptive_threshold=.046
names={'Front':'Portrait','Check':'Front','Angle':'Three-quarter','Side':'Profile'}
for camera in args:
 sc.camera=B.data.objects[camera]
 sz=int(os.getenv('HEIGHT','1920'))
 sc.render.resolution_x=int(sz*.875)
 sc.render.resolution_y=sz
 sc.render.resolution_percentage=100
 sc.render.filepath=str(root/'renders'/(names.get(camera,camera)+'.png'))
 print('Rendering',camera,sc.render.resolution_x,sz,flush=True)
 B.ops.render.render(write_still=True)
