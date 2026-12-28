# Fabrique le personnage : base MakeHuman (CC0) + habits + captures de mouvement CMU -> perso.glb
import bpy,addon_utils,sys,os,math,numpy as np
from mathutils import Matrix,Vector,Quaternion
W=os.path.expanduser('~/w/');OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../game/assets/')
A=W+'mhassets/'
QUI=next((a[2:] for a in sys.argv if a.startswith('--') and a[2:] in('perso','ouvrier','sportive')),'perso')
V={'perso':dict(macro=dict(gender=1.0,age=.5,muscle=.62,weight=.5,height=.68,proportions=.7,caucasian=1.0,african=0.0,asian=0.0),cheveux='short02',habit='male_casualsuit06',chaussure='shoes02',peau='young_caucasian_male/young_lightskinned_male_diffuse.png',yeux='brown'),
'ouvrier':dict(macro=dict(gender=1.0,age=.55,muscle=.78,weight=.6,height=.74,proportions=.6,caucasian=0.0,african=1.0,asian=0.0),cheveux='short04',habit='male_worksuit01',chaussure='shoes04',peau='young_african_male/*diffuse*.png',yeux='brown'),
'sportive':dict(macro=dict(gender=0.0,age=.5,muscle=.66,weight=.47,height=.6,proportions=.7,caucasian=0.0,african=0.0,asian=1.0),cheveux='ponytail01',habit='female_sportsuit01',chaussure='shoes06',peau='young_asian_female/*diffuse*.png',yeux='brown')}[QUI]
bpy.ops.wm.read_factory_settings(use_empty=True)
addon_utils.enable('bl_ext.user_default.mpfb',default_set=True)
from bl_ext.user_default.mpfb.services.humanservice import HumanService as HS
from bl_ext.user_default.mpfb.services.targetservice import TargetService as TS
from bl_ext.user_default.mpfb.entities.objectproperties import HumanObjectProperties as HP
b=HS.create_human()
for k,v in V['macro'].items(): HP.set_value(k,v,entity_reference=b)
TS.reapply_macro_details(b)
rig=HS.add_builtin_rig(b,'game_engine')
def add(p,t): return HS.add_mhclo_asset(A+p,b,asset_type=t,subdiv_levels=0)
parts={'yeux':add('eyes/high-poly/high-poly.mhclo','Eyes'),'sourcils':add('eyebrows/eyebrow001/eyebrow001.mhclo','Eyebrows'),
 'cils':add('eyelashes/eyelashes02/eyelashes02.mhclo','Eyelashes'),'langue':add('tongue/tongue01/tongue01.mhclo','Tongue'),'dents':add('teeth/teeth_base/teeth_base.mhclo','Teeth'),
 'cheveux':add(f"hair/{V['cheveux']}/{V['cheveux']}.mhclo",'Hair'),'habits':add(f"clothes/{V['habit']}/{V['habit']}.mhclo",'Clothes'),
 'chaussures':add(f"clothes/{V['chaussure']}/{V['chaussure']}.mhclo",'Clothes')}
import glob
def mat(name,d,n=None,alpha=False,rough=.8,size=2048,ao=None):
  m=bpy.data.materials.new(name);m.use_nodes=True;nt=m.node_tree;p=nt.nodes['Principled BSDF'];p.inputs['Roughness'].default_value=rough
  im=bpy.data.images.load(d)
  if max(im.size)>size: im.scale(size,size)
  t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs[0],p.inputs['Base Color'])
  if alpha: nt.links.new(t.outputs[1],p.inputs['Alpha'])
  if n:
    im=bpy.data.images.load(n);im.colorspace_settings.name='Non-Color'
    if max(im.size)>size: im.scale(size,size)
    t=nt.nodes.new('ShaderNodeTexImage');t.image=im;q=nt.nodes.new('ShaderNodeNormalMap');nt.links.new(t.outputs[0],q.inputs['Color']);nt.links.new(q.outputs[0],p.inputs['Normal'])
  return m
g=lambda p:(sorted(glob.glob(A+p)) or [None])[0]
import cv2
_t=cv2.imread(g(f"clothes/{V['habit']}/*diffuse.png"));_k=_t.shape[0]/900
for x0,y0,x1,y1 in() if QUI!='perso' else ((180,104,264,150),(400,106,562,186),(658,138,684,160)):
  x0,y0,x1,y1=[int(v*_k) for v in(x0,y0,x1,y1)];_t[y0:y1,x0:x1]=(206,206,206)
