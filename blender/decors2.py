# Ring et ruelle, terrain de crash-test, parachute : modelises ici
import outils_decor as O
from outils_decor import *
import random
def cloture(x0,y0,x1,y1,h=2.6):
  a,b=Vector((x0,y0,0)),Vector((x1,y1,0));n=max(1,round((b-a).length/2.5))
  for i in range(n+1):p=a.lerp(b,i/n);cyl(p,p+Vector((0,0,h)),.035,'zinc',8)
  for z in(.08,h/2,h):cyl(a+Vector((0,0,z)),b+Vector((0,0,z)),.02,'zinc',6)
  c=(a+b)/2;d=b-a;box((c.x,c.y,h/2),(max(abs(d.x),.02),max(abs(d.y),.02),h),'grillage',col=False);box((c.x,c.y,2),(max(abs(d.x),.08),max(abs(d.y),.08),4),'',vis=False,k='metal')
# ---------------- COMBAT : cour 24 x 30 entre immeubles, ring au centre
O.reset()
box((0,0,-.25),(120,120,.5),'asphalte',k='beton')
for s in(-1,1):box((s*11.3,0,.07),(1.6,40,.14),'trottoir',.02,k='beton')
R=3.25;H=1.0
box((0,3,H/2-.06),(2*R+1.1,2*R+1.1,H-.12),'jupe',col=False);box((0,3,H/2),(2*R+1.2,2*R+1.2,H),'',vis=False,k='tissu')
box((0,3,H-.05),(2*R+1.2,2*R+1.2,.1),'tapis',.02,col=False)
for sx in(-1,1):
  for sy in(-1,1):
    x,y=sx*R,3+sy*R;cyl((x,y,0),(x,y,H+1.42),.055,'acier',14);COL_=O.COL;COL_.append(dict(c=[x,1.2,-y],s=[.13,2.4,.13],ry=0,k='metal'))
    c=box((x-sx*.13,y-sy*.13,H+.72),(.2,.34,1.15),'coin_rouge' if sx*sy>0 else 'coin_bleu',.05,col=False,rot=math.pi/4*sx*sy);O.COL.append(dict(c=[x-sx*.13,H+.72,-(y-sy*.13)],s=[.26,1.15,.26],ry=0,k='tissu'))
for i,z in enumerate((.42,.82,1.22)):
  m=('corde_r','corde_b','corde_r')[i]
  for s in(-1,1):
    cyl((-R,3+s*R,H+z),(R,3+s*R,H+z),.021,m,10);cyl((s*R,3-R,H+z),(s*R,3+R,H+z),.021,m,10)
    O.COL.append(dict(c=[0,H+z,-(3+s*R)],s=[2*R,.06,.06],ry=0,k='tissu',corde=1));O.COL.append(dict(c=[s*R,H+z,-3],s=[.06,.06,2*R],ry=0,k='tissu',corde=1))
for i in range(4):box((-R-.35-.0,3-R-.62-.28*(3-i),.25*(i+.5)),(1.1,.28,.25*(i+1)*1.0 if 0 else .25),'acier',.005,col=False);O.COL.append(dict(c=[-R-.35,.125*(i+1),-(3-R-.62-.28*(3-i))],s=[1.1,.25*(i+1),.28],ry=0,k='metal',marche=1))
O.COL.append(dict(rampe=[[-R-.35,0,-(3-R-.62-.28*4)],[-R-.35,H,-(3-R-.5)]],w=1.1,k='metal'))
# projecteurs au-dessus du ring
for sx in(-1,1):
  for sy in(-1,1):cyl((sx*5.6,3+sy*5.6,0),(sx*5.6,3+sy*5.6,5.4),.06,'acier',10);O.COL.append(dict(c=[sx*5.6,2.7,-(3+sy*5.6)],s=[.14,5.4,.14],ry=0,k='metal'));box((sx*5.45,3+sy*5.45,5.3),(.5,.5,.3),'acier',.03,col=False,rot=math.pi/4)
