# Fabrique le personnage : base MakeHuman (CC0) + habits + captures de mouvement CMU -> perso.glb
import bpy,addon_utils,sys,os,math,numpy as np
from mathutils import Matrix,Vector,Quaternion
W=os.path.expanduser('~/w/');OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../game/assets/')
A=W+'mhassets/'
bpy.ops.wm.read_factory_settings(use_empty=True)
addon_utils.enable('bl_ext.user_default.mpfb',default_set=True)
from bl_ext.user_default.mpfb.services.humanservice import HumanService as HS
from bl_ext.user_default.mpfb.services.targetservice import TargetService as TS
from bl_ext.user_default.mpfb.entities.objectproperties import HumanObjectProperties as HP
b=HS.create_human()
for k,v in dict(gender=1.0,age=.5,muscle=.62,weight=.5,height=.68,proportions=.7,caucasian=1.0,african=0.0,asian=0.0).items(): HP.set_value(k,v,entity_reference=b)
TS.reapply_macro_details(b)
rig=HS.add_builtin_rig(b,'game_engine')
def add(p,t): return HS.add_mhclo_asset(A+p,b,asset_type=t,subdiv_levels=0)
parts={'yeux':add('eyes/high-poly/high-poly.mhclo','Eyes'),'sourcils':add('eyebrows/eyebrow001/eyebrow001.mhclo','Eyebrows'),
 'cils':add('eyelashes/eyelashes02/eyelashes02.mhclo','Eyelashes'),'dents':add('teeth/teeth_base/teeth_base.mhclo','Teeth'),
 'cheveux':add('hair/short02/short02.mhclo','Hair'),'habits':add('clothes/male_casualsuit06/male_casualsuit06.mhclo','Clothes'),
 'chaussures':add('clothes/shoes02/shoes02.mhclo','Clothes')}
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
_t=cv2.imread(g('clothes/male_casualsuit06/*diffuse.png'));_k=_t.shape[0]/900
for x0,y0,x1,y1 in((180,104,264,150),(400,106,562,186),(658,138,684,160)):
  x0,y0,x1,y1=[int(v*_k) for v in(x0,y0,x1,y1)];_t[y0:y1,x0:x1]=(206,206,206)
cv2.imwrite(W+'habits_diffuse.jpg',_t,[1,94])
M={'yeux':mat('yeux',g('eyes/materials/brown*.png'),rough=.08,alpha=True,size=512),
'sourcils':mat('sourcils',g('eyebrows/eyebrow001/*.png'),alpha=True,size=512),
'cils':mat('cils',g('eyelashes/eyelashes02/*.png'),alpha=True,size=512),
'dents':mat('dents',g('teeth/teeth_base/*.png'),rough=.3,size=512),
'cheveux':mat('cheveux',g('hair/short02/*diffuse.png'),g('hair/short02/*normal.png'),alpha=True,rough=.55,size=1024),
'habits':mat('habits',W+'habits_diffuse.jpg',g('clothes/male_casualsuit06/*normal.png'),rough=.9),
'chaussures':mat('chaussures',g('clothes/shoes02/*diffuse.png'),rough=.7,size=1024)}
peau=mat('peau',A+'skins/young_caucasian_male/young_lightskinned_male_diffuse.png',rough=.55)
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
clean(b,peau,'corps')
for k,o in parts.items(): clean(o,M[k],k)
rig.name='Squelette'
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
def cycle(f,lo,hi,a0=0,name='',inplace=True):
  o,r=retarget(f);n=len(r);best=None
  feat=np.concatenate([o[k].reshape(n,9) for k in('thigh_l','thigh_r','calf_l','calf_r','upperarm_l','upperarm_r','spine_02')],1)
  vel=np.gradient(feat,axis=0)*12
  for i in range(a0+6,n-lo-6,2):
    for L in range(lo,min(hi,n-i-6),1):
      e=((feat[i]-feat[i+L])**2).sum()+((vel[i]-vel[i+L])**2).sum()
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
  r[:,2]-=np.percentile(foot_floor(o,r),8)
  print('CYCLE',name,f,'err %.3f'%e,'frames',i,L,'vitesse %.2f m/s'%sp);bake(name,o,r,3,True);return sp
def shot(f,a,z,name):
  o,r=retarget(f);z=z or len(r);o,r=slc(o,r,a,z)
  o,r=rot(o,r,-fwd(o,-1),r[-1]*[1,1,0]);r[:,:2]-=r[-1,:2];r[:,2]-=np.percentile(foot_floor(o,r)[-60:],50)
  print('SHOT',name,'z0 %.2f z1 %.2f'%(r[0,2],r[-1,2]),len(r)/120,'s debut xy',r[0,:2]);bake(name,o,r,4)
if '--scan' in sys.argv:
  for f in('140_01','140_02','140_08','140_09','104_13','140_06'):
    o,r=retarget(f);print(f,len(r),[round(float(x),2) for x in r[::60,2]])
  sys.exit()
cycle('07_01',110,150,name='marche')
cycle('09_01',70,100,name='course')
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
bpy.ops.object.select_all(action='SELECT')
for o in list(bpy.data.objects):
  if o.type not in('MESH','ARMATURE'):bpy.data.objects.remove(o)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)),'perso.blend'),compress=True)
bpy.context.scene.render.fps=30
bpy.ops.export_scene.gltf(filepath=OUT+'perso.glb',export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_image_format='AUTO',export_yup=True,export_force_sampling=True,export_optimize_animation_size=False,export_tangents=True)
print('OK',os.path.getsize(OUT+'perso.glb')/1e6)
