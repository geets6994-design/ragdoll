# Vrais sons CC0 de freesound.org : telechargement, decoupe en impacts, normalisation
import json,os,subprocess,numpy as np,requests
D=json.load(open('/root/w/fs.json'));I={x[0]:x for v in D.values() for x in v};O='/root/ragdoll/game/assets/sons/'
C={'corps':('614064 346694 673424 417994 675930 685204',8,.9),'chair':('399183 144015 528834',5,.7),'os':('574752 819900 449616 578874 269025 652660',9,.8),
'sang':('739188 344904 453769',4,1.2),'pas':('640531',10,.38),'bois':('506718 537755 674826',6,.7),'bois_casse':('651473 594382 628398 487134',6,1.5),
'verre':('848312 805170 540451 784151',4,2.2),'ceramique':('565642 632337 447699',4,1.8),'metal':('178838 334679 524817 488589 795432',8,1.3),
'carton':('121188 344546 503661',5,.7),'voiture':('329516 340539 592388',5,1.6),'tissu':('593948 702072 872227',5,.7),'frottement':('850705 641383 789038',4,.8),
'plastique':('575538',4,.8),'beton':('616295',2,.8),'voix':('464486 578788 800984 719053 818199',5,1.0),'mort':('554443',1,1.3)}
C2={'tir':('844540 825955',4,1.4),'arme':('854459 652632',4,.9),'balle':('423301 641040',4,.8),'ricochet':('523403 148827 392975',4,.9),'douille':('210102',3,.8),
'coup':('816107 447155 470122',7,.45),'douleur':('588557 387153 442602 610998',9,1.1),'canon':('758072 587887',2,2.4),'trampoline':('563013 540276',4,.7),'para':('596522 382675',2,3.0),'moteur':('818292',1,6.0),'pneu':('637161 271337',2,1.6),'cri':('569083',2,2.4),'batte':('851452',2,.6)}
C3={'plouf':('482953 536740 547521 469608 676380',5,2.4),'clapot':('398039 841834 737233 660252',4,.8),'air_coup':('420668 420670 427979',5,.4),'grave':('826215 825864 882994',3,2.6),'brasse':('438845',5,1.3),'passage':('462862',1,5.5)}
ARG=(__import__('sys').argv+[''])[1]
if ARG=='v2':C=C2
if ARG=='v3':C=C3
A={'vent':('617560',22),'entrepot':('690009',40),'chute':('842984',5)}
SR=44100;cred=[]
S=requests.Session();S.headers['User-Agent']='Mozilla/5.0'
def load(i):
  p=f'/root/w/snd/raw/{i}.ogg'
  if not os.path.exists(p):
    r=S.get(I[i][3].replace('-lq','-hq'),timeout=60);r.raise_for_status();open(p,'wb').write(r.content)
  cred.append((i,I[i][2]))
  return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',p,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,np.float32).copy()
def save(a,n):
  subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','5',O+n+'.ogg'],input=a.astype(np.float32).tobytes(),check=True)
def hits(a,L):
  w=441;e=np.sqrt(np.convolve(a*a,np.ones(w)/w,'same')[::w]);pk=e.max();R=[];i=0
  while i<len(e):
    if e[i]>pk*.22:
      s=max(0,(i-1)*w);j=i+int(.12*100);h=a[s:s+int(L*SR)].copy();R.append(h);i+=int(L*100*.8)
    else:i+=1
  return R
for c,(ids,n,L) in C.items():
  P=[]
  for i in ids.split():
    a=load(i);h=hits(a,L) if len(a)>SR*L*1.6 else [a[np.argmax(abs(a)>abs(a).max()*.05):][:int(L*SR)].copy()]
    P.append(h[:n])
  R=[];k=0
  while len(R)<n and any(len(p)>k for p in P):
    R+=[p[k] for p in P if len(p)>k];k+=1
  for j,h in enumerate(R[:n]):
    h=h/max(1e-6,abs(h).max())*.89;f=min(len(h)//3,int(.12*SR));h[-f:]*=np.linspace(1,0,f);h[:40]*=np.linspace(0,1,40);save(h,f'{c}_{j}')
  print(c,len(R[:n]),[round(len(h)/SR,2) for h in R[:n]])
if ARG=='v3':A={'piscine':('797672',26),'sous_eau':('567347',40),'mer':('621786',48),'pluie':('470483',40),'neon':('871465',20)}
if ARG=='v2':A={'tissu_vent':('701647',13),'avion':('577481',25),'air':('591664',23)}
for c,(i,L) in A.items():
  a=load(i)[:L*SR];x=int(1.0*SR);b=a[:-x].copy();t=np.linspace(0,1,x);b[:x]=b[:x]*np.sqrt(t)+a[-x:]*np.sqrt(1-t);save(b/abs(b).max()*.8,c);print(c,len(b)/SR)
open('/root/ragdoll/SONS.md','a' if ARG else 'w').write('' if 0 else '# Sons (freesound.org, licence CC0)\n\n'+'\n'.join(f'- {t} : https://freesound.org/s/{i}/' for i,t in cred)+'\n')