for a,b in(((-5.6,-2.6),(5.6,-2.6)),((-5.6,8.6),(5.6,8.6)),((-5.6,-2.6),(-5.6,8.6)),((5.6,-2.6),(5.6,8.6))):cyl((*a,5.3),(*b,5.3),.04,'acier',8)
cloture(-10,14.6,10,14.6)
for x,y in((-9.2,-7),(9.0,-10.5)):  # bennes
  box((x,y,.75),(1.5,2.6,1.2),'benne',.03,k='metal');box((x,y,1.4),(1.56,2.66,.08),'benne_c',.02,col=False)
  for q in(-1,1):box((x,y+q*.9,.08),(1.3,.12,.16),'acier',col=False)
for i in range(9):box((-6+i*1.5,-13.2,.004),(.9,.12,.006),'peinture_blanche',col=False)
O.finish('combat')
# ---------------- CRASH-TEST : grande piste
O.reset()
box((0,0,-.25),(260,200,.5),'asphalte',k='beton')
for y in(-30,30):box((0,y,.004),(120,.18,.006),'peinture_jaune',col=False)
for x in range(-60,61,6):box((x,0,.004),(2.6,.16,.006),'peinture_blanche',col=False)
# mur d'essai
box((46,0,2.5),(2.2,16,5),'beton_clair',.05,k='beton')
for i in range(8):box((44.86,-7+i*2,2.5),(.02,1,5),'peinture_jaune' if i%2 else 'noir',col=False)
# escalier geant : 40 marches, 8 m de haut
n=40;ri=.2;ru=.3;x0=-46;w=6
for i in range(n):
  x=x0+ru*(i+.5);z=ri*(i+1);box((x,16,z/2),(ru,w,z),'beton_clair',.006,col=False);O.COL.append(dict(c=[x,z/2,-16],s=[ru,z,w],ry=0,k='beton',marche=1))
O.COL.append(dict(rampe=[[x0-.3,0,-16],[x0+n*ru,n*ri,-16]],w=w,k='beton'))
xt=x0+n*ru;box((xt+3.5,16,4),(7,w,8),'beton_clair',.02,k='beton')
for s in(-1,1):rail((xt,16+s*w/2,8),(xt+7,16+s*w/2,8))
# plongeoir de 10 et 20 m avec echelle remplacee par une rampe en zigzag
tx,ty=0,34
for lv,z in enumerate((5,10,15,20)):
  box((tx,ty,z-.08),(6,6,.16),'plancher',k='bois')
  for sx in(-1,1):
    for sy in(-1,1):box((tx+sx*2.9,ty+sy*2.9,z-2.5),(.2,.2,5),'acier',col=(lv==0 or 1),k='metal')
  for a,b in(((-2.9,2.95),(2.9,2.95)),):rail((tx+a[0],ty+a[1],z),(tx+b[0],ty+b[1],z))
  s=1 if lv%2==0 else -1;z0=z-5;X0=tx-s*8.6 if 1 else 0
  # volee exterieure, le long du cote arriere
  yb=ty+3.75;a=Vector((tx-s*4.4,yb,z0));b=Vector((tx+s*4.4,yb,z));m=25
  for i in range(m):
    x=a.x+(b.x-a.x)*(i+.5)/m;zz=z0+(i+1)*.2;box((x,yb,zz-.03),(.38,1.3,.06),'tole_larmee',col=False);O.COL.append(dict(c=[x,zz-.1,-yb],s=[8.8/m,.2,1.3],ry=0,k='metal',marche=1))
  O.COL.append(dict(rampe=[[a.x-s*.35,z0,-yb],[b.x,z,-yb]],w=1.3,k='metal'))
  rail(Vector((a.x,yb+.65,z0)),Vector((b.x,yb+.65,z)));O.COL.append(dict(c=[tx,z0+3.3,-(yb+.7)],s=[11,6.6,.08],ry=0,k='metal',inv=1))
  box((tx+s*5.1,ty+3.4,z-.08),(1.5,2.0,.16),'plancher',k='bois');box((tx+s*3.7,ty+2.6,z-.08),(1.6,.9,.16),'plancher',k='bois')
