# Fracture ouverte : eclat d'os irregulier et chair dechiree (effet de film, couleurs par sommet)
import bpy,math,random
from mathutils import Vector,noise
bpy.ops.wm.read_factory_settings(use_empty=True);random.seed(3)
def mk(name,V,F,C):
  m=bpy.data.meshes.new(name);m.from_pydata(V,[],F);m.update();a=m.color_attributes.new('Color','BYTE_COLOR','CORNER')
  for p in m.polygons:
    p.use_smooth=True
    for li in p.loop_indices:a.data[li].color=C[m.loops[li].vertex_index]
  mt=bpy.data.materials.new(name);m.materials.append(mt);o=bpy.data.objects.new(name,m);bpy.context.scene.collection.objects.link(o);return o
# eclat : tube qui se termine en biseau dentele, axe +Z
V=[];F=[];C=[];S=18;H=16
for h in range(H):
  t=h/(H-1)
  for i in range(S):
    a=i/S*math.tau;bis=.018*math.cos(a-.6)+.010*math.sin(3*a)+.007*math.sin(7*a+1)
    z=-.03+t*(.085+bis);r=.0125*(1+.12*noise.noise(Vector((math.cos(a)*2,math.sin(a)*2,t*4))))*(1-.10*t)
    V.append((r*math.cos(a),r*math.sin(a),z));b=max(0,1-max(0,z)/.045);n=noise.noise(Vector((math.cos(a)*3,math.sin(a)*3,z*90)));b=min(1,max(0,b*1.05+n*.5))
    C.append((.80*(1-b)+.22*b,.70*(1-b)+.012*b,.55*(1-b)+.01*b,1))
base=len(V)
for i in range(S):
  a=i/S*math.tau;x=V[(H-1)*S+i];V.append((x[0]*.55,x[1]*.55,x[2]-.012));C.append((.25,.015,.012,1))
V.append((0,0,.03));C.append((.12,.005,.005,1))
for h in range(H-1):
  for i in range(S):j=(i+1)%S;F.append((h*S+i,h*S+j,(h+1)*S+j,(h+1)*S+i))
for i in range(S):
  j=(i+1)%S;F.append(((H-1)*S+i,(H-1)*S+j,base+j,base+i));F.append((base+i,base+j,base+S))
A=mk('os',V,F,C)
V=[];F=[];C=[];R=26;K=6
for k in range(K):
  t=k/(K-1)
  for i in range(R):
    a=i/R*math.tau;q=noise.noise(Vector((math.cos(a)*2.2,math.sin(a)*2.2,t*2)));r=.012+t*(.026+.013*q);z=.007*math.sin(t*math.pi)*(1+q)+.002-.006*t
    V.append((r*math.cos(a)*1.25,r*math.sin(a),z));d=.75+.5*q;C.append((.34*d,.018*d,.014*d,1))
for k in range(K-1):
  for i in range(R):j=(i+1)%R;F.append((k*R+i,(k+1)*R+i,(k+1)*R+j,k*R+j))
B=mk('chair',V,F,C)
for o in(A,B):o.select_set(True)
bpy.ops.export_scene.gltf(filepath='../game/assets/os_casse.glb',export_format='GLB',use_selection=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True)
print('OS OK')