cv2.imwrite(W+QUI+'_habits_diffuse.jpg',_t,[1,94])
_o=cv2.imread(g('eyes/materials/brown_eye.png'),cv2.IMREAD_UNCHANGED);_h=cv2.cvtColor(_o[...,:3],cv2.COLOR_BGR2HSV).astype(np.float32);_w=np.clip((_h[...,1]-90)/60,0,1)
_h[...,0]=_h[...,0]*(1-_w)+{'perso':14,'ouvrier':11,'sportive':12}[QUI]*_w;_h[...,1]*=1-.42*_w;_h[...,2]*=1+(.75 if QUI=='perso' else .1)*_w;_o[...,:3]=cv2.cvtColor(np.clip(_h,0,255).astype(np.uint8),cv2.COLOR_HSV2BGR);cv2.imwrite(W+QUI+'_oeil.png',_o)
M={'yeux':mat('yeux',W+QUI+'_oeil.png',rough=.08,alpha=True,size=512),
'sourcils':mat('sourcils',g('eyebrows/eyebrow001/*.png'),alpha=True,size=512),
'cils':mat('cils',g('eyelashes/eyelashes02/*.png'),alpha=True,size=512),
'dents':mat('dents',g('teeth/teeth_base/*.png'),rough=.3,size=512),
'cheveux':mat('cheveux',g(f"hair/{V['cheveux']}/*diffuse.png"),g(f"hair/{V['cheveux']}/*normal.png"),alpha=True,rough=.55,size=1024),
'habits':mat('habits',W+QUI+'_habits_diffuse.jpg',g(f"clothes/{V['habit']}/*normal.png"),rough=.9),
'chaussures':mat('chaussures',g(f"clothes/{V['chaussure']}/*diffuse.png"),rough=.7,size=1024)}
M['langue']=mat('langue',g('tongue/tongue01/*.png'),rough=.35,size=512)
def peint_peau():
  # rougeurs, barbe naissante et grain, places d'apres la vraie forme du visage
  from scipy.interpolate import LinearNDInterpolator as LI
  im=cv2.imread(g('skins/'+V['peau']))[...,:3].astype(np.float32)/255;n=im.shape[0];me=b.data;uv=me.uv_layers.active.data
  co=coords(b) if 0 else np.array([v.co for v in me.shape_keys.key_blocks[0].data]) if 0 else None
  k=b.shape_key_add(name='mix',from_mix=True);co=np.array([v.co[:] for v in k.data]);b.shape_key_remove(k)
  top=co[:,2][:13380].max();U=[];P=[]
  for poly in me.polygons:
    if poly.vertices[0]>=13380:continue
    for l,v in zip(poly.loop_indices,poly.vertices):
      if co[v,2]>top-.34 and abs(co[v,0])<.14:U.append(uv[l].uv[:]);P.append(co[v])
  U=np.array(U);P=np.array(P);U,i=np.unique(np.round(U,5),axis=0,return_index=True);P=P[i];q=U[:,0]>.62;U=U[q];P=P[q]
  x0,y0=np.maximum(np.floor(U.min(0)*n).astype(int),0);x1,y1=np.minimum(np.ceil(U.max(0)*n).astype(int),n-1)
  gx,gy=np.meshgrid(np.arange(x0,x1),np.arange(y0,y1));X=LI(U*n,P)(np.stack([gx.ravel(),gy.ravel()],1)).reshape(gx.shape+(3,));X=np.nan_to_num(X,nan=9.)
  nez=P[np.argmin(P[:,1]+abs(P[:,0])*2)];rng=np.random.default_rng(5);G=lambda c,r:np.exp(-(((X-np.array(c))/np.array(r))**2).sum(-1))
  z=X[...,2]-nez[2];y=X[...,1]-nez[1];ax=abs(X[...,0]);f=np.zeros((n,n,3),np.float32);S=lambda a,u,v:np.clip((a-u)/(v-u),0,1)
  rouge=.55*(G(nez+[.048,.045,-.005],[.03,.05,.025])+G(nez+[-.048,.045,-.005],[.03,.05,.025]))+.6*G(nez,[.018,.02,.016])+.35*S(ax,.062,.078)*S(z,-.05,-.02)*S(-z,-.07,-.05)
  barbe=S(-z,.004,.022)*S(-(-z),-.105,-.075)*S(-y,-.125,-.095)*(1-.92*G(nez+[0,.012,-.047],[.026,.03,.0085]))*(1-.55*G(nez+[.06,.05,-.02],[.022,.04,.02])-.55*G(nez+[-.06,.05,-.02],[.022,.04,.02]))
  poils=cv2.GaussianBlur((rng.random(gx.shape)<.11).astype(np.float32),(0,0),.65)*2.2
  A=im[::-1][y0:y1,x0:x1];A=A*(1-rouge[...,None]*np.array([.22,.20,.02]))
  A=A*(1-G(nez+[0,.014,-.0475],[.024,.03,.0085])[...,None]*np.array([.34,.36,.08]))
  if QUI!='sportive':A=A*(1-np.clip(barbe*(.13+.5*poils),0,.7)[...,None]*np.array([.75,.9,1.]))
  im[::-1][y0:y1,x0:x1]=A
  gr=cv2.GaussianBlur(rng.normal(0,1,(n,n)).astype(np.float32),(0,0),1.6);gr2=cv2.GaussianBlur(rng.normal(0,1,(n,n)).astype(np.float32),(0,0),14);im*=(1+.05*gr/gr.std()*.5+.03*gr2/gr2.std())[...,None]
  im=np.clip(im,0,1)**(1.62 if QUI=='perso' else 1.5 if QUI=='sportive' else 1.1);cv2.imwrite(W+QUI+'_peau.png',(im*255).astype(np.uint8));return W+QUI+'_peau.png'
