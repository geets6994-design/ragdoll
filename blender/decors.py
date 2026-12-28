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
    o=bpy.context.object;o.data.materials.clear();o.data.materials.append(mat(m));o.name=o.data.name=m;uvs(o);R.append(o)
  for o in R:o.select_set(True)
  bpy.ops.export_scene.gltf(filepath=OUT+name+'.glb',export_format='GLB',use_selection=True,export_animations=False)
  json.dump(COL,open(OUT+name+'.json','w'),separators=(',',':'));print('LIEU',name,len(COL),sum(len(o.data.polygons) for o in R),[o.name for o in R],flush=True)
def rail(a,b,h=1.05,m='acier_jaune'):
  a,b=Vector(a),Vector(b);n=max(1,round((b-a).length/1.3))
  for i in range(n+1):p=a.lerp(b,i/n);cyl(p,p+Vector((0,0,h)),.024,m)
  for z in(h,h*.52):cyl(a+Vector((0,0,z)),b+Vector((0,0,z)),.024,m)
  c=(a+b)/2;d=b-a
  if abs(d.z)<.01:box((c.x,c.y,c.z+h/2),(abs(d.x)+.05,abs(d.y)+.05,h),'',vis=False,k='metal')
# ---------------- ENTREPOT 32 x 22 x 7.5
reset();W,D,H=32,22,7.5
box((0,0,-.25),(W+1,D+1,.5),'sol_entrepot',k='beton')
for s in(-1,1):
  box((0,s*(D/2+.15),1.6),(W+.6,.3,3.2),'brique',k='beton');box((0,s*(D/2+.12),3.2+2.27),(W+.6,.12,4.54),'tole',k='metal')
  box((s*(W/2+.15),0,1.6),(.3,D,3.2),'brique',k='beton');box((s*(W/2+.12),0,3.2+2.15),(.12,D+.4,4.3),'tole',k='metal')
  box((0,s*(D/2-.03),3.22),(W,.16,.1),'beton_clair',col=False);box((s*(W/2-.03),0,3.22),(.16,D,.1),'beton_clair',col=False)
  box((0,s*(D/2-.02),.09),(W,.06,.18),'beton_clair',col=False);box((s*(W/2-.02),0,.09),(.06,D,.18),'beton_clair',col=False)
for s in(-1,1):
  me=bpy.data.meshes.new('pignon');x=s*(W/2+.12);me.from_pydata([(x,-D/2-.2,7.45),(x,D/2+.2,7.45),(x,D/2+.2,7.72),(x,0,8.62),(x,-D/2-.2,7.72)],[],[(0,1,2,3,4)]);me.update()
  o=bpy.data.objects.new('pignon',me);bpy.context.scene.collection.objects.link(o);o.data.materials.append(mat('tole'));L.append(o)
def ibeam(p,h,m='acier'):
  x,y=p;box((x,y,h/2),(.26,.2,h),'',vis=False,k='metal')
  for s in(-1,1):box((x,y+s*.1,h/2),(.24,.018,h),m,col=False)
  box((x,y,h/2),(.014,.2,h),m,col=False);box((x,y,.015),(.4,.36,.03),m,col=False)
N=7
for i in range(N):
  x=-W/2+.6+(W-1.2)*i/(N-1)
  for s in(-1,1):ibeam((x,s*(D/2-.16)),H-.3)
  # ferme : membrures + treillis
  top=lambda y:H+.95-abs(y)/(D/2)*.9
  for y0,y1 in((-D/2,0),(0,D/2)):
    a,b=Vector((x,y0,top(y0))),Vector((x,y1,top(y1)));c=(a+b)/2;d=b-a;box(c,(.12,d.length,.12),'acier',col=False,rx=math.atan2(d.z,d.y))
  box((x,0,H-.35),(.12,D-.1,.12),'acier',col=False);M=12
  for j in range(M):
    y=-D/2+.3+(D-.6)*j/M;y2=-D/2+.3+(D-.6)*(j+1)/M
    a,b=((x,y,H-.35),(x,y2,top(y2))) if j%2==0 else ((x,y,top(y)),(x,y2,H-.35));cyl(a,b,.032,'acier',6)
