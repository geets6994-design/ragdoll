# Objets : modeles Poly Haven (CC0, faits sous Blender) -> allegement, coques de collision, morceaux casses
import bpy,bmesh,json,os,sys,random,numpy as np,coacd
from mathutils import Vector,Matrix
coacd.set_log_level('error')
OUT='../game/assets/objets/';PH=os.path.expanduser('~/w/ph/')
# nom: (source, filtre, echelle, masse kg, triangles max, matiere, morceaux)
P={
'canape':('sofa_02',None,1,45,3000,'tissu',0),'fauteuil':('modern_arm_chair_01',None,1,22,4000,'tissu',0),
'table_basse':('modern_coffee_table_01',None,1,14,3000,'bois',11),'table':('WoodenTable_01',None,1,24,2000,'bois',13),
'chaise':('painted_wooden_chair_01',None,1,5,1500,'bois',11),'carton':('cardboard_box_01',None,1,2.5,1500,'carton',0),
'etagere':('steel_frame_shelves_01',None,.1,30,4500,'metal',0),'caisse':('wooden_crate_01',None,1,9,2500,'bois',12),
'grande_caisse':('wooden_crate_02',None,1,18,2500,'bois',13),'baril':('Barrel_01',None,1,16,2700,'metal',0),
'echelle':('wooden_ladder',None,1,8,3000,'bois',0),'tele':('Television_01',None,1,16,1918,'verre',11),
'vase':('ceramic_vase_01',None,1.25,2,2500,'ceramique',14),'chaise_plastique':('plastic_monobloc_chair_01',None,1,2.6,2400,'plastique',0),
'pneu':('old_tyre',None,1,9,2000,'caoutchouc',0),'barriere_beton':('concrete_road_barrier',None,1,900,2500,'beton',0),
'clim':('exterior_aircon_unit','rusted',1,40,2500,'metal',0),'lampadaire':('street_lamp_01',None,1.25,200,5000,'metal',0),
'poubelle':('metal_trash_can','rust|lid',1,8,3000,'metal',0),'diable':('hand_truck',None,1,13,3500,'metal',0),
'sac_poubelle':('trashbag',None,1.15,6,2500,'carton',0),'caisse_outils':('metal_tool_chest',None,1,30,3000,'metal',0),
'lampe':('hanging_industrial_lamp',None,1,5,3000,'metal',0),'borne':('fire_hydrant',None,1,300,3500,'metal',0),
'voiture':('covered_car',None,1.12,1200,12600,'voiture',0),
'batte':('baseball_bat',None,1,1.0,1500,'bois',0),'bouteille':('wine_bottles_01','alsace|burgundy|champagne',1,.9,1500,'verre',12),'pistolet':('service_pistol','_b$|magazine|bullet$',1.05,.95,5000,'metal',0),
'extincteur':('korean_fire_extinguisher_01',None,1,7,2500,'metal',0),'masse':('sledgehammer_01',None,1,5,2000,'metal',0),'tonneau':('wooden_barrels_01','piece|barrel02',1,22,3000,'bois',13),
'table_pique_nique':('wooden_picnic_table',None,.8,38,3000,'bois',14),'tabouret':('metal_stool_01',None,1,4,2000,'metal',0),'horloge':('vintage_grandfather_clock_01','^(?!.*).*$',1,35,3500,'bois',14),
'caisse_plastique':('plastic_crate_01',None,1,1.8,2200,'plastique',0),'nain':('garden_gnome',None,1,5,2500,'ceramique',13),'ballon':('football','deflated',1,.45,1900,'caoutchouc',0),
'bibliotheque':('wooden_bookshelf_worn',None,1,40,3000,'bois',14),'buste':('marble_bust_01',None,1,16,3000,'ceramique',13),'fauteuil_roulant':('wheelchair_01',None,1,14,5000,'metal',0),
'bouee':('lifebuoy',None,1,2.5,3000,'plastique',0),'gilet':('life_jacket',None,1,.9,3000,'tissu',0),'sac_ciment':('cement_bag',None,1,25,840,'tissu',0),'jerrican':('metal_jerrycan',None,1,4,3000,'metal',0),
'panneau':('WetFloorSign_01',None,1,1.4,228,'plastique',0),'caisse_mil':('wooden_military_crate',None,1,14,4000,'bois',11),'bonbonne':('small_lpg_tank',None,1,9,3000,'metal',0),'fut':('Barrel_02',None,1,17,2600,'metal',0),'balise':('ocean_buoy',None,1,60,4000,'metal',0),
'chariot_atelier':('industrial_storage_cart',None,1,38,5000,'metal',0),'boite_outils':('metal_toolbox',None,1,6,3500,'metal',0),
'canon':('cannon_01','ball|pusher|Ico',2.1,900,6000,'metal',0),'canard':('rubber_duck_toy',None,1.6,.4,1500,'caoutchouc',0)}
only=sys.argv[1:]
J=json.load(open(OUT+'objets.json')) if only and os.path.exists(OUT+'objets.json') else {}
import re
def tri(o):
  o.data.calc_loop_triangles();return len(o.data.loop_triangles)