peau=mat('peau',peint_peau(),rough=.55)
def clean(o,m,name):
  bpy.context.view_layer.objects.active=o
  for x in bpy.context.selected_objects:x.select_set(False)
  o.select_set(True)
  if o.data.shape_keys: bpy.ops.object.shape_key_remove(all=True,apply_mix=True)
  for md in list(o.modifiers):
    if md.type=='ARMATURE': continue
    if md.type=='SUBSURF': o.modifiers.remove(md);continue
    md.show_viewport=True
    bpy.ops.object.modifier_move_to_index(modifier=md.name,index=0)
    bpy.ops.object.modifier_apply(modifier=md.name)
  o.data.materials.clear();o.data.materials.append(m);o.name=name;o.data.name=name
  bones={x.name for x in rig.data.bones}
  for vg in list(o.vertex_groups):
    if vg.name not in bones:o.vertex_groups.remove(vg)
  bpy.ops.object.vertex_group_limit_total(limit=4);bpy.ops.object.vertex_group_normalize_all(lock_active=False)
  for p in o.data.polygons:p.use_smooth=True
# --- visage : chaque expression est recalculee sur la peau, les dents, la langue, les cils et les sourcils
from bl_ext.user_default.mpfb.services.clothesservice import ClothesService as CS
import bl_ext.user_default.mpfb as _mp
from bl_ext.user_default.mpfb.entities.clothes.mhclo import Mhclo
CHEM={'dents':'teeth/teeth_base/teeth_base','langue':'tongue/tongue01/tongue01','cils':'eyelashes/eyelashes02/eyelashes02','sourcils':'eyebrows/eyebrow001/eyebrow001','yeux':'eyes/high-poly/high-poly'}
def ajuste(k):
  m=Mhclo();m.load(A+CHEM[k]+'.mhclo');m.clothes=parts[k];CS.fit_clothes_to_human(parts[k],b,mhclo=m,set_parent=False)
EXP=os.path.join(os.path.dirname(_mp.__file__),'data/targets/expression/units',{'perso':'caucasian','ouvrier':'african','sportive':'asian'}[QUI])+'/'
VISAGE={'machoire':[('mouth-open',1.0)],'ferme':[('eye-left-closure',1.),('eye-right-closure',1.)],'ecarquille':[('eye-left-opened-up',1.),('eye-right-opened-up',1.),('eyebrows-left-up',.7),('eyebrows-right-up',.7)],
'grimace':[('mouth-retraction',.8),('mouth-parling',.6),('nose-compression',.7),('eyebrows-left-down',.8),('eyebrows-right-down',.8),('eye-left-slit',.6),('eye-right-slit',.6)],
'souffle':[('mouth-protusion',.7),('mouth-eversion',.5)],'fronce':[('eyebrows-left-down',1.),('eyebrows-right-down',1.),('mouth-compression',.6)]}
FACE=['corps','dents','langue','cils','sourcils','yeux']
def sub(o,n=1):
  m=o.modifiers.new('fin','SUBSURF');m.levels=n;m.render_levels=n;m.show_viewport=True;return m
def coords(o):
  dg=bpy.context.evaluated_depsgraph_get();dg.update();e=o.evaluated_get(dg);me=e.to_mesh();a=np.empty(len(me.vertices)*3);me.vertices.foreach_get('co',a);e.to_mesh_clear();return a.reshape(-1,3)
def prepare(o,fin):
  for md in list(o.modifiers):
    if md.type=='SUBSURF':o.modifiers.remove(md)
    elif md.type=='ARMATURE':md.show_viewport=False
    else:md.show_viewport=True
  if fin:sub(o)
for k in CHEM:ajuste(k)
OBJ={'corps':b,**{k:parts[k] for k in FACE[1:]}}
for k,o in OBJ.items():prepare(o,k in('corps','langue'))
def etat():return {k:coords(o) for k,o in OBJ.items()}
BASE=etat();FORME={}
for nom,L in VISAGE.items():
  noms=[]
  for f,w in L:
    TS.load_target(b,EXP+f+'.target.gz',weight=w,name='tmp_'+f);noms.append('tmp_'+f)
  bpy.context.view_layer.update()
  for k in FACE[1:]:ajuste(k)
  e=etat();FORME[nom]={k:e[k]-BASE[k] for k in FACE}
  for q in noms:b.shape_key_remove(b.data.shape_keys.key_blocks[q])
for k in FACE[1:]:ajuste(k)
bpy.context.view_layer.update()
print('VISAGE',{n:round(float(max(np.abs(v).max() for v in d.values())),4) for n,d in FORME.items()},'retour',round(float(max(np.abs(etat()[k]-BASE[k]).max() for k in FACE)),6))
# machoire deboitee sur le cote : la meme zone que l'ouverture, poussee lateralement
mx=max(np.linalg.norm(FORME['machoire'][k],axis=1).max() for k in('corps','dents'))
for nom,sg in(('machoire_g',1),('machoire_d',-1)):
  FORME[nom]={}
  for k in FACE:
    w=np.clip(np.linalg.norm(FORME['machoire'][k],axis=1)/mx,0,1);w=w*w*(3-2*w);d=np.zeros_like(BASE[k]);d[:,0]=sg*.016*w;d[:,1]=.004*w;FORME[nom][k]=d