# trampolines : cadre + toile
for x,y,r in((0,24,2.4),(9,24,1.7),(-9,24,1.7)):
  N=28
  for i in range(N):
    a,b=i/N*math.tau,(i+1)/N*math.tau;cyl((x+r*math.cos(a),y+r*math.sin(a),.8),(x+r*math.cos(b),y+r*math.sin(b),.8),.04,'acier',8)
    if i%4==0:cyl((x+r*math.cos(a),y+r*math.sin(a),0),(x+r*math.cos(a),y+r*math.sin(a),.8),.03,'acier',8)
    cyl((x+r*.86*math.cos(a),y+r*.86*math.sin(a),.79),(x+r*math.cos(a),y+r*math.sin(a),.8),.008,'zinc',5)
  bpy.ops.mesh.primitive_cylinder_add(radius=r*.87,depth=.02,vertices=40,location=(x,y,.79));o=bpy.context.object;o.data.materials.append(mat('toile_noire'));O.L.append(o)
# support de catapulte et portique du marteau
box((-24,-14,.35),(4.2,1.8,.3),'bois_fonce',.03,k='bois')
for s in(-1,1):box((-24.4,-14+s*.7,1.0),(.25,.2,1.4),'bois_fonce',.02,k='bois')
for s in(-1,1):box((24,-16+s*3.2,3.2),(.5,.4,6.4),'acier',.02,k='metal')
box((24,-16,6.5),(.6,7.2,.4),'acier_jaune',.02,k='metal')
# rampe de lancement
bpy.ops.mesh.primitive_cube_add(size=1);
o=bpy.context.object;o.data.from_pydata if 0 else None;bpy.data.objects.remove(o)
O.finish('crash')
# ---------------- PARACHUTE : voile gonflee, sac, avion
O.reset()
V=[];F=[];NX,NY=27,8;SP,CH=6.4,2.5
def aile(u,v,ep):
  # u envergure -1..1, v corde 0..1 ; voile a caissons
  th=u*1.02;Rr=SP/2/math.sin(1.02);x=Rr*math.sin(th);z=Rr*(math.cos(th)-1);c=CH*(1-.10*u*u)
  prof=.34*(2.96*math.sqrt(max(v,0))-1.26*v-3.5*v*v+2.8*v**3-1.0*v**4)*.42*c/CH
  cais=.055*abs(math.sin((u+1)/2*9*math.pi))*(1-v)*1.0
  y=-(v-.35)*c;h=(prof+cais) if ep>0 else -prof*.22
  n=Vector((math.sin(th),0,math.cos(th)));return Vector((x,y,z))+n*h
for ep in(1,-1):
  b=len(V)
  for i in range(NX*2+1):
    for j in range(NY+1):V.append(aile(-1+i/NX,j/NY if ep<0 else (j/NY)**1.3,ep))
  for i in range(NX*2):
    for j in range(NY):
      q=(b+i*(NY+1)+j,b+(i+1)*(NY+1)+j,b+(i+1)*(NY+1)+j+1,b+i*(NY+1)+j+1);F.append(q if ep<0 else q[::-1])
me=bpy.data.meshes.new('voile');me.from_pydata([tuple(v) for v in V],[],F);me.update();ob=bpy.data.objects.new('voile',me);bpy.context.scene.collection.objects.link(ob);me.materials.append(mat('voile'));me.materials.append(mat('voile2'))
for p in me.polygons:
  p.use_smooth=True;ii=(p.vertices[0]%((NX*2+1)*(NY+1)))//(NY+1);p.material_index=1 if (ii//6)%3==1 else 0
O.L.append(ob);att=Vector((0,0,-5.4))
for s in(-1,1):
  for u in(.15,.4,.65,.9):
    for v in(.08,.35,.62,.92):cyl(aile(s*u,v,-1),(s*.22,0,-5.2+.0),.006,'suspente',4)
  cyl((s*.22,0,-5.2),(s*.17,0,-5.75),.013,'suspente',6)
