# Structures des nouvelles maps : echafaudage et passerelle (usine), escalier et ponton (falaise), rue de nuit, soute de l'avion
import os,sys,math,random
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'outils_decor.py')).read())
Q=sys.argv[1:]
def fait(n):return not Q or n in Q
def escalier(x0,y,z0,z1,w,m='tole_larmee',ru=.29,pas=.2,sens=1,k='metal',limon='acier',garde=True):
  # monte vers sens*x
  n=max(1,round((z1-z0)/pas));r=(z1-z0)/n
  for i in range(n):
    x=x0+sens*ru*(i+.5);z=z0+r*(i+1);box((x,y,z-.02),(ru+.02,w,.04),m,.004,col=False);COL.append(dict(c=[x,z-.12,-y],s=[ru,.24,w],ry=0,k=k,marche=1))
  x1=x0+sens*ru*n;a0=Vector((x0,y,z0));b0=Vector((x1,y,z1));d=b0-a0
  for s in(-1,1):
    box(((x0+x1)/2,y+s*w/2,(z0+z1)/2-.08),(d.length,.05,.24),limon,col=False,ry=-math.atan2(d.z,d.x))
    if garde:rail(a0+Vector((0,s*w/2,0)),b0+Vector((0,s*w/2,0)),1.0,'acier' if m!='bois_fonce' else 'bois_fonce')
  a=[x0-sens*.3,z0,-y];b=[x1,z1,-y]
  COL.append(dict(rampe=[a,b] if sens>0 else [a,b],w=w,k=k,garde=1));return x1
if fait('usine_plus'):
  reset()
  # passerelle a 3 m le long du mur, avec escalier ; tour d'echafaudage a 5 m
  box((-13.5,4.9,3.0),(13,1.6,.08),'tole_larmee',k='metal')
  for x in(-19.8,-16.6,-13.4,-10.2,-7.2):cyl((x,4.2,0),(x,4.2,3),.05,'acier');cyl((x,5.6,0),(x,5.6,3),.05,'acier');box((x,4.9,2.9),(.1,1.6,.14),'acier',col=False)
  rail((-20,4.12,3.04),(-7.0,4.12,3.04));escalier(-2.0,4.9,0,3.0,1.2,sens=-1,ru=.333)
  for lv in(0,1):
    z=2.2+lv*2.2;box((4.5,-3.6,z),(3.0,1.7,.07),'plancher',k='bois')
    rail((3,-4.45,z),(6,-4.45,z),1.0,'acier')
  for x in(3,6):
    for y in(-4.45,-2.75):cyl((x,y,0),(x,y,5.4),.028,'acier',8)
  for z0 in(0,2.2):
    for y in(-4.45,-2.75):cyl((3,y,z0+.1),(6,y,z0+2.1),.02,'acier',6)
  for i in range(14):cyl((6.06,-3.9,.3+i*.32),(6.06,-3.3,.3+i*.32),.014,'acier',6)
  finish('usine_plus')
if fait('falaise_plus'):
  reset()
  # plongeoirs de bois au sommet, escalier de bois jusqu'au ponton
  for x,l in((-14,9.6),(3.6,10.6)):
    box((x,1.2-l/2,.05),(1.4,l,.09),'plancher',k='bois')
    for s in(-1,1):box((x+s*.5,1.2-l/2,-.08),(.12,l-.4,.18),'bois_fonce',col=False)
    e=1.2-l;cyl((x-.5,e+1.0,-.1),(x-.5,e+3.4,-2.6),.07,'bois_fonce',10);cyl((x+.5,e+1.0,-.1),(x+.5,e+3.4,-2.6),.07,'bois_fonce',10)
  rail((12,.2,0),(30,.2,0),1.0,'bois_fonce');rail((-30,.2,0),(-16,.2,0),1.0,'bois_fonce')
  finish('falaise_plus')
if fait('nuit'):
  reset()
  # rue en z = 0, longue de 90 m, trottoirs, bouches, passage pieton, marches de perron
  box((0,0,-.3),(120,9,.6),'asphalte_mouille',k='beton')
  for s in(-1,1):
    box((0,s*6.6,-.18),(120,4.2,.66),'trottoir_mouille',.03,k='beton');box((0,s*4.56,-.16),(120,.16,.64),'beton_clair',.02,col=False)
  for i in range(-14,15):
    if abs(i*4-6)>5:box((i*4,0,.004),(2,.13,.004),'peinture_blanche',col=False)
  for i in range(8):box((6,-3.7+i*1.06,.004),(3.2,.55,.004),'peinture_blanche',col=False)
  # ruelle perpendiculaire
  box((-26,17,-.3),(7,17,.6),'asphalte_mouille',k='beton')
  finish('nuit')
if fait('soute'):
  reset()
  # soute de l'Antonov : y negatif vers l'arriere
  box((0,2.9,-.05),(3.0,12.2,.1),'tole_larmee',k='metal')
  for x in(-.75,-.25,.25,.75):box((x,2.9,.012),(.05,12.0,.02),'acier',col=False)
  for i in range(18):
    for x in(-1.0,0,1.0):cyl((x,-2.8+i*.68,.004),(x,-2.8+i*.68,.018),.045,'acier_jaune',10)
  for s in(-1,1):
    box((s*1.62,2.9,1.3),(.12,12.2,2.6),'',vis=False,k='metal')
    # banquettes en sangle rouge
    for i in range(9):
      y=-2.2+i*1.15;box((s*1.27,y,.46),(.42,1.05,.025),'toile',.008,col=False);box((s*1.5,y,.82),(.025,1.05,.5),'toile',.008,col=False)
      cyl((s*1.08,y-.5,0),(s*1.08,y-.5,.46),.016,'alu',8);cyl((s*1.08,y+.5,.46),(s*1.08,y-.5,.46),.016,'alu',8)
    box((s*1.3,2.9,.46),(.46,10.4,.1),'',vis=False,k='tissu')
    cyl((s*1.32,-3,2.05),(s*1.32,8.8,2.05),.014,'alu',8)
    for i in range(8):
      y=-2.5+i*1.5;box((s*1.63,y,1.45),(.05,.07,2.2),'alu',.01,col=False)
    for i in range(5):box((s*1.2,-1.6+i*2.2,2.32),(.12,.5,.05),'neon_blanc',.01,col=False)
    cyl((s*1.45,-2.9,2.5),(s*1.45,8.8,2.5),.035,'acier_jaune',8);cyl((s*1.36,-2.9,2.6),(s*1.36,8.8,2.6),.022,'noir',8)
  cyl((-.55,-2.9,2.42),(-.55,8.8,2.42),.008,'alu',6)
  for i in range(7):cyl((-.55,-1.8+i*.42,2.42),(-.5,-1.8+i*.42,2.0),.012,'toile',6)
  box((0,9.0,1.3),(3.3,.1,2.8),'avion_int',k='metal');box((.7,8.94,1.0),(.8,.04,1.9),'alu',.02,col=False)
  box((-1.35,-2.75,1.75),(.1,.16,.36),'acier',.01,col=False);box((-1.35,-2.86,1.84),(.06,.03,.08),'feu_vert',.01,col=False);box((-1.35,-2.86,1.68),(.06,.03,.08),'coin_rouge',.01,col=False)
  finish('soute')