def sel(*os_):
  for x in bpy.context.selected_objects:x.select_set(False)
  for o in os_:o.select_set(True)
  bpy.context.view_layer.objects.active=os_[0]
def hulls(o,thr=.06,mx=14):
  o.data.calc_loop_triangles();V=np.array([v.co for v in o.data.vertices]);F=np.array([t.vertices for t in o.data.loop_triangles])
  parts=coacd.run_coacd(coacd.Mesh(V,F),threshold=thr,max_convex_hull=mx,preprocess_resolution=40,resolution=1500,mcts_iterations=80,max_ch_vertex=24)
  return [[[round(float(c[0]),4),round(float(c[2]),4),round(float(-c[1]),4)] for c in v] for v,f in parts]
def ch(o):
  bm=bmesh.new();bm.from_mesh(o.data);r=bmesh.ops.convex_hull(bm,input=bm.verts);vs={v for f in bm.faces for v in f.verts} if bm.faces else set(bm.verts)
  g=[x for x in r['geom'] if isinstance(x,bmesh.types.BMVert)];p=[v.co.copy() for v in g];bm.free()
  if len(p)>20:
    dirs=[Vector((random.gauss(0,1),random.gauss(0,1),random.gauss(0,1))) for _ in range(40)];s={}
    for d in dirs:
      q=max(p,key=lambda v:v.dot(d));s[tuple(q)]=q
    p=list(s.values())
  return [[round(v.x,4),round(v.z,4),round(-v.y,4)] for v in p]
def shatter(o,n,name,seed=3,pts=None):
  random.seed(seed);bb=[Vector(v) for v in o.bound_box];mi=Vector(map(min,zip(*bb)));ma=Vector(map(max,zip(*bb)))
  vs=[v.co for v in o.data.vertices]
  pts=pts or [random.choice(vs)*.75+Vector([random.uniform(mi[i],ma[i]) for i in range(3)])*.25 for _ in range(n)]
  R=[]
  for i,p in enumerate(pts):
    bm=bmesh.new();bm.from_mesh(o.data);uv=bm.loops.layers.uv.active
    for j,q in enumerate(pts):
      if i==j:continue
      d=q-p
      if d.length<1e-4 or not bm.verts:continue
      r=bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(p+q)/2,plane_no=d.normalized(),clear_outer=True)
      ed=[e for e in r['geom_cut'] if isinstance(e,bmesh.types.BMEdge)]
      if ed:
        try:
          f=bmesh.ops.triangle_fill(bm,edges=ed,use_beauty=True)
          nn=d.normalized();a=nn.orthogonal();b=nn.cross(a)
          for x in f['geom']:
            if isinstance(x,bmesh.types.BMFace):
              if x.normal.dot(nn)<0:x.normal_flip()
              x.smooth=False
              if uv:
                for l in x.loops:l[uv].uv=(l.vert.co.dot(a)*.4+.3,l.vert.co.dot(b)*.4+.3)
        except Exception as e:pass
    if len(bm.verts)<8:bm.free();continue
    m=bpy.data.meshes.new(f'{name}_m{i}');bm.to_mesh(m);bm.free()
    for mt in o.data.materials:m.materials.append(mt)
    k=bpy.data.objects.new(f'{name}_m{i}',m);bpy.context.scene.collection.objects.link(k)
    c=sum((v.co for v in m.vertices),Vector())/len(m.vertices)
    m.transform(Matrix.Translation(-c));k.location=c;d=k.dimensions
    if max(m.vertices,key=lambda v:v.co.length).co.length<.015:bpy.data.objects.remove(k);continue
    R.append(k)
  return R
