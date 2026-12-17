import bpy as B, os
from pathlib import Path
root=Path(B.data.filepath).resolve().parents[1]
sc=B.context.scene
B.ops.object.select_all(action='DESELECT')
hi=B.data.objects['Mara | sculpt']
low=hi.copy();low.data=hi.data.copy();sc.collection.objects.link(low)
low.modifiers.clear()
hi.modifiers[0].render_levels=2;hi.modifiers[0].levels=2
# Capture the smoothed sculpt and microdetail together on the control cage.
img=B.data.images.new('CageDetail',2048,2048,alpha=False,float_buffer=True)
img.colorspace_settings.name='Non-Color'
img.generated_color=(.5,.5,1.,1.)
m=B.data.materials.new('Bake target')
m.use_nodes=True
low.data.materials[0]=m
tex=m.node_tree.nodes.new('ShaderNodeTexImage');tex.image=img
m.node_tree.nodes.active=tex
hi.select_set(True);low.select_set(True);B.context.view_layer.objects.active=low
sc.render.engine='CYCLES';sc.cycles.samples=1
sc.render.bake.normal_space='TANGENT'
sc.render.bake.use_selected_to_active=True
sc.render.bake.cage_extrusion=.00105
sc.render.bake.max_ray_distance=.0028
sc.render.bake.margin=12
sc.render.bake.use_clear=False
B.ops.object.bake(type='NORMAL')
img.filepath_raw=str(root/'textures/Skin-Sculpt-Normal.png')
img.file_format='PNG';img.save()