sel=[o for o in O.L]
for x in bpy.context.selected_objects:x.select_set(False)
for o in sel:o.select_set(True)
bpy.context.view_layer.objects.active=ob;bpy.ops.object.join();ob.name='parachute';bpy.ops.export_scene.gltf(filepath=OUT+'parachute.glb',export_format='GLB',use_selection=True);print('LIEU parachute',len(ob.data.polygons))
O.reset()
box((0,0,.0),(.34,.17,.5),'sac',.05,col=False);box((0,-.1,.02),(.26,.06,.36),'sac2',.03,col=False)
for s in(-1,1):
  box((s*.12,.12,.05),(.05,.03,.62),'sac2',.01,col=False);box((s*.12,.05,.33),(.05,.17,.03),'sac2',.01,col=False)
for x in bpy.context.selected_objects:x.select_set(False)
for o in O.L:o.select_set(True)
bpy.context.view_layer.objects.active=O.L[0];bpy.ops.object.join();bpy.context.object.name='sac';bpy.ops.export_scene.gltf(filepath=OUT+'sac.glb',export_format='GLB',use_selection=True);print('LIEU sac')
# avion cargo : fuselage ouvert a l'arriere (soute 2.4 x 9)
O.reset();N=28
def anneau(y,rx,rz,cz):return [(rx*math.cos(a),y,cz+rz*math.sin(a)) for a in [i/N*math.tau for i in range(N)]]
def peau(P,m,inv=False):
  V=[v for r in P for v in r];F=[]
  for k in range(len(P)-1):
    for i in range(N):j=(i+1)%N;q=(k*N+i,k*N+j,(k+1)*N+j,(k+1)*N+i);F.append(q[::-1] if inv else q)
  me=bpy.data.meshes.new(m);me.from_pydata(V,[],F);me.update()
  for p in me.polygons:p.use_smooth=True
  o=bpy.data.objects.new(m,me);bpy.context.scene.collection.objects.link(o);me.materials.append(mat(m));O.L.append(o)
peau([anneau(y,1.62*s,1.62*s,1.25+dz) for y,s,dz in((13.5,.08,-.35),(13.2,.35,-.3),(12.4,.62,-.2),(11,.86,-.05),(9,1,0),(4,1,0),(0,1,0),(-2.6,1,0))],'avion_ext')
peau([anneau(y,1.5,1.5,1.25) for y in(8.5,4,0,-2.6)],'avion_int',True)
box((0,3,-.06),(2.3,11.4,.12),'tole_larmee',k='metal')
for s in(-1,1):
  box((s*1.32,3,.42),(.36,10,.06),'toile',.02,col=False);box((s*1.6,3,1.2),(.2,11.4,2.6),'',vis=False,k='metal')
  for i in range(6):cyl((s*1.18,-1.2+i*1.7,0),(s*1.18,-1.2+i*1.7,.42),.02,'acier',6)
  box((s*8.2,5.6,2.75),(13.4,2.4,.24),'avion_ext',.1,col=False)
  peau([[(v[0]+s*4.6,v[1],v[2]) for v in anneau(y,.5*q,.5*q,2.5)] for y,q in((8.6,.3),(8.3,.8),(7,1),(4.8,.85),(3.8,.2))],'avion_ext')
  cyl((s*1.3,-2.6,2.2),(s*1.3,8,2.2),.02,'acier',6)
box((0,8.6,1.2),(3,.12,3),'avion_int',k='metal')
box((0,-6.4,3.0),(.24,5.6,1.0),'avion_ext',.05,col=False);box((0,-8.4,4.4),(.22,1.9,2.6),'avion_ext',.05,col=False);box((0,-8.6,5.6),(6.4,1.5,.16),'avion_ext',.05,col=False)
box((0,-4.3,-.5),(2.2,3.5,.1),'tole_larmee',.01,k='metal',rx=.24)
O.finish('avion')