# regard : chaque oeil tourne autour de son centre
Y=BASE['yeux']
for nom,ax,an in(('regard_g',2,22),('regard_d',2,-22),('regard_h',0,-26),('regard_b',0,20)):
  d=np.zeros_like(Y)
  for sg in(1,-1):
    i=np.where(Y[:,0]*sg>0)[0];c=(Y[i].max(0)+Y[i].min(0))/2;R=np.array(Matrix.Rotation(math.radians(an),3,'XYZ'[ax]));d[i]=(Y[i]-c)@R.T+c-Y[i]
  FORME[nom]={k:(d if k=='yeux' else np.zeros_like(BASE[k])) for k in FACE}
clean(b,peau,'corps')
for k,o in parts.items(): clean(o,M[k],k)
for k in('corps','langue','habits'):
  o=bpy.data.objects[k];bpy.context.view_layer.objects.active=o
  for x in bpy.context.selected_objects:x.select_set(False)
  o.select_set(True);sub(o);bpy.ops.object.modifier_move_to_index(modifier='fin',index=0);bpy.ops.object.modifier_apply(modifier='fin')
def meches():
  # des milliers de petites meches posees sur la calotte : fini l'effet casque
  o=bpy.data.objects['cheveux'];me=o.data;uv=me.uv_layers.active.data;im=cv2.imread(g(f"hair/{V['cheveux']}/*diffuse.png"),cv2.IMREAD_UNCHANGED);H_=im.shape[0]
  rng=np.random.default_rng(1);me.calc_loop_triangles();T=[];ar=[]
  for t in me.loop_triangles:
    p=np.array([me.vertices[i].co[:] for i in t.vertices]);u=np.array([uv[i].uv[:] for i in t.loops]);n=np.cross(p[1]-p[0],p[2]-p[0]);a=np.linalg.norm(n)/2
    if a<1e-9:continue
    m=np.stack([u[1]-u[0],u[2]-u[0]]);det=np.linalg.det(m)
    if abs(det)<1e-12:continue
    d=-(np.linalg.inv(m)@np.stack([p[1]-p[0],p[2]-p[0]]))[1];d/=np.linalg.norm(d)+1e-9;nn=np.mean([me.vertices[i].normal[:] for i in t.vertices],0);nn/=np.linalg.norm(nn);T.append((p,u,nn,d));ar.append(a)
  ar=np.array(ar);N=15000 if QUI!='sportive' else 11000;pick=rng.choice(len(T),N,p=ar/ar.sum());VV=[];FF=[];UU=[];NN=[];CC=[]
  c0=np.array([v.co[:] for v in me.vertices]).mean(0)
  for j in pick:
    p,u,nn,d=T[j];w=rng.dirichlet([1,1,1]);x=w@p;q=w@u
    if im[min(H_-1,int((1-q[1])*H_)),min(H_-1,int(q[0]*H_)),3]<150:continue
    if nn@(x-c0)<0:nn=-nn
    d=d+rng.normal(0,.22,3);d-=nn*(d@nn);d/=np.linalg.norm(d);l=np.cross(nn,d);L=rng.uniform(.024,.05) if QUI!='ouvrier' else rng.uniform(.010,.02);W_=rng.uniform(.0016,.0036);lift=rng.uniform(.001,.0085);k=len(VV);bande=rng.integers(8)/8;c=rng.random()
    if QUI=='sportive':lift*=.35
    for t in range(4):
      t/=3;c3=x-d*L*.3+d*L*t+nn*(-.0025+lift*np.sin(min(t*1.25,1)*1.9))+l*.004*np.sin(t*2+c*6)
      for sg in(-1,1):VV.append(c3+l*W_*sg*(1-.45*t));UU.append((bande+(.5+.49*sg)/8,1-t));NN.append(nn+l*.35*sg);CC.append((c,t,0,1))
    for t in range(3):a=k+2*t;FF.append((a,a+1,a+3,a+2))
  m2=bpy.data.meshes.new('meches');m2.from_pydata([tuple(v) for v in VV],[],FF);ul=m2.uv_layers.new(name='UVMap');cl=m2.color_attributes.new('Color','FLOAT_COLOR','POINT')
  for lp in m2.loops:ul.data[lp.index].uv=UU[lp.vertex_index]
  for i,c in enumerate(CC):cl.data[i].color=c
  NN=np.array(NN);NN/=np.linalg.norm(NN,axis=1,keepdims=True);m2.normals_split_custom_set_from_vertices([tuple(x) for x in NN])
  h=bpy.data.objects.new('meches',m2);bpy.context.scene.collection.objects.link(h);h.parent=rig;vg=h.vertex_groups.new(name='head');vg.add(list(range(len(VV))),1.0,'REPLACE');md=h.modifiers.new('a','ARMATURE');md.object=rig
  mm=bpy.data.materials.new('meches');m2.materials.append(mm);print('OBJ meches',len(FF)*2,'triangles')