def export(objs,f):
  sel(*objs);bpy.ops.export_scene.gltf(filepath=OUT+f,export_format='GLB',use_selection=True,export_image_format='JPEG',export_jpeg_quality=88,export_animations=False,export_yup=True)
def finish(o,n,mass,mt,sh,thr=.06,mx=14,pts=None):
  o.name=n;o.data.name=n;bb=[Vector(v) for v in o.bound_box];c=(Vector(map(min,zip(*bb)))+Vector(map(max,zip(*bb))))/2
  o.data.transform(Matrix.Translation(-c));o.location=(0,0,0);bpy.context.view_layer.update()
  d=o.dimensions;H=hulls(o,thr,mx);info=dict(masse=mass,matiere=mt,taille=[round(d.x,3),round(d.z,3),round(d.y,3)],coques=H,morceaux=[])
  export([o],n+'.glb')
  if sh:
    R=shatter(o,sh,n,pts=pts);vol=[max(1e-6,k.dimensions.x*k.dimensions.y*k.dimensions.z) for k in R]
    for k,v in zip(R,vol):info['morceaux'].append(dict(nom=k.name,masse=round(max(.05,mass*v/sum(vol)),3),pos=[round(k.location.x,4),round(k.location.z,4),round(-k.location.y,4)],coque=ch(k)))
    export(R,n+'_casse.glb')
  J[n]=info;print('PROP',n,'tris',tri(o),'dim',info['taille'],'coques',len(H),'morceaux',len(info['morceaux']),flush=True)
for n,(src,flt,sc,mass,mxt,mt,sh) in P.items():
  if only and n not in only:continue
  bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=f'{PH}{src}/{src}.gltf')
  ms=[o for o in bpy.data.objects if o.type=='MESH']
  if flt:
    for o in list(ms):
      if re.search(flt,o.name):ms.remove(o);bpy.data.objects.remove(o)
  sel(*ms);bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM');bpy.ops.object.make_single_user(object=True,obdata=True);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
  if len(ms)>1:bpy.ops.object.join()
  o=bpy.context.view_layer.objects.active;o.data.transform(Matrix.Scale(sc,4))
  # materiaux doublons .001
  t=tri(o)
  if t>mxt:
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.remove_doubles(threshold=.0004);bpy.ops.object.mode_set(mode='OBJECT')
    m=o.modifiers.new('d','DECIMATE');m.ratio=mxt/tri(o);bpy.ops.object.modifier_apply(modifier='d')
  finish(o,n,mass,mt,sh,.05 if n in('canape','fauteuil','chaise','table','table_basse','voiture','echelle') else .08)
if not only or 'vitre' in only:
  bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.mesh.primitive_cube_add(size=1);o=bpy.context.object;o.data.transform(Matrix.Diagonal((1.5,.012,2.2,1)))
  m=bpy.data.materials.new('verre');m.use_nodes=True;o.data.materials.append(m);random.seed(5);pts=[]
  import math
  for r,k in((.12,6),(.33,9),(.62,10),(.95,9)):
    for i in range(k):
      a=(i+random.random()*.7)/k*6.283;pts.append(Vector((max(-.74,min(.74,math.cos(a)*r)),0,max(-1.09,min(1.09,math.sin(a)*r*1.1)))))
  finish(o,'vitre',30,'verre',34,pts=pts)
json.dump(J,open(OUT+'objets.json','w'),separators=(',',':'))
