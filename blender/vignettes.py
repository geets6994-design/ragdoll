import bpy,glob,os,math,sys
from mathutils import Vector
N=[os.path.basename(f)[:-4] for f in sorted(glob.glob('../game/assets/objets/*.glb')) if not f.endswith('_casse.glb') and 'pieces' not in f]
os.makedirs('../game/assets/vignettes',exist_ok=True)
for n in N:
  if sys.argv[1:] and n not in sys.argv[1:]:continue
  if n in('vitre','lampe','lampadaire'):continue
  bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=f'../game/assets/objets/{n}.glb' if n!='voiture' else '../game/assets/modeles/voiture.glb');S=bpy.context.scene
  o=[x for x in bpy.data.objects if x.type=='MESH'][0];r=max(o.dimensions)*.5;R=o.dimensions.length*.5
  S.render.engine='CYCLES';S.cycles.samples=20;S.cycles.use_denoising=False;S.render.film_transparent=True;S.render.resolution_x=S.render.resolution_y=160;S.view_settings.view_transform='Standard'
  w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.9,.93,1,1);w.node_tree.nodes['Background'].inputs[1].default_value=.9
  l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN'));l.data.energy=3;l.rotation_euler=(.7,.3,.4);S.collection.objects.link(l)
  c=bpy.data.objects.new('c',bpy.data.cameras.new('c'));S.collection.objects.link(c);S.camera=c;c.data.lens=70
  d=Vector((.75,-1,.55)).normalized() if n!='pistolet' else Vector((0,-1,.1)).normalized();c.location=d*R*4.3;c.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler();c.data.clip_end=100;c.data.clip_start=.01
  S.render.filepath=f'../game/assets/vignettes/{n}.png';bpy.ops.render.render(write_still=True)