meches()
for k in FACE:assert len(bpy.data.objects[k].data.vertices)==len(BASE[k]),(k,len(bpy.data.objects[k].data.vertices),len(BASE[k]))
rig.name='Squelette'
for x in bpy.context.selected_objects:x.select_set(False)
rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');eb=rig.data.edit_bones
for n in('thigh','calf','upperarm','lowerarm'):
  for sd in('_l','_r'):
    o=eb[n+sd];q=eb.new(n+'b'+sd);q.head=(o.head+o.tail)/2;q.tail=o.tail;q.roll=o.roll
    kids=[c for c in eb if c.parent==o and c!=q];q.parent=o;q.use_connect=False
    for c in kids:c.use_connect=False;c.parent=q
bpy.ops.object.mode_set(mode='OBJECT')
from mathutils.bvhtree import BVHTree
dg=bpy.context.evaluated_depsgraph_get();hb=bpy.data.objects['habits'];T_=BVHTree.FromPolygons([v.co for v in hb.data.vertices],[list(p.vertices) for p in hb.data.polygons])
co=bpy.data.objects['corps'].data;N_=[v.normal.copy() for v in co.vertices];nb=0
for v,nn in zip(co.vertices,N_):
  if T_.ray_cast(v.co-nn*.012,nn,.05)[0] is not None:v.co-=nn*.011;nb+=1
print('OBJ peau rentree',nb)
for n in('thigh','calf','upperarm','lowerarm'):
  for sd in('_l','_r'):
    B=rig.data.bones[n+sd];h=B.head_local;d=B.tail_local-B.head_local;L2=d.length_squared
    for o in [x for x in bpy.data.objects if x.type=='MESH']:
      a=o.vertex_groups.get(n+sd)
      if not a:continue
      b2=o.vertex_groups.new(name=n+'b'+sd);W2=[]
      for v in o.data.vertices:
        for g_ in v.groups:
          if g_.group==a.index and g_.weight>0:
            t=(v.co-h).dot(d)/L2;t=min(1,max(0,(t-.28)/.44));t=t*t*(3-2*t);W2.append((v.index,g_.weight*(1-t),g_.weight*t))
      for i,w0,w1 in W2:
        a.add([i],w0,'REPLACE')
        if w1>0:b2.add([i],w1,'REPLACE')
for o in [x for x in bpy.data.objects if x.type=='MESH']:
  bpy.context.view_layer.objects.active=o
  for x in bpy.context.selected_objects:x.select_set(False)
  o.select_set(True);bpy.ops.object.vertex_group_limit_total(limit=4)
for k in FACE:
  o=bpy.data.objects[k];o.shape_key_add(name='Basis',from_mix=False);B0=np.empty(len(o.data.vertices)*3);o.data.vertices.foreach_get('co',B0)
  for nom,F in FORME.items():
    if np.abs(F[k]).max()<1e-5:continue
    q=o.shape_key_add(name=nom,from_mix=False);q.data.foreach_set('co',(B0.reshape(-1,3)+F[k]).ravel());q.value=0
print('OBJ',[(o.name,len(o.data.vertices)) for o in bpy.data.objects if o.type=='MESH'],'taille',b.dimensions[:],rig.scale[:],rig.location[:])
# --- captures de mouvement ---
def bvh(f):
  L=open(f).read().split('\n');J=[];st=[];i=0
  while 'MOTION' not in L[i]:
    s=L[i].split()
    if s and s[0] in('ROOT','JOINT'):J.append(dict(n=s[1],p=st[-1] if st else -1,ch=[]));cur=len(J)-1
    elif s and s[0]=='End':cur=-9
    elif s and s[0]=='{':st.append(cur)
    elif s and s[0]=='}':st.pop()
    elif s and s[0]=='OFFSET' and st[-1]>=0:J[st[-1]]['o']=np.array(list(map(float,s[1:4])))
    elif s and s[0]=='CHANNELS':J[st[-1]]['ch']=s[2:]
    i+=1
  D=np.array([list(map(float,l.split())) for l in L[i+3:] if l.strip()])
  G={};P={};c=0
  def R(ax,a):
    a=np.radians(a);z=np.zeros_like(a);o=z+1;C,S=np.cos(a),np.sin(a)
    r={'X':[[o,z,z],[z,C,-S],[z,S,C]],'Y':[[C,z,S],[z,o,z],[-S,z,C]],'Z':[[C,-S,z],[S,C,z],[z,z,o]]}[ax]
    return np.moveaxis(np.array(r),2,0)
  for j in J:
    l=np.tile(np.eye(3),(len(D),1,1));t=np.tile(j['o'],(len(D),1)).astype(float)
    for ch in j['ch']:
      v=D[:,c];c+=1
      if 'position' in ch:
        if j['p']<0:t[:,'XYZ'.index(ch[0])]=v
      else:l=l@R(ch[0],v)
    if j['p']<0:G[j['n']]=l;P[j['n']]=t
    else:
      q=J[j['p']]['n'];G[j['n']]=G[q]@l;P[j['n']]=P[q]+np.einsum('nij,nj->ni',G[q],t)
  rest={}
  for j in J: rest[j['n']]=j['o']+(rest[J[j['p']]['n']] if j['p']>=0 else 0)
  return G,P,rest
