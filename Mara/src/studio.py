import bpy as B
from pathlib import Path
import numpy as np,os,pickle,sys,math
from mathutils import Vector
from math import radians as rad,sin,cos
root=Path(__file__).resolve().parents[1]
args=sys.argv[sys.argv.index('--')+1:]
B.ops.wm.read_factory_settings(use_empty=True)
sc=B.context.scene
link=sc.collection.objects.link
rig,objects=pickle.load(open(root/'src/design.pkl','rb'))
maps=pickle.load(open(root/'src/uv.pkl','rb'))
def finish(name,rough,metal=0.,spec=.33,vc=False):
 m=B.data.materials.new(name);m.use_nodes=True
 bs=m.node_tree.nodes['Principled BSDF']
 bs.inputs['Roughness'].default_value=rough;bs.inputs['Metallic'].default_value=metal;bs.inputs['Specular IOR Level'].default_value=spec
 if vc:
  col=m.node_tree.nodes.new('ShaderNodeVertexColor');col.layer_name='Dye';col.location=(-640,340)
  m.node_tree.links.new(col.outputs[0],bs.inputs['Base Color'])
 return m
def tex(m,kind,name,index,normalPower=1):
 t=m.node_tree.nodes.new('ShaderNodeTexImage');t.location=(-720,330-index*340)
 t.image=B.data.images.load(str(root/'textures'/(name+'.png')),check_existing=True)
 if kind!='Base Color':t.image.colorspace_settings.name='Non-Color'
 out=t.outputs[0]
 if kind=='Normal':
  n=m.node_tree.nodes.new('ShaderNodeNormalMap');n.location=(-350,-290)
  n.inputs[0].default_value=normalPower;m.node_tree.links.new(out,n.inputs['Color']);out=n.outputs[0]
 m.node_tree.links.new(out,m.node_tree.nodes['Principled BSDF'].inputs[kind])
def pbr(title,key):
 m=finish(title,.55)
 for i,(pin,tag) in enumerate([('Base Color','BaseColor'),('Roughness','Roughness'),('Normal','Normal')]):tex(m,pin,key+'-'+tag,i)
 return m
skin=pbr('Skin | UV portrait','Skin')
bs=skin.node_tree.nodes['Principled BSDF']
bs.inputs['Specular IOR Level'].default_value=.37
bs.inputs['Subsurface Weight'].default_value=.16
bs.inputs['Subsurface Scale'].default_value=.0029
bs.inputs['Subsurface Radius'].default_value=(1.,.49,.31)

eye=finish('Hazel | wet cornea',.114,0,.58)
tex(eye,'Base Color','Hazel',0)
def dyed(title,key,spec):
 m=pbr(title,key)
 nodes=m.node_tree.nodes;bs=nodes['Principled BSDF'];bs.inputs['Specular IOR Level'].default_value=spec
 m1=nodes.new('ShaderNodeMixRGB');m1.blend_type='MULTIPLY';m1.inputs[0].default_value=1;m1.location=(-310,380)
 tint=nodes.new('ShaderNodeVertexColor');tint.layer_name='Dye';tint.location=(-710,550)
 for dest,src in [(1,nodes['Image Texture']),(2,tint)]:m.node_tree.links.new(src.outputs[0],m1.inputs[dest])
 m.node_tree.links.new(m1.outputs[0],bs.inputs['Base Color'])
 return m