for y in(-9,-6,-3,3,6,9):box((0,y,H+1.0-abs(y)/(D/2)*.9),(W,.07,.12),'acier',col=False)
# toit avec bandes de lumiere
sl=math.atan2(.9,D/2);ln=math.hypot(.9,D/2)
xs=[-W/2-.2,-12.6,-9.6,-4.2,-1.2,4.2,7.2,12.4,14.6,W/2+.2]
for s in(-1,1):
  for j in range(len(xs)-1):
    a,b=xs[j],xs[j+1];sky=j%2==1
    if not sky:box(((a+b)/2,s*D/4,H+.62),(b-a,ln,.05),'tole_toit',col=False,rx=-s*sl)
    else:
      box(((a+b)/2,s*(D/2-1.2),H+.62-.9*((D/2-1.2)-D/4)/(D/2)),(b-a,2.5,.05),'tole_toit',col=False,rx=-s*sl)
      box(((a+b)/2,s*.6,H+.62+.9*(D/4-.6)/(D/2)),(b-a,1.25,.05),'tole_toit',col=False,rx=-s*sl)
      for q in range(4):box((a+(b-a)*(q)/3,s*D/4,H+.65),(.05,ln*.72,.07),'acier',col=False,rx=-s*sl)
      for q in range(4):
        y=D/4+(q-1.5)*2;box(((a+b)/2,s*y,H+.67-.9*(y-D/4)/(D/2)),(b-a,.05,.06),'acier',col=False,rx=-s*sl)
      box(((a+b)/2,s*D/4,H+.67),(b-a,ln*.74,.012),'verre_toit',col=False,rx=-s*sl)
box((0,0,H+1.8),(W+2,D+2,.4),'',vis=False)
# rideau metallique + porte
box((-6,-D/2+.02,2.0),(4.2,.08,4.0),'rideau',col=False)
for x in(-8.2,-3.8):box((x,-D/2+.06,2.1),(.18,.2,4.2),'acier_jaune',.01,col=False)
box((-6,-D/2+.1,4.25),(4.7,.45,.45),'acier',.02,col=False)
# mezzanine 11 x 6.4 a 3.2 m
mx0,mx1,my0,my1,mz=4.4,W/2,D/2-6.4,D/2,3.2
box(((mx0+mx1)/2,(my0+my1)/2,mz-.06),(mx1-mx0,my1-my0,.12),'plancher',k='bois')
box(((mx0+mx1)/2,my0,mz-.22),(mx1-mx0,.12,.3),'acier',col=False);box((mx0,(my0+my1)/2,mz-.22),(.12,my1-my0,.3),'acier',col=False)
for x in(mx0+.15,(mx0+mx1)/2,mx1-.3):ibeam((x,my0+.05),mz-.1)
ibeam((mx0+.15,my1-.3),mz-.1)
for i in range(1,8):box((mx0+(mx1-mx0)*i/8,(my0+my1)/2,mz-.19),(.08,my1-my0,.18),'acier',col=False)
rail((mx0+.05,my0+1.75,mz),(mx0+.05,my1,mz));rail((mx0+.05,my0+.05,mz),(9.2,my0+.05,mz));rail((12.2,my0+.05,mz),(mx1,my0+.05,mz))
# escalier : 16 marches, monte vers +x, arrive sur le bord gauche
n=16;ri=mz/n;ru=.29;sx=mx0-n*ru;yc=my0+.9;w=1.5
for i in range(n):
  x=sx+ru*(i+.5);z=ri*(i+1);box((x,yc,z-.025),(ru+.03,w,.05),'tole_larmee',.004,col=False)
  COL.append(dict(c=[x,z/2,-yc],s=[ru,z,w],ry=0,k='metal',marche=1))
for s in(-1,1):
  a,b=Vector((sx-.05,yc+s*w/2,0.02)),Vector((mx0,yc+s*w/2,mz-.1));d=b-a;box((a+b)/2,(d.length,.05,.28),'acier',col=False,ry=-math.atan2(d.z,d.x))
  rail(a+Vector((.15,0,.15)),b+Vector((0,0,.12)),1.0)