MAP={'pelvis':'Hips','spine_01':'LowerBack','spine_02':'Spine','spine_03':'Spine1','neck_01':'Neck1','head':'Head'}
for s,S in(('_l','Left'),('_r','Right')):MAP.update({'clavicle'+s:S+'Shoulder','upperarm'+s:S+'Arm','lowerarm'+s:S+'ForeArm','hand'+s:S+'Hand','thigh'+s:S+'UpLeg','calf'+s:S+'Leg','foot'+s:S+'Foot','ball'+s:S+'ToeBase'})
NEXT={'upperarm':'ForeArm','lowerarm':'Hand','thigh':'Leg','calf':'Foot'}
C=np.array([[1,0,0],[0,0,-1],[0,1,0]],float)
bones={x.name:x for x in rig.data.bones}
print('BONES',[x.name for x in rig.data.bones])
REST={n:np.array(x.matrix_local.to_3x3()) for n,x in bones.items()}
POS={n:np.array(x.head_local) for n,x in bones.items()}
def align(a,b):
  return np.array(Vector(a).normalized().rotation_difference(Vector(b).normalized()).to_matrix())
order=[x.name for x in rig.data.bones]
def retarget(f):
  G,P,rest=bvh(W+'moc/b/'+f+'.bvh')
  leg=np.linalg.norm(rest['LeftLeg']-rest['LeftUpLeg'])+np.linalg.norm(rest['LeftFoot']-rest['LeftLeg'])
  tl=np.linalg.norm(POS['calf_l']-POS['thigh_l'])+np.linalg.norm(POS['foot_l']-POS['calf_l'])
  k=tl/leg;out={}
  for t,s in MAP.items():
    base,sd=(t[:-2],'Left' if t.endswith('_l') else 'Right') if t[-2:] in('_l','_r') else (t,'')
    al=np.eye(3)
    q='lowerarm' if base=='hand' else base
    if q in NEXT:
      tn={'upperarm':'lowerarm','lowerarm':'hand','thigh':'calf','calf':'foot'}[q]
      sn={'upperarm':'Arm','lowerarm':'ForeArm','thigh':'UpLeg','calf':'Leg'}[q]
      td=POS[tn+t[-2:]]-POS[q+t[-2:]];sd2=C@(rest[sd+NEXT[q]]-rest[sd+sn]);al=align(td,sd2)
    out[t]=np.einsum('ij,njk,kl->nil',C,G[s],C.T)@(al@REST[t])
  for sd in('_l','_r'):
    # poignet : 30 % du mouvement capte, le reste neutre (la capture des mains est bruitee)
    n0=len(out['hand'+sd]);rel=np.linalg.inv(REST['lowerarm'+sd])@REST['hand'+sd]
    for i in range(n0):
      neutre=out['lowerarm'+sd][i]@rel;out['hand'+sd][i]=nlerpM(neutre,out['hand'+sd][i],.3)
  hips=(P['LeftUpLeg']+P['RightUpLeg'])/2@C.T*k
  # hanches de la cible = milieu des cuisses ; on replace la tete du pelvis
  mid=(POS['thigh_l']+POS['thigh_r'])/2;off=np.linalg.inv(REST['pelvis'])@(POS['pelvis']-mid)
  root=hips+np.einsum('nij,j->ni',out['pelvis'],off)
  return out,root
def yaw(R,a):
  c,s=np.cos(a),np.sin(a);return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def fwd(out,i):
  d=out['pelvis'][i]@np.linalg.inv(REST['pelvis'])@np.array([0,-1,0.]);return math.atan2(d[0],-d[1])
def rot(out,root,a,o):
  Y=yaw(0,a);return {k:np.einsum('ij,njk->nik',Y,v) for k,v in out.items()},(root-o)@Y.T+o
def foot_floor(out,root):
  # hauteur minimale des pieds, par cinematique directe
  h=[]
  for s in('_l','_r'):
    p=root+0
    def seg(a,b,cur): return cur+np.einsum('nij,j->ni',out[a]@np.linalg.inv(REST[a]),POS[b]-POS[a])
    p=seg('pelvis','thigh'+s,root);p=seg('thigh'+s,'calf'+s,p);p=seg('calf'+s,'foot'+s,p);q=seg('foot'+s,'ball'+s,p)
    h+= [p[:,2]-POS['foot'+s][2],q[:,2]-POS['ball'+s][2]]
  return np.min(h,axis=0)
