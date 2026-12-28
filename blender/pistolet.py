# Pistolet en pieces mobiles : corps, glissiere, chien, detente (Poly Haven, CC0)
import bpy,os
W=os.path.expanduser('~/w/ph/service_pistol/service_pistol.gltf');OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../game/assets/objets/pistolet_pieces.glb')
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=W)
N={'pistol_a':'corps','slide_a':'glissiere','hammer_a':'chien','trigger_a':'detente'}
for o in list(bpy.data.objects):
  k=next((v for q,v in N.items() if o.name.endswith(q)),None)
  if o.type!='MESH':continue
  if not k:bpy.data.objects.remove(o);continue
  m=o.matrix_world.copy();o.parent=None;o.matrix_world=m
  for x in bpy.context.selected_objects:x.select_set(False)
  o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
  if k=='chargeur':
    for v in o.data.vertices:v.co.x+=.066 ;v.co.z-=.005
  o.name=o.data.name=k
for o in list(bpy.data.objects):
  if o.type!='MESH':bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',export_yup=True,export_tangents=True,export_image_format='AUTO')
for o in bpy.data.objects:print(o.name,[round(x,3) for x in o.bound_box[0]],[round(x,3) for x in o.bound_box[6]])
