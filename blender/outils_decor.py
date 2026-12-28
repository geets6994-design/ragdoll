# Entrepot, rue et toit modelises ici ; textures photo appliquees dans le jeu selon le nom de matiere
import bpy,bmesh,math,json,random,os
from mathutils import Matrix,Vector
OUT='../game/assets/lieux/'
def reset():
  global L,COL,MATS;bpy.ops.wm.read_factory_settings(use_empty=True);L=[];COL=[];MATS={}
def mat(n):
  if n not in MATS:m=bpy.data.materials.new(n);m.use_nodes=True;MATS[n]=m
  return MATS[n]
def box(c,s,m,bev=0,col=True,rot=0,ry=0,rx=0,vis=True,k='sol'):
  if col:COL.append(dict(c=[c[0],c[2],-c[1]],s=[s[0],s[2],s[1]],ry=rot,rz=-0 if not ry else 0,k=k))
  if not vis:return
  bpy.ops.mesh.primitive_cube_add(size=1);o=bpy.context.object;o.scale=s;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
  if bev:q=o.modifiers.new('b','BEVEL');q.width=bev;q.segments=2;bpy.ops.object.modifier_apply(modifier='b')
  o.rotation_euler=(rx,ry,rot);o.location=c;o.data.materials.append(mat(m));L.append(o);return o
def cyl(a,b,r,m,n=10):
  a,b=Vector(a),Vector(b);d=b-a;bpy.ops.mesh.primitive_cylinder_add(radius=r,depth=d.length,vertices=n);o=bpy.context.object;o.rotation_mode='QUATERNION';o.rotation_quaternion=d.to_track_quat('Z','Y');o.location=(a+b)/2;o.data.materials.append(mat(m));L.append(o)
  for p in o.data.polygons:p.use_smooth=len(p.vertices)==4
def uvs(o):
  # projection monde 1 unite = 1 m
  me=o.data
  if not me.uv_layers:me.uv_layers.new()
  if me.uv_layers.active is None:me.uv_layers.active=me.uv_layers[0]
  uv=me.uv_layers.active.data
  for p in me.polygons:
    n=p.normal;ax=max(range(3),key=lambda i:abs(n[i]))
    for li in p.loop_indices:
      v=me.vertices[me.loops[li].vertex_index].co;uv[li].uv=((v.y,v.z) if ax==0 else (v.x,v.z) if ax==1 else (v.x,v.y))
def finish(name):
  for x in bpy.context.selected_objects:x.select_set(False)
  for o in L:o.select_set(True)
  bpy.context.view_layer.objects.active=L[0];bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
  # un objet par matiere
  g={}
  for o in L:g.setdefault(o.data.materials[0].name,[]).append(o)
  R=[]
  for m,os_ in g.items():
    for x in bpy.context.selected_objects:x.select_set(False)
    for o in os_:o.select_set(True)
    bpy.context.view_layer.objects.active=os_[0]
    if len(os_)>1:bpy.ops.object.join()
    o=os_[0];o.data.materials.clear();o.data.materials.append(mat(m));o.name=o.data.name=m;uvs(o);R.append(o)
  for o in R:o.select_set(True)
  bpy.ops.export_scene.gltf(filepath=OUT+name+'.glb',export_format='GLB',use_selection=True,export_animations=False)
  json.dump(COL,open(OUT+name+'.json','w'),separators=(',',':'));print('LIEU',name,len(COL),sum(len(o.data.polygons) for o in R),[o.name for o in R],flush=True)
def rail(a,b,h=1.05,m='acier_jaune'):
  a,b=Vector(a),Vector(b);n=max(1,round((b-a).length/1.3))
  for i in range(n+1):p=a.lerp(b,i/n);cyl(p,p+Vector((0,0,h)),.024,m)
  for z in(h,h*.52):cyl(a+Vector((0,0,z)),b+Vector((0,0,z)),.024,m)
  c=(a+b)/2;d=b-a
  if abs(d.z)<.01:box((c.x,c.y,c.z+h/2),(abs(d.x)+.05,abs(d.y)+.05,h),'',vis=False,k='metal')