def bake(name,out,root,step=4,loop=False):
  act=bpy.data.actions.new(name);rig.animation_data_create();rig.animation_data.action=act
  n=len(root);idx=list(range(0,n,step))
  if loop and idx[-1]!=n-1: idx=list(np.round(np.linspace(0,n-1,round((n-1)/step)+1)).astype(int))
  prev={}
  for fi,i in enumerate(idx):
    glob={}
    for bn in order:
      B=bones[bn];par=B.parent
      rl=Matrix(REST[bn]) if not par else Matrix(REST[par.name]).inverted()@Matrix(REST[bn])
      pg=glob[par.name] if par else Matrix.Identity(3)
      gl=Matrix(out[bn][i]) if bn in out else pg@rl
      glob[bn]=gl;pb=rig.pose.bones[bn]
      if bn in out:
        q=((pg@rl).inverted()@gl).to_quaternion()
        if bn in prev and prev[bn].dot(q)<0:q.negate()
        prev[bn]=q;pb.rotation_mode='QUATERNION';pb.rotation_quaternion=q;pb.keyframe_insert('rotation_quaternion',frame=fi)
      if bn=='pelvis':
        pb.location=Matrix(REST[bn]).inverted()@(Vector(root[i])-Vector(POS[bn]));pb.keyframe_insert('location',frame=fi)
  tr=rig.animation_data.nla_tracks.new();tr.name=name;st=tr.strips.new(name,0,act);st.name=name
  rig.animation_data.action=None
  for pb in rig.pose.bones: pb.matrix_basis=Matrix.Identity(4)
def slc(o,r,a,z): return {k:v[a:z].copy() for k,v in o.items()},r[a:z].copy()
def nlerpM(a,b,t):
  return np.array(Matrix(a).to_quaternion().slerp(Matrix(b).to_quaternion(),t).to_matrix())
def miroir(o):
  M=np.diag([-1.,1,1]);r={}
  for k,v in o.items():
    q=k[:-2]+('_r' if k.endswith('_l') else '_l') if k[-2:] in('_l','_r') else k
    r[q]=(M@(v@np.linalg.inv(REST[k]))@M)@REST[q]
  return r
def symetrise(o,r,ecart=0.0,bras=1.0):
  # moyenne le pas gauche et le pas droit : plus aucune boiterie ni tremblement
  n=len(r)-1;m=miroir(o);h=n//2;R={}
  for k in o:
    R[k]=np.array([nlerpM(o[k][i%n],m[k][(i+h)%n],.5) for i in range(n+1)])
  rm=r*[-1,1,1];r2=np.array([(r[i%n]+rm[(i+h)%n])/2 for i in range(n+1)])
  for sd,sg in(('_l',1),('_r',-1)):
    E=np.array(Matrix.Rotation(-ecart*sg,3,'Y'))
    for k in('thigh','calf','foot'):R[k+sd]=E@R[k+sd]
    if bras!=1.0:
      for k in('upperarm','lowerarm','hand'):
        pass
  return R,r2
def cycle(f,lo,hi,a0=0,name='',inplace=True,sym=None,calme=0,double=False):
  o,r=retarget(f);n=len(r);best=None
  feat=np.concatenate([o[k].reshape(n,9) for k in('thigh_l','thigh_r','calf_l','calf_r','upperarm_l','upperarm_r','spine_02')],1)
  vel=np.gradient(feat,axis=0)*12
  for i in range(a0+6,n-lo-6,2):
    for L in range(lo,min(hi,n-i-6),1):
      e=((feat[i]-feat[i+L])**2).sum()+((vel[i]-vel[i+L])**2).sum()
      if calme:e+=calme*(vel[i:i+L:12]**2).sum()/L*12
      if best is None or e<best[0]:best=(e,i,L)
  e,i,L=best;o,r=slc(o,r,i,i+L+1)
  d=r[-1]-r[0];a=-math.atan2(d[0],-d[1]) if inplace else -fwd(o,0)
  o,r=rot(o,r,a,r[0]*[1,1,0]);d=r[-1]-r[0];sp=np.linalg.norm(d[:2])/(L/120)
  t=np.linspace(0,1,L+1)[:,None]
  r=r-d*t;r[:,:2]-=r[:,:2].mean(0) 
  # raccord : on repartit l'ecart de pose sur le cycle
  for k in o:
    q0=o[k][0].copy();qe=o[k][-1].copy();D=q0@np.linalg.inv(qe)
    for j in range(L+1):
      w=t[j,0];w=w*w*(3-2*w);o[k][j]=nlerpM(np.eye(3),D,w)@o[k][j]
  if sym is not None:o,r=symetrise(o,r,sym)
  r[:,2]-=np.percentile(foot_floor(o,r),8)
  print('CYCLE',name,f,'err %.3f'%e,'frames',i,L,'vitesse %.2f m/s'%sp);bake(name+('_r' if double else ''),o,r,3,True)
  if double:bake(name+'_l',miroir(o),r*[-1,1,1],3,True)
  return sp
def shot(f,a,z,name):
  o,r=retarget(f);z=z or len(r);o,r=slc(o,r,a,z)
  o,r=rot(o,r,-fwd(o,-1),r[-1]*[1,1,0]);r[:,:2]-=r[-1,:2];r[:,2]-=np.percentile(foot_floor(o,r)[-60:],50)
  print('SHOT',name,'z0 %.2f z1 %.2f'%(r[0,2],r[-1,2]),len(r)/120,'s debut xy',r[0,:2]);bake(name,o,r,4)
if '--scan' in sys.argv:
  for f in('140_01','140_02','140_08','140_09','104_13','140_06'):
    o,r=retarget(f);print(f,len(r),[round(float(x),2) for x in r[::60,2]])
  sys.exit()