fibers=dyed('Chestnut | swept fiber','Chestnut',.28)
dark=finish('Lashes and mouth',.62,0,.21,True)
gold=finish('Aged brass',.295,.82,.5,True)
fabric=dyed('Workwear | woven twill','Twill',.21)
bust=B.data.objects.new('MARA   /   face study',None);link(bust)
for name,p,f,c,w,mat,fac in objects:
 mesh=B.data.meshes.new(name);mesh.from_pydata([(x*.01,-z*.01,y*.01) for x,y,z in p],[],f);mesh.update()
 obj=B.data.objects.new(name,mesh);link(obj);obj.parent=bust
 obj.data.materials.append(skin if name.startswith('Mara |') else eye if name.startswith('Eyes |') else gold if mat==1 else fibers if name.startswith('Chestnut') else dark if name.startswith(('Mouth','Lash')) else fabric)
 if name in maps:
  att=mesh.uv_layers.new(name='Atlas')
  att.data.foreach_set('uv',np.vstack(maps[name]).astype('f').ravel())
 if mesh.materials[0] not in [skin,eye]:
  att=mesh.color_attributes.new(name='Dye',type='BYTE_COLOR',domain='CORNER')
  rgba=np.ones((len(c),4),dtype='f');rgba[:,:3]=np.minimum(c*(1.19 if mesh.materials[0]==fibers else 1.1 if mesh.materials[0]==fabric else 1),1);att.data.foreach_set('color_srgb',rgba.ravel())
  mesh.color_attributes.active_color_index=0;mesh.color_attributes.render_color_index=0
 for poly in mesh.polygons:poly.use_smooth=True
 if name.startswith(('Mara |','Eyes |')):
  mod=obj.modifiers.new('Sculpt preview','SUBSURF');mod.levels=1;mod.render_levels=1
 elif not name.startswith('Chestnut'):mesh.set_sharp_from_angle(angle=rad(58))
def aim(obj,pt):obj.rotation_euler=(Vector(pt)-obj.location).to_track_quat('-Z','Y').to_euler()
world=B.data.worlds.new('Neutral');world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(.29,.293,.3,1)
world.node_tree.nodes['Background'].inputs[1].default_value=.34;sc.world=world
def light(n,pos,d,e):
 m=B.data.lights.new(n,'AREA');m.energy=e;m.shape='DISK';m.size=d
 ob=B.data.objects.new(n,m);link(ob);ob.location=pos;aim(ob,(0,-.05,1.58))
light('Key',(-1.1,-1.12,2.32),1.26,39)
light('Fill',(.98,-.75,1.88),1.32,10)
light('Separation',(-.54,.93,2.34),.87,26)
light('Top',(.56,.51,2.62),.91,16)
light('Eye reflection',(-.36,-1.17,1.895),.133,1.97)
light('Eye return',(.43,-1.17,1.735),.085,.24)
sc.render.engine='CYCLES';sc.cycles.max_bounces=3
sc.cycles.use_denoising=False;sc.cycles.use_adaptive_sampling=True
sc.cycles.samples=int(os.getenv('SAMPLES','12'));sc.cycles.adaptive_threshold=.034;sc.cycles.adaptive_min_samples=min(sc.cycles.samples,16)
sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGB'
sc.render.film_transparent=True;sc.use_nodes=True;nodes=sc.node_tree.nodes
ao=nodes.new('CompositorNodeAlphaOver');ao.inputs[1].default_value=(.204,.219,.236,1)
sc.node_tree.links.new(nodes['Render Layers'].outputs['Image'],ao.inputs[2]);sc.node_tree.links.new(ao.outputs[0],nodes['Composite'].inputs[0])
sc.render.resolution_percentage=100
cams={}
for name,a in [('Front',0),('Three-quarter',38),('Profile',90),('Reverse',-40),('Left',-90),('Check',0),('Angle',35),('Side',90),('Opposite',-34)]:
 cam=B.data.cameras.new(name);ob=B.data.objects.new(name,cam);link(ob);cam.lens=96
 target=Vector((0,-.048,1.597)) if name not in ('Check','Angle','Side','Opposite') else Vector((0,-.066,1.563))
 ob.location=target+Vector((sin(rad(a)),-cos(rad(a)),0))*(1.064 if name not in ('Check','Angle','Side','Opposite') else .742)
 aim(ob,target);cams[name]=ob
def activate(name):
 sc.camera=cams[name]
 sz=int(os.getenv('HEIGHT','680'))
 sc.render.resolution_x=int(sz*.875);sc.render.resolution_y=sz;sc.render.filepath=str(root/'renders'/(name+'.png'))
for name in cams:
 if name in args:
  activate(name);B.ops.render.render(write_still=True)
if 'save' in args:exec(open(root/'src/save.py').read())
