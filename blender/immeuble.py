# Immeuble : modules de facade Poly Haven (CC0) assembles etage par etage + balcons modelises ici
import bpy,bmesh,math,os
from mathutils import Matrix,Vector
OUT='../game/assets/lieux/';F='/root/w/ph/modular_urban_apartments_facade/modular_urban_apartments_facade.gltf'
W,D=24,15
def start():
  bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=F)
def sel(L):
  for x in bpy.context.selected_objects:x.select_set(False)
  for o in L:o.select_set(True)
  bpy.context.view_layer.objects.active=L[0]
def prep(o,ratio=None,planar=False):
  if o.get('ok'):return
  sel([o]);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);o['ok']=1
  if planar:
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.remove_doubles(threshold=.001);bpy.ops.mesh.dissolve_limited(angle_limit=.02,delimit={'UV','MATERIAL'});bpy.ops.object.mode_set(mode='OBJECT')
  if ratio:
    m=o.modifiers.new('d','DECIMATE');m.ratio=ratio;bpy.ops.object.modifier_apply(modifier='d')
def put(names,origin,mw,out):
  # origin = coin gauche du module dans la planche
  for n,kw in names:
    o=bpy.data.objects[n];prep(o,**kw);k=o.copy();k.data=o.data.copy();k.data.transform(mw@Matrix.Translation(-Vector(origin)));k.location=(0,0,0);bpy.context.scene.collection.objects.link(k);out.append(k)
def sides():
  # (matrice, nombre de modules) : avant, droite, arriere, gauche ; facade vers -Y
  for i in range(W//3):yield Matrix.Translation((-W/2+3*i,-D/2,0)),0,i
  for i in range(D//3):yield Matrix.Translation((W/2,-D/2+3*i,0))@Matrix.Rotation(math.pi/2,4,'Z'),1,i
  for i in range(W//3):yield Matrix.Translation((W/2-3*i,D/2,0))@Matrix.Rotation(math.pi,4,'Z'),2,i
  for i in range(D//3):yield Matrix.Translation((-W/2,D/2-3*i,0))@Matrix.Rotation(-math.pi/2,4,'Z'),3,i
PL=dict(planar=True);WI=dict(ratio=.45)
def finish(L,name):
  keep=set(L)
  for o in list(bpy.data.objects):
    if o not in keep:bpy.data.objects.remove(o)
  sel(L);bpy.ops.object.join();o=bpy.context.object;o.name=o.data.name=name
  o.data.calc_loop_triangles();print('LIEU',name,len(o.data.loop_triangles),[m.name for m in o.data.materials],flush=True)
  bpy.ops.export_scene.gltf(filepath=OUT+name+'.glb',export_format='GLB',use_selection=True,export_image_format='JPEG',export_jpeg_quality=88)
DADO='dado_standard_standard_01';COR='cornice_standard_standard_01'
# etage courant : 3.2 m
start();L=[]
for M,s,i in sides():
  up=M@Matrix.Translation((0,0,0))
  k=(i+s)%4
  if s==0 and i in(1,4,6): # porte-fenetre de balcon
    put([('wall_door_window_small_05',PL),('door_window_small_05',WI)],(24,0,8),up,L)
  elif k in(0,3):put([('wall_window_centered_large_02',PL),('window_centered_large_02',WI)],(8,0,8),up,L)
  elif k==1:put([('wall_window_centered_double_02',PL),('window_centered_double_02',WI)],(16,0,8),up,L)
  else:put([('wall_window_centered_small_02',PL),('window_centered_small_02',WI)],(12,0,8),up,L)
  put([(COR,{})],(-3,0,3.4),M@Matrix.Translation((0,0,3)),L)
finish(L,'etage')
start();L=[]
for M,s,i in sides():
  up=M@Matrix.Translation((0,0,.5));put([(DADO,{})],(-3,0,-1),M,L)
  if s==0 and i in(2,):put([('wall_door_centered_large_01',PL),('door_centered_large_01',dict(ratio=.7))],(8,0,0),up,L)
  elif s in(0,2) and i==6:put([('wall_door_centered_small_01',PL),('door_centered_small_01',dict(ratio=.7))],(12,0,0),up,L)
  else:put([('wall_window_centered_large_01',PL),('window_centered_large_01',WI)],(8,0,4),up,L)
  put([(COR,{})],(-3,0,3.4),M@Matrix.Translation((0,0,3.5)),L)
finish(L,'rdc')
start();L=[]
for M,s,i in sides():put([('crown_standard_standard_01',{})],(-3,0,4),M,L)
for sx,sy,a in((-1,-1,0),(1,-1,math.pi/2),(1,1,math.pi),(-1,1,-math.pi/2)):
  put([('crown_pier_corner_01',{})],(-20,0,4),Matrix.Translation((sx*W/2,sy*D/2,0))@Matrix.Rotation(a,4,'Z'),L)
finish(L,'corniche')
# balcon
bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(n,t=None,c=(.05,.05,.055,1),r=.45,me=1):
  m=bpy.data.materials.new(n);m.use_nodes=True;p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=c;p.inputs['Roughness'].default_value=r;p.inputs['Metallic'].default_value=me;return m
be=mat('beton_balcon',c=(.5,.49,.46,1),r=.9,me=0);fe=mat('fer');L=[]
def box(c,s,m,bev=.008):
  bpy.ops.mesh.primitive_cube_add(size=1,location=c);o=bpy.context.object;o.scale=s;bpy.ops.object.transform_apply(location=True,rotation=False,scale=True)
  if bev:
    q=o.modifiers.new('b','BEVEL');q.width=bev;q.segments=1;bpy.ops.object.modifier_apply(modifier='b')
  o.data.materials.append(m);L.append(o)
box((0,-.6,-.09),(2.8,1.2,.18),be,.02);box((0,-.6,-.2),(2.6,1.05,.06),be,.02)
for x in(-1,1):
  for i in range(3):box((x*1.05,-.12-.16*i,-.3-.0*i),(.07,.18,.16-.045*i),be,.01)
for x in(-1.36,1.36):
  box((x,-.6,1.0),(.05,1.18,.045),fe);box((x,-.6,.1),(.03,1.18,.03),fe,.004)
  for i in range(10):box((x,-.08-.115*i,.55),(.016,.016,.9),fe,0)
box((0,-1.17,1.0),(2.77,.05,.045),fe);box((0,-1.17,.1),(2.77,.03,.03),fe,.004)
for i in range(24):box((-1.3+2.6*i/23,-1.17,.55),(.016,.016,.9),fe,0)
for x in(-1.36,1.36):box((x,-1.17,.52),(.05,.05,1.04),fe)
finish(L,'balcon')
