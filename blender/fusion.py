import bpy,math
OUT='../game/assets/lieux/'
bpy.ops.wm.read_factory_settings(use_empty=True);M={}
for n in('etage','rdc','corniche'):bpy.ops.import_scene.gltf(filepath=OUT+n+'.glb')
import re
for o in bpy.data.objects:
  for s in o.material_slots:
    b=re.sub(r'\.\d+$','',s.material.name);M.setdefault(b,s.material);s.material=M[b]
for o in bpy.data.objects:o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT+'immeuble.glb',export_format='GLB',use_selection=True,export_image_format='AUTO')
# facade photographiee pour les immeubles lointains
for o in bpy.data.objects:o.hide_render=o.name.split('.')[0]!='etage'
S=bpy.context.scene;S.render.engine='CYCLES';S.cycles.samples=48;S.cycles.use_denoising=False;S.render.resolution_x=2048;S.render.resolution_y=273;S.view_settings.view_transform='Standard'
w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1)
c=bpy.data.objects.new('c',bpy.data.cameras.new('c'));S.collection.objects.link(c);S.camera=c;c.data.type='ORTHO';c.data.ortho_scale=24;c.location=(0,-30,1.6);c.rotation_euler=(math.pi/2,0,0)
S.render.image_settings.file_format='JPEG';S.render.filepath='../game/assets/textures/facade.jpg';bpy.ops.render.render(write_still=True)
