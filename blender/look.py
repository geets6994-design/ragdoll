import bpy,sys,math
from mathutils import Vector
n=sys.argv[1];bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=f'/root/w/ph/{n}/{n}.gltf')
for o in bpy.data.objects:
  if o.type=='MESH':
    c=[o.matrix_world@Vector(v) for v in o.bound_box];mi=[min(v[i] for v in c) for i in range(3)];ma=[max(v[i] for v in c) for i in range(3)]
    print('O',o.name,len(o.data.polygons),[round(x,2) for x in mi],[round(x,2) for x in ma],[m.name for m in o.data.materials])
if len(sys.argv)>2:
  S=bpy.context.scene;S.render.engine='CYCLES';S.cycles.samples=8;S.cycles.use_denoising=False;S.render.resolution_x=1600;S.render.resolution_y=600
  w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.8,.85,.9,1)
  l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN'));l.data.energy=3;l.rotation_euler=(.8,.2,.5);S.collection.objects.link(l)
  c=bpy.data.objects.new('c',bpy.data.cameras.new('c'));S.collection.objects.link(c);S.camera=c;c.location=(0,-45,10);c.rotation_euler=(1.5707,0,0);c.data.type='ORTHO';c.data.ortho_scale=54
  S.render.filepath='/tmp/look.png';bpy.ops.render.render(write_still=True)