COL.append(dict(rampe=[[sx-.29,0,-yc],[mx0,mz,-yc]],w=w,k='metal'))
# quai de 0.9 m sur le cote gauche (chute courte)
box((-W/2+2.2,5.5,.45),(4.4,8,.9),'beton_clair',.02,k='beton')
box((-W/2+4.4,5.5,.86),(.06,8,.1),'acier_jaune',col=False)
for i in range(4):box((-W/2+4.4+.16+.3*(3-i),2.2,.9*(i+1)/5/1.0*.5),(.3,1.2,.9*(i+1)/5),'beton_clair',.01,k='beton')
# marquage au sol
for y in(-3.2,2.2):box((-2,y,.003),(22,.1,.004),'peinture_jaune',col=False)
for i in range(9):box((-11+i*1.1,-9.6,.003),(.12,1.6,.004),'peinture_jaune',col=False,rot=.6)
# cadre de la grande vitre
gx,gy=4.6,-4.6
for i in range(4):box((gx+1.56*i,gy,1.16),(.06,.09,2.32),'acier',.006,k='metal')
box((gx+2.34,gy,2.35),(4.74,.09,.06),'acier',.006,k='metal');box((gx+2.34,gy,.03),(4.74,.09,.06),'acier',.006,k='metal')
finish('entrepot')
# ---------------- RUE ET TOIT (immeuble 24 x 15, toit a 33 m)
reset();TW,TD,TZ=24,15,33.0
box((0,-15.5,-.3),(420,8,.6),'asphalte',k='beton');box((0,-9.5,-.225),(420,4,.75),'trottoir',.02,k='beton');box((0,-21.5,-.225),(420,4,.75),'trottoir',.02,k='beton')
box((0,90,-.225),(420,195,.75),'trottoir',k='beton')
box((0,-118.5,-.225),(420,190,.75),'trottoir',k='beton')
for y in(-11.4,-19.6):box((0,y,-.21),(420,.22,.74),'beton_clair',.02,col=False)
for i in range(-40,41):box((i*3.6,-15.5,.004),(1.8,.13,.004),'peinture_blanche',col=False)
for i in range(7):box((5,-18.9+i*1.13,.004),(3.2,.55,.004),'peinture_blanche',col=False)
box((0,0,16.2),(TW-.05,TD-.05,32.4),'',vis=False,k='beton')
box((0,0,TZ-.2),(TW-.02,TD-.02,.4),'gravier',k='beton')
for s in(-1,1):
  box((0,s*(TD/2-.05),TZ+.11),(TW+.3,.55,.22),'zinc',.02,k='metal');box((s*(TW/2-.05),0,TZ+.11),(.55,TD+.3,.22),'zinc',.02,k='metal')
# corniche : colision saillante
for s in(-1,1):
  box((0,s*(TD/2+.15),32.95),(TW+.6,.34,.5),'',vis=False,k='metal');box((s*(TW/2+.15),0,32.95),(.34,TD+.6,.5),'',vis=False,k='metal')
# edicule d'acces, gaines, chemines
box((-7,3.2,TZ+1.3),(4,3.4,2.6),'crepi',.01,k='beton');box((-7,3.2,TZ+2.68),(4.4,3.8,.16),'zinc',.02,k='metal')
box((-7,1.48,TZ+1.05),(1.0,.06,2.1),'porte',.01,col=False);box((-6.62,1.42,TZ+1.05),(.03,.08,.16),'acier',.005,col=False)
for x in(-7.55,-6.45):box((x,1.47,TZ+1.08),(.08,.1,2.2),'acier',.005,col=False)
box((-7,1.47,TZ+2.16),(1.2,.1,.08),'acier',.005,col=False)
for x,y in((7.5,4.6),(9.2,4.6)):
  box((x,y,TZ+.8),(1.0,.8,1.6),'brique',k='beton');box((x,y,TZ+1.65),(1.2,1.0,.12),'beton_clair',.02,col=False)
  for q in(-.22,.22):cyl((x+q,y,TZ+1.7),(x+q,y,TZ+2.15),.12,'terre_cuite',14)
box((1.5,5.2,TZ+.35),(3.2,.55,.5),'zinc',.03,k='metal');box((3.1,3.9,TZ+.35),(.55,3.1,.5),'zinc',.03,k='metal')
cyl((4.8,-1.5,TZ),(4.8,-1.5,TZ+.55),.16,'zinc',16);cyl((4.8,-1.5,TZ+.55),(4.8,-1.5,TZ+.7),.25,'zinc',16);COL.append(dict(c=[4.8,TZ+.35,1.5],s=[.4,.7,.4],ry=0,k='metal'))
cyl((-10.6,5.6,TZ),(-10.6,5.6,TZ+4.2),.03,'acier')
for i in range(6):cyl((-10.6-.5+.05*i,5.6,TZ+3+.2*i),(-10.6+.5-.05*i,5.6,TZ+3+.2*i),.008,'acier',6)
# banne au rez-de-chaussee
o=box((-7.5,-8.35,3.05),(5.4,1.75,.05),'toile',.01,col=False,rx=.32)
COL.append(dict(c=[-7.5,3.05,8.35],s=[5.4,.08,1.75],rx=.32,ry=0,k='tissu'));box((-7.5,-9.17,2.68),(5.4,.02,.28),'toile',col=False)
for x in(-10.1,-4.9):cyl((x,-7.55,2.6),(x,-9.1,2.72),.02,'acier',6)
finish('rue')