cycle('07_01',110,150,name='marche',sym=.035)
cycle('09_01',70,100,name='course',sym=.03)
cycle('77_19',90,260,name='boite',sym=None,double=True)
cycle('111_03',150,420,name='rampe')
cycle('14_01',240,420,a0=100,name='garde',inplace=False,calme=4)
EV={}
def coup(f,pic,av,ap,name,membre):
  o,r=retarget(f);a=max(0,pic-av);z=min(len(r),pic+ap);o,r=slc(o,r,a,z)
  i=pic-a;o,r=rot(o,r,-fwd(o,0),r[0]*[1,1,0]);r[:,:2]-=r[0,:2];r[:,2]-=np.percentile(foot_floor(o,r),10)
  t0=i/120+.05;EV[name]=dict(contact=round(t0,3),duree=round((z-a-1)/120,3),membre=membre)
  print('COUP',name,f,EV[name]);bake(name,o,r,2)
coup('14_02',3048,26,44,'direct_g','hand_l');coup('14_03',1755,34,48,'direct_d','hand_r')
coup('14_01',2909,34,46,'crochet','hand_l');coup('17_10',2160,46,56,'uppercut','hand_r')
coup('135_04',368,60,75,'pied_haut','foot_r');coup('74_03',217,60,70,'pied_bas','foot_r')
coup('124_07',0,0,1,'x_','hand_r') if 0 else None
def lancer(f,name):
  o,r=retarget(f);q=[]
  n=len(r);p=np.array([ (np.linalg.inv(REST['x']) if 0 else 0) for _ in range(0)])
  G,P,rest=bvh(W+'moc/b/'+f+'.bvh');v=np.linalg.norm(np.gradient(P['RightHand']-P['Hips'],axis=0),axis=1);coup(f,60+int(np.convolve(v,np.ones(9)/9,'same')[60:-20].argmax()),70,60,name,'hand_r')
lancer('111_33','lancer');lancer('124_07','batte')
import json
json.dump(EV,open(OUT+'coups.json','w'))
o,r=retarget('07_01');o,r=rot(o,r,-fwd(o,60),r[60]*[1,1,0]);N=481;t=np.linspace(0,2*np.pi,N)
def avg(k):
  m=o[k][56:187].mean(0);u,_,v=np.linalg.svd(m);return u@v
def rx(a): return np.array(Matrix.Rotation(a,3,'X'))
def rz(a): return np.array(Matrix.Rotation(a,3,'Z'))
def ry(a): return np.array(Matrix.Rotation(a,3,'Y'))
z={}
for k in o:
  arm=any(q in k for q in('arm','hand','clavicle'));base=avg(k) if arm else REST[k];F=[]
  for a in t:
    br=np.sin(2*a);sw=np.sin(a);e=np.eye(3)
    if k in('spine_02','spine_03'):e=rx(.012*br)@ry(.008*sw)
    if k=='head':e=rz(.05*np.sin(a+.6))@rx(.015*br)
    if arm:e=rx(.012*br)@ry(.008*sw)
    if k in('thigh_l','thigh_r','calf_l','calf_r'):e=ry(-.008*sw)
    if k[:5] in('thigh','calf_'):e=e@ry(.06 if k.endswith('_l') else -.06)
    F.append(e@base)
  z[k]=np.array(F)
rr=np.tile(POS['pelvis'],(N,1)).astype(float);rr[:,0]+=.008*np.sin(t);bake('repos',z,rr,4,True)
shot('140_01',190,790,'relever_ventre')
shot('140_08',290,840,'relever_dos')
# dix autres facons de se relever, toutes tirees de vraies captures
for f,a,z,n in(('77_17',250,700,'rel_ventre_pompe'),('77_18',250,680,'rel_ventre_genou'),('140_02',285,720,'rel_ventre_vif'),('114_02',640,1330,'rel_ventre_lent'),('111_08',520,1360,'rel_ventre_appui'),
 ('113_08',1320,1700,'rel_dos_vif'),('140_03',300,840,'rel_dos_assis'),('111_06',230,1300,'rel_dos_lent'),('111_07',1110,1800,'rel_cote_main'),('114_11',1550,2500,'rel_cote_lent'),('127_23',135,300,'rel_roulade')):shot(f,a,z,n)
cycle('126_01',120,320,name='nage',inplace=False) if 0 else None
bpy.ops.object.select_all(action='SELECT')
for o in list(bpy.data.objects):
  if o.type not in('MESH','ARMATURE'):bpy.data.objects.remove(o)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)),QUI+'.blend'),compress=True)
bpy.context.scene.render.fps=30
bpy.ops.export_scene.gltf(filepath=OUT+QUI+'.glb',export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_image_format='AUTO',export_yup=True,export_force_sampling=True,export_optimize_animation_size=False,export_tangents=True,export_morph=True,export_morph_normal=True,export_morph_tangent=False,export_vertex_color='ACTIVE',export_all_vertex_colors=True)
print('OK',os.path.getsize(OUT+QUI+'.glb')/1e6)
