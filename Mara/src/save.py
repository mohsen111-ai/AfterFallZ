"""Pack a self-contained, editable review scene. Export its evaluated portrait as glTF."""
activate('Three-quarter')
sc.render.filepath='//../renders/Mara-review.png'
B.context.preferences.filepaths.save_version=0
sc.unit_settings.system='METRIC'
sc.unit_settings.length_unit='CENTIMETERS'
subject=next(o for o in bust.children if o.name.startswith('Mara |'))
B.context.view_layer.objects.active=subject
bust['stage']='AfterFallZ / Mara. Portrait study, approval pending. Static expression.'
subject['details']='Base cage and a non-destructive smooth preview. UV maps travel with the head.'
# Frame the head when opening the file. No external lighting or add-on dependencies.
for screen in B.data.screens:
 for area in screen.areas:
  if area.type!='VIEW_3D':continue
  sp=area.spaces.active
  sp.clip_start=.001;sp.clip_end=200;sp.overlay.show_overlays=False
  sp.shading.type='MATERIAL'
  sp.region_3d.view_location=(0,-.048,1.587);sp.region_3d.view_distance=.61
  sp.region_3d.view_rotation=sc.camera.rotation_euler.to_quaternion()
  sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=7
B.ops.file.pack_all()
images=[t for t in B.data.images if t.source=='FILE' and t.type=='IMAGE']
assert len(images)==10 and all(t.packed_file for t in images)
for image in images:image.filepath='//../textures/'+Path(image.filepath).name
B.ops.wm.save_as_mainfile(filepath=str(root/'sources/Mara-Face.blend'),compress=True,relative_remap=False)
for obj in sc.objects:obj.select_set(obj==bust or obj.parent==bust)
# Move the origin to the shoulder crop in the standalone viewer file only.
bust.location.z=-1.30
# Tangent generation requires triangles or quads. Preserve the editable originals in the scene.
for obj in bust.children:
 if any(len(poly.vertices)>4 for poly in obj.data.polygons):
  mod=obj.modifiers.new('Cap tessellation','TRIANGULATE')
  mod.min_vertices=5
B.context.view_layer.update()
B.ops.export_scene.gltf(filepath=str(root/'sources/Mara-Face.glb'),export_format='GLB',
 use_selection=True,export_apply=True,export_animations=False,export_texcoords=True,
 export_normals=True,export_tangents=True,export_materials='EXPORT',export_yup=True,
 export_vertex_color='ACTIVE',export_cameras=False,export_lights=False,export_extras=True)
