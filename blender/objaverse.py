# Modeles CC-BY / CC0 d'Objaverse (Sketchfab) : nettoyage, echelle, allegement -> game/assets/modeles/*.glb
import bpy,sys,os,re,math,glob
from mathutils import Matrix,Vector
G=os.path.expanduser('~/w/obja/glb/');OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../game/assets/modeles/');os.makedirs(OUT,exist_ok=True)
def boites():
  for o in bpy.data.objects:
    if o.type=='MESH':o.data.update();o.data.vertices[0].co=o.data.vertices[0].co
  bpy.context.view_layer.update();m=[o for o in bpy.data.objects if o.type=='MESH'];c=[o.matrix_world@v.co for o in m for v in o.data.vertices]
  return Vector([min(v[i] for v in c) for i in range(3)]),Vector([max(v[i] for v in c) for i in range(3)])
def ouvre(i):
  bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=glob.glob(G+i+'*.glb')[0])
  for o in list(bpy.data.objects):
    if o.type=='MESH':
      m=o.matrix_world.copy();o.parent=None;o.matrix_world=m
      if o.data.users>1:o.data=o.data.copy()
  for o in list(bpy.data.objects):
    if o.type!='MESH':bpy.data.objects.remove(o)
  bpy.ops.object.select_all(action='SELECT');bpy.context.view_layer.objects.active=bpy.data.objects[0];bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
def mats(o):return ' '.join(m.name for m in o.data.materials if m)
def jette(rx):
  for o in list(bpy.data.objects):
    if re.search(rx,o.name+' '+mats(o)):bpy.data.objects.remove(o)
def allege(rx,k):
  for o in bpy.data.objects:
    if re.search(rx,o.name+' '+mats(o)) and len(o.data.polygons)>400:
      bpy.context.view_layer.objects.active=o;d=o.modifiers.new('d','DECIMATE');d.ratio=k;bpy.ops.object.modifier_apply(modifier='d')
def transforme(M):
  for o in bpy.data.objects:o.data.transform(M);o.data.update()
def pose_sol(rot=0,long=None,axe=None,ech=None,haut=None):
  transforme(Matrix.Rotation(math.radians(rot),4,'Z'));a,b=boites();s=ech or (haut/(b.z-a.z) if haut else long/max((b-a).x,(b-a).y) if axe is None else long/(b-a)[axe])
  transforme(Matrix.Translation(-Vector(((a.x+b.x)/2,(a.y+b.y)/2,a.z))));transforme(Matrix.Scale(s,4))
def joint():
  # une maille par matiere : moins d'appels de dessin
  g={}
  for o in bpy.data.objects:g.setdefault(mats(o),[]).append(o)
  for k,l in g.items():
    if len(l)<2:continue
    bpy.ops.object.select_all(action='DESELECT')
    for o in l:o.select_set(True)
    bpy.context.view_layer.objects.active=l[0];bpy.ops.object.join()
def noms(p=''):
  for i,o in enumerate(bpy.data.objects):
    n=re.sub(r'[^A-Za-z0-9]+','_',mats(o))[:28];o.name=f'{p}{n}_{i}';o.data.name=o.name
def textures(t):
  for i in bpy.data.images:
    if i.size[0] and max(i.size)>t:
      k=t/max(i.size);i.scale(max(1,int(i.size[0]*k)),max(1,int(i.size[1]*k)))
def sort(n,tex=1024,unir=True):
  if unir:joint()
  noms();textures(tex);a,b=boites();t=sum(len(p.vertices)-2 for o in bpy.data.objects for p in o.data.polygons)
  bpy.ops.export_scene.gltf(filepath=OUT+n+'.glb',export_format='GLB',export_yup=True,export_tangents=True,export_image_format='AUTO',export_apply=True)
  print('##',n,'tri',t,'taille',[round(x,2) for x in(b-a)],'min',[round(x,2) for x in a],round(os.path.getsize(OUT+n+'.glb')/1e6,1),'Mo',[o.name for o in bpy.data.objects][:40])
