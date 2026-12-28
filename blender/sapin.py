# Imposteurs d'arbres : vrai sapin de 2 millions de triangles rendu en image, puis plante par milliers
import bpy,os,math,sys
P=os.path.expanduser('~/w/ph/')
for i,(n,v) in enumerate((('fir_tree_01','_a_'),('fir_tree_01','_b_'),('tree_small_02','.'))):
  bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=P+f'{n}/{n}.gltf')
  import re
  for o in list(bpy.data.objects):
    if o.type=='MESH' and not re.search(v,o.name):bpy.data.objects.remove(o)
  o=[o for o in bpy.data.objects if o.type=='MESH'][0];o.location=(0,0,0);bpy.context.view_layer.update();d=o.dimensions
  S=bpy.context.scene;S.render.engine='CYCLES';S.cycles.samples=48;S.cycles.use_denoising=False;S.render.film_transparent=True;w=max(d.x,d.y);h=d.z;print('ARBRE',n,v,[round(x,2) for x in d])
  S.render.resolution_x=int(1024*w/h) if w<h else 1024;S.render.resolution_y=1024 if w<h else int(1024*h/w)
  W=bpy.data.worlds.new('w');S.world=W;W.use_nodes=True;W.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1);W.node_tree.nodes['Background'].inputs[1].default_value=.85
  L=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN'));L.data.energy=1.6;L.rotation_euler=(.7,.1,.4);S.collection.objects.link(L)
  c=bpy.data.objects.new('c',bpy.data.cameras.new('c'));S.collection.objects.link(c);S.camera=c;c.data.type='ORTHO';c.data.ortho_scale=max(w,h);c.location=(0,-60,h/2);c.rotation_euler=(math.pi/2,0,0);c.data.clip_end=200
  S.view_settings.view_transform='Standard';S.render.filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)),f'../game/assets/textures/arbre_{i}.png');bpy.ops.render.render(write_still=True)
