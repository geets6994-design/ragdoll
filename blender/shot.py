import bpy,sys,math
bpy.ops.wm.open_mainfile(filepath='perso.blend')
r=bpy.data.objects['Squelette'];S=bpy.context.scene
S.render.engine='CYCLES';S.cycles.samples=24;S.cycles.use_denoising=False;S.render.resolution_x=400;S.render.resolution_y=560
w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.7,.75,.8,1);w.node_tree.nodes['Background'].inputs[1].default_value=.7
l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN'));l.data.energy=2.5;l.rotation_euler=(.8,.2,.5);S.collection.objects.link(l)
c=bpy.data.objects.new('c',bpy.data.cameras.new('c'));S.collection.objects.link(c);S.camera=c
bpy.ops.mesh.primitive_plane_add(size=20)
def cam(p,t,fl):
  from mathutils import Vector
  c.location=p;c.rotation_euler=(Vector(t)-Vector(p)).to_track_quat('-Z','Y').to_euler();c.data.lens=fl
def tr(n,f):
  for t in r.animation_data.nla_tracks:t.mute=t.name!=n
  S.frame_set(f)
V=[('repos',5,(1.2,-3.6,1.3),(0,0,.95),50,'a'),('repos',5,(.25,-1.1,1.75),(0,0,1.72),75,'b')]
for n,f,p,t,fl,o in V:
  tr(n,f);cam(p,t,fl);S.render.filepath='/tmp/s_'+o+'.png';bpy.ops.render.render(write_still=True)