Q=sys.argv[1:]
def fait(n):return not Q or n in Q
if fait('voiture'):ouvre('000b76');pose_sol(0,long=4.6);sort('voiture',2048)
if fait('taxi'):
  import cv2,numpy as np
  ouvre('2429a8')
  # le nom de la compagnie est efface de la carrosserie
  im=bpy.data.images['Image_0'];n,h=im.size;a=np.array(im.pixels[:],np.float32).reshape(h,n,4);b=(np.clip(a[::-1,:,:3],0,1)*255).astype(np.uint8).copy();m=np.zeros(b.shape[:2],np.uint8)
  for x0,y0,x1,y1 in((.53,.185,.61,.245),(.53,.30,.61,.36),(.6,.19,.69,.235),(.41,.295,.5,.355)):m[int(y0*h):int(y1*h),int(x0*n):int(x1*n)]=1
  k=max(1,n//1024);z=cv2.inpaint(cv2.resize(b,(n//k,h//k)),cv2.resize(m,(n//k,h//k),interpolation=0),5,cv2.INPAINT_TELEA);z=cv2.resize(z,(n,h));b[m>0]=z[m>0]
  a[::-1,:,:3]=b.astype(np.float32)/255;im.pixels=a.ravel();im.pack();pose_sol(0,long=5.3);sort('taxi',2048)
if fait('epave'):ouvre('6f77e5');pose_sol(0,long=4.55);sort('epave',2048)
if fait('catapulte'):
  ouvre('7e220a');pose_sol(0,haut=4.42)
  o=[x for x in bpy.data.objects if x.type=='MESH'][0];bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
  bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.remove_doubles(threshold=.0005);bpy.ops.mesh.separate(type='LOOSE');bpy.ops.object.mode_set(mode='OBJECT')
  # le bras (hampe, cuillere, ligatures) est detache : il pivote a sa base
  L=[x for x in bpy.data.objects if x.type=='MESH'];B=[x for x in L if max(v.co.z for v in x.data.vertices)>3.7]
  for nom,l in(('bras',B),('chassis',[x for x in L if x not in B])):
    bpy.ops.object.select_all(action='DESELECT')
    for x in l:x.select_set(True)
    bpy.context.view_layer.objects.active=l[0];bpy.ops.object.join();q=bpy.context.object;q.name=q.data.name=nom
    m=q.data.materials[0].copy();m.name=nom;q.data.materials.clear();q.data.materials.append(m)
    if nom=='bras':q.data.transform(Matrix.Rotation(math.radians(-59.7),4,'X')@Matrix.Translation((-.05,.78,-1.04)))
  sort('catapulte',2048,unir=False)
if fait('barque'):ouvre('3e9093');pose_sol(0,long=4.4);sort('barque',2048)
if fait('chalutier'):ouvre('385b03');pose_sol(0,long=8.6);sort('chalutier',2048)
if fait('chariot'):ouvre('060f3f');pose_sol(0,haut=2.25);sort('chariot',2048)
if fait('sac_frappe'):ouvre('487e01');pose_sol(0,haut=1.75);sort('sac_frappe',1024)
if fait('voile'):ouvre('af52e0');pose_sol(0,haut=9.0);sort('voile',2048)
if fait('escalier_secours'):ouvre('8b33ab');pose_sol(0,haut=13.6);sort('escalier_secours',1024)
if fait('enseigne'):ouvre('5849c1');pose_sol(0,haut=2.6);sort('enseigne',1024)
if fait('usine'):
  ouvre('1d5285');jette('pandagun|graffiti');allege('lampe',.05);allege('cable',.12);allege('Material$',.25);allege('gravas',.35)
  transforme(Matrix.Translation((-7,-6,2.93)));sort('usine',2048,unir=True)
if fait('piscine'):
  ouvre('0ff412');jette(r'^\S+ water$| water$|glass$')
  transforme(Matrix.Translation((0,12,0)));transforme(Matrix.Scale(.62,4));sort('piscine',1024)
if fait('antonov'):
  import bmesh,cv2,numpy as np,tempfile
  ouvre('707e22')
  # livree unie : le nom de la compagnie et l'immatriculation sont effaces
  im=bpy.data.images['Image_0'];n=im.size[0];a=np.array(im.pixels[:],np.float32).reshape(im.size[1],n,4);b=(np.clip(a[::-1,:,:3],0,1)*255).astype(np.uint8);m=np.zeros(b.shape[:2],np.uint8);h=b.shape[0]
  for x0,y0,x1,y1 in((.57,.655,.74,.70),(.27,.765,.45,.808),(.0,.8,.17,.93),(.83,.86,.985,.99),(.74,.835,.84,.87)):
    r=b[int(y0*h):int(y1*h),int(x0*n):int(x1*n)].astype(int);L=r.sum(2);sat=r.max(2)-r.min(2);med=np.median(L);q=((L<med-90)|(sat>70)).astype(np.uint8);m[int(y0*h):int(y1*h),int(x0*n):int(x1*n)]=q
  # la bande bleue du fuselage reste : on ne touche que ce qui est au-dessus ou sur la derive
  m=cv2.dilate(m,np.ones((3,3)));b=cv2.inpaint(b,m,4,cv2.INPAINT_TELEA);a[::-1,:,:3]=b.astype(np.float32)/255;im.pixels=a.ravel();im.pack()
  jette('aircraft_st|Object_27$')
  # ouverture de la soute : dessous du fuselage arriere
  for o in list(bpy.data.objects):
    lo,hi=[min(v.co[i] for v in o.data.vertices) for i in range(3)],[max(v.co[i] for v in o.data.vertices) for i in range(3)]
    if hi[0]<3 or 'Transparent' in mats(o):continue
    bm=bmesh.new();bm.from_mesh(o.data)
    for co,no in(((3.1,0,0),(1,0,0)),((11.6,0,0),(1,0,0)),((0,1.42,0),(0,1,0)),((0,-1.42,0),(0,1,0))):bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=co,plane_no=no)
    d=[f for f in bm.faces if 3.1<f.calc_center_median().x<11.6 and abs(f.calc_center_median().y)<1.42 and f.calc_center_median().z<-2.55+(f.calc_center_median().x-3.1)*.27]
    if d:print('coupe',o.name,len(d))
    bmesh.ops.delete(bm,geom=d,context='FACES');bm.to_mesh(o.data);bm.free()
    if not len(o.data.polygons):bpy.data.objects.remove(o)
  transforme(Matrix.Translation((-3.1,0,3.35)));transforme(Matrix.Rotation(math.radians(-90),4,'Z'));joint();noms()
  # cabine : les cadrans, invisibles du dehors et de la soute, sont retires ; helices a part pour tourner
  for o in list(bpy.data.objects):
    if min(v.co.y for v in o.data.vertices)>14 or len(o.data.vertices)<5 or(min(v.co.z for v in o.data.vertices)>.75 and max(v.co.y for v in o.data.vertices)<0 and 'Transparent' not in mats(o)):bpy.data.objects.remove(o)
  g=max(bpy.data.objects,key=lambda o:len(o.data.vertices))
  for i,(x,y,z)in enumerate(((-4.63,9.865,2.415),(4.63,9.865,2.415),(-9.565,9.0,2.395),(9.565,9.0,2.395))):
    f=lambda c:abs(c.y-y)<.11 and math.hypot(c.x-x,c.z-z)<2.3
    h=g.copy();h.data=g.data.copy();bpy.context.scene.collection.objects.link(h);h.name=h.data.name=f'helice_{i}'
    for o,garde in((h,True),(g,False)):
      bm=bmesh.new();bm.from_mesh(o.data);d=[q for q in bm.faces if all(f(v.co)for v in q.verts)!=garde];print('helice',i,len(bm.faces)-len(d));bmesh.ops.delete(bm,geom=d,context='FACES');bm.to_mesh(o.data);bm.free()
    h.data.transform(Matrix.Translation((-x,-y,-z)));h.location=(x,y,z)
  sort('antonov',1024)
