# Falaises, rochers, jetee, accessoires et arbres (Poly Haven, CC0) -> game/assets/modeles
import bpy,sys,os,math,re
sys.argv=[a for a in sys.argv]
from mathutils import Matrix,Vector
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'objaverse.py')).read().split("Q=sys.argv")[0])
P=os.path.expanduser('~/w/ph/')
def ph(n,garde=None):
  bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=P+f'{n}/{n}.gltf')
  for o in list(bpy.data.objects):
    if o.type!='MESH' or(garde and not re.search(garde,o.name)):
      if o.type=='MESH':bpy.data.objects.remove(o)
  for o in list(bpy.data.objects):
    m=o.matrix_world.copy();o.parent=None;o.matrix_world=m
    if o.type=='MESH' and o.data.users>1:o.data=o.data.copy()
  for o in list(bpy.data.objects):
    if o.type!='MESH':bpy.data.objects.remove(o)
  bpy.ops.object.select_all(action='SELECT');bpy.context.view_layer.objects.active=bpy.data.objects[0];bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
def cible(n):
  t=sum(len(o.data.polygons) for o in bpy.data.objects)
  if t>n:allege('.',n/t)
Q=sys.argv[1:]
F=lambda n:not Q or n in Q
for n,k in(('coastal_cliff_01',70000),('coastal_cliff_02',80000),('coastal_cliff_04',80000),('coast_rocks_01',40000),('coast_rocks_02',45000),('coast_rocks_03',40000),('coast_rocks_05',40000),('coast_land_rocks_02',45000)):
  if F(n):ph(n);cible(k);sort(n,1024)
for n,k in(('ocean_buoy',9000),('lateral_sea_marker',9000),('korean_public_payphone_01',20000),('street_lamp_02',9000),('power_box_01',8000),('utility_box_01',4000),('worn_metal_rack',5000),('security_light',3000),('portable_generator',14000),('planter_box_01',5000),('industrial_storage_cart',12000)):
  if F(n):ph(n);cible(k);a,b=boites();transforme(Matrix.Translation((-(a.x+b.x)/2,-(a.y+b.y)/2,-a.z)));sort(n,1024)
if F('rollershutter_door'):ph('rollershutter_door','graffiti');a,b=boites();transforme(Matrix.Translation((-(a.x+b.x)/2,-(a.y+b.y)/2,-a.z)));sort('rollershutter_door',1024)
if F('modular_wooden_pier'):
  for s in range(1,6):
    ph('modular_wooden_pier','section_0%d'%s);cible(9000);a,b=boites();transforme(Matrix.Translation((-(a.x+b.x)/2,-(a.y+b.y)/2,0)));sort('jetee_%d'%s,1024)
