# repaints her texture in 3D: every spot votes for the material it is (skin, hair, red, white, denim, cuff), the votes are
# smoothed across the surface so edges come out clean, painted-on shadows go, drawn lines that belong there stay
import numpy as np, cv2, time
from scipy.spatial import cKDTree
from PIL import Image
t0=time.time(); say=lambda *a: print(round(time.time()-t0),*a,flush=True)
M=np.load('/tmp/look/maps.npz'); bn=M['bn']; ok=bn>=0
SRC='/home/claude/saved/players/alley_v12/alley_0.png'; OUT='/home/claude/waifu-bowling/characters/alley_0.png'
im=np.asarray(Image.open(SRC).convert('RGB')); mm=1.69/0.019*1000
pos=(M['pos'][ok]*mm).astype(np.float32); nor=M['nor'][ok]; bone=bn[ok]; c=im[ok].astype(np.float32); del M
names=[x.replace('mixamorig_','') for x in open('/tmp/look/bones.txt').read().split('\n')]
has=lambda *k: np.isin(bone,[i for i,n in enumerate(names) if any(q in n for q in k)])
SK,HA,RE,WH,DE,CU=range(6)
tones=[(SK,(254,221,199)),(SK,(242,179,157)),(SK,(255,236,222)),(HA,(254,209,128)),(HA,(240,178,108)),(HA,(255,235,170)),(HA,(200,130,97)),(HA,(165,87,57)),(RE,(177,30,31)),(RE,(142,11,12)),(RE,(117,8,8)),(RE,(205,70,70)),(RE,(224,122,120)),(RE,(214,92,94)),(WH,(253,244,248)),(WH,(221,204,212)),(DE,(37,74,128)),(DE,(22,50,98)),(CU,(126,149,183)),(CU,(76,105,147)),(-1,(8,13,42)),(-1,(59,7,8)),(-1,(30,15,20))]
lab=lambda a: cv2.cvtColor((np.asarray(a,np.float32)/255).reshape(-1,1,3),cv2.COLOR_RGB2LAB)[:,0]
TL=lab([t[1] for t in tones]); TC=np.array([t[0] for t in tones]); TV=np.array([t[1] for t in tones],np.float32)
ti=np.empty(len(c),np.uint8)
for i in range(0,len(c),2000000):
    L=lab(c[i:i+2000000]); ti[i:i+2000000]=(((L[:,None]-TL[None])**2)*np.array([.6,1,1])).sum(2).argmin(1)
cl=TC[ti].astype(np.int8); say('classified',np.bincount(cl+1))
hairb=(bone>=6)&(bone<=29); head=bone==names.index('Head'); neck=bone==names.index('Neck'); foot=has('Foot','Toe'); hand=has('Hand'); leg=has('UpLeg')|(has('Leg')); arm=has('Arm')
front=nor[:,2]>.1
hp=pos[head]; hy=pos[:,1]; y0=hp[:,1].min(); 
# hair bones carry only hair and ribbon; pale smears there are painted glare
bad=hairb&np.isin(cl,[SK,WH,DE,CU]); cl[bad]=HA
# on the head, white away from the eyes is glare on the hair or a tuft tip
face=head&(pos[:,2]>10)&(cl==SK)&(hy<y0+150)
box=head&(pos[:,2]>40)&(hy<y0+165)
wh=box&(cl==WH); eyes=np.zeros(len(c),bool)
for sg in (-1,1):
    W=pos[wh&(pos[:,0]*sg>8)]; e=np.median(W,0); lo,hi=np.percentile(W,[4,96],0); say('eye',sg,len(W),e.round(),lo.round(),hi.round())
    m=(lo+hi)/2; rx=(hi[0]-lo[0])/2+11; ry=(hi[1]-lo[1])/2+13; eyes|=box&(((pos[:,0]-m[0])/rx)**2+((pos[:,1]-m[1])/ry)**2<1)
say('head',pos[head].min(0).round(),pos[head].max(0).round())
line_=box&(cl!=HA)&~eyes&(hy<y0+148)      # mouth, nose, blush
cl[head&np.isin(cl,[WH,DE,CU])&~eyes]=HA
cl[head&(pos[:,2]<-35)&(cl==SK)]=HA; cl[neck&(cl==HA)&(pos[:,2]>-30)]=SK; cl[has('Bone_012','Bone_013','Spine','Shoulder')&(cl==HA)&(pos[:,2]>0)&(np.abs(pos[:,0])>42)]=-1
gold=(neck|has('Spine'))&(cl==HA)&(pos[:,2]>0)&(np.abs(pos[:,0])<=42); cl[gold]=SK
nk=pos[neck]; say('neck',nk.min(0).round(),nk.max(0).round())
pend=has('Spine','Neck')&(pos[:,2]>0)&(np.abs(pos[:,0])<16)&(hy>1200)&np.isin(cl,[WH,CU,DE]); say('gold',gold.sum()); say('pendant',pend.sum(),np.median(pos[pend],0).round() if pend.any() else '')
hip=has('Hips','UpLeg')&(cl==WH)&~((np.abs(pos[:,0])<22)&(pos[:,2]>0)); say('white on shorts',hip.sum()); cl[hip]=DE
cl[leg&~foot&np.isin(cl,[HA])]=SK; ua=np.isin(bone,[names.index('LeftArm'),names.index('RightArm')]); slv=np.percentile(np.abs(pos[ua&(cl==RE)][:,0]),98); say('sleeve to',slv)
cl[ua&np.isin(cl,[HA,SK])&(nor[:,1]>.45)&(np.abs(pos[:,0])<slv-25)]=RE; cl[arm&(cl==HA)]=SK
frozen=foot|eyes|face|gold|line_      # drawn features that are already right
# ---- votes in little surface cells
cell=np.floor(pos/2.0).astype(np.int64)-np.floor(pos.min(0)/2.0).astype(np.int64)
octa=(nor[:,0]>0)*1+(nor[:,1]>0)*2+(nor[:,2]>0)*4
key=((cell[:,0]*4096+cell[:,1])*4096+cell[:,2])*8+octa
u,inv=np.unique(key,return_inverse=True); n=len(u); cnt=np.bincount(inv,minlength=n).astype(np.float32); say('cells',n)
cp=np.stack([np.bincount(inv,pos[:,k],n)/cnt for k in range(3)],1); cn=np.stack([np.bincount(inv,nor[:,k],n)/cnt for k in range(3)],1)
v=np.stack([np.bincount(inv,cl==k,n) for k in range(6)],1).astype(np.float32); 
F=np.concatenate([cp,cn*7],1).astype(np.float32); T=cKDTree(F)
d,q=T.query(F,k=40,workers=-1); w=np.exp(-(d/3.6)**2/2)
p=np.einsum('ij,ijk->ik',w,v[q]); p/=np.maximum(p.sum(1,keepdims=True),1e-6); say('smoothed')
# pale scuffs on the shorts are not the turned-up cuff: that needs a good patch of its own colour around it
ci=np.flatnonzero(p.argmax(1)==CU); dd,qq=T.query(F[ci],k=260,workers=-1); fr=(np.exp(-(dd/11)**2/2)*(v[qq][...,CU]/np.maximum(v[qq].sum(2),1))).sum(1)/np.exp(-(dd/11)**2/2).sum(1)
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as ccomp
pp=cKDTree(cp[ci]).query_pairs(4.0,output_type='ndarray'); nc,lb=ccomp(coo_matrix((np.ones(len(pp)),(pp[:,0],pp[:,1])),shape=(len(ci),len(ci))),directed=False); sz=np.bincount(lb); say('cuff pieces',np.sort(sz)[::-1][:8])
sc=ci[(fr<.45)|(sz[lb]<2500)]; SC=cp[sc]; say('scuff cells',len(sc)); p[sc,DE]+=p[sc,CU]; p[sc,CU]=0
# islands: a small patch cut off from the rest of its material was painted over by mistake (buttons, pocket trim and brows are meant)
top=p.argmax(1); fz=np.bincount(inv,frozen,n)/cnt>.2; hc=np.bincount(inv,head,n)/cnt>.5; sp=np.bincount(inv,has('Spine'),n)/cnt>.5
brow=np.zeros(n,bool)
for kx in range(6):
    ix=np.flatnonzero((top==kx)&~fz)
    if not len(ix): continue
    pp=cKDTree(cp[ix]).query_pairs(3.6,output_type='ndarray'); nc,lb=ccomp(coo_matrix((np.ones(len(pp),np.float32),(pp[:,0],pp[:,1])),shape=(len(ix),len(ix))),directed=False); sz=np.bincount(lb)[lb]
    isl=ix[sz<(350 if kx in (HA,SK) else 90)]
    if kx==HA:
        bm=hc[isl]&False; brow[isl[bm]]=1; isl=isl[~bm]
    if kx==RE: isl=isl[~sp[isl]]
    if kx==WH: isl=isl[~((np.abs(cp[isl,0])<22)&(cp[isl,1]<1100))]
    say('islands',kx,len(isl)); 
    if not len(isl): continue
    iset=np.zeros(n,bool); iset[isl]=1; dd,qq=T.query(F[isl],k=300,workers=-1); ww=np.exp(-(dd/12)**2/2)*~iset[qq]; big=np.einsum('ij,ijk->ik',ww,v[qq]); big[:,kx]=0; p[isl]=0; p[isl,big.argmax(1)]=1
frozen|=brow[inv]
# specks and slivers: a material needs some of its own kind around it, or the neighbours take over
top=p.argmax(1); near=np.flatnonzero((np.sort(p,1)[:,-1]<.9)&((top!=WH)|((np.abs(cp[:,0])<105)&(cp[:,1]>nk[:,1].min()-45)&(cp[:,1]<nk[:,1].max()+10)))); fz=np.bincount(inv,frozen,n)/cnt>.2; zone=(np.abs(cp[:,0])<76)&(cp[:,1]>nk[:,1].min()-45)&(cp[:,1]<nk[:,1].max()+12); hz=hc&(cp[:,2]>0)
near=np.union1d(near,np.flatnonzero((zone&np.isin(top,[HA,WH]))|(hz&np.isin(top,[HA,SK])))); near=near[~fz[near]]
for i in range(0,len(near),60000):
    k=near[i:i+60000]; dd,qq=T.query(F[k],k=220,workers=-1); ww=np.exp(-(dd/9)**2/2); big=np.einsum('ij,ijk->ik',ww,v[qq]); big/=np.maximum(big.sum(1,keepdims=True),1e-6)
    lone=big[np.arange(len(k)),top[k]]<np.where(hz[k],.42,.3); lone|=zone[k]&(top[k]!=RE)&(big[:,RE]>.36)&(big[:,SK]<.2); big[np.arange(len(k)),top[k]]=0; new=big.argmax(1); kk=k[lone]; nn=new[lone]; p[kk]*=.0; p[kk,nn]=1
say('specks settled')
P=p[inv].copy(); s=np.sort(p,1); mixed=np.flatnonzero((s[:,-1]<.985)[inv]); say('edge texels',len(mixed))
for i in range(0,len(mixed),1000000):
    k=mixed[i:i+1000000]; dd,qq=T.query(np.concatenate([pos[k],nor[k]*7],1),k=8,workers=-1); ww=np.exp(-(dd/1.7)**2/2)+1e-9; ww/=ww.sum(1,keepdims=True); P[k]=np.einsum('ij,ijk->ik',ww,p[qq])
say('edges done')
import gc; del v,F,T,d,q,w,dd,qq,ww,p,s,u,inv,key,cell,octa,mixed,big; gc.collect()
a=P.argmax(1).astype(np.uint8); pa=P.max(1); np.put_along_axis(P,a[:,None].astype(np.int64),-1,1); b=P.argmax(1).astype(np.uint8); pb=P.max(1); del P; gc.collect(); say('picked'); gap=pa-pb
base=np.array([(255,204,176),(255,197,106),(194,32,40),(253,249,253),(40,78,134),(132,156,192)],np.float32)
# what was drawn there, next to the tone it was drawn on: 1 = plain paint, less = a line
tone=TV[ti]; lum=np.array([.3,.59,.11],np.float32); inkpix=TC[ti]<0
own=np.where(inkpix|(TC[ti]!=a),(c@lum)/(base[a]@lum),(c@lum)/(tone@lum)); own=np.clip(own,.12,1.06)
keep=np.zeros(len(c),np.float32)
keep[a==RE]=.85; keep[a==WH]=.8; keep[a==DE]=1; keep[a==CU]=.9; keep[a==HA]=.55; keep[(a==SK)&hand]=.8; keep[(a==SK)&(neck|has('Spine'))]=1
keep*=np.clip((gap-.35)/.4,0,1)      # near an edge the old ragged ink goes
far=cKDTree(SC).query(pos,distance_upper_bound=7,workers=-1)[0]; keep[(a==DE)&np.isfinite(far)]=0
det=1+(own-1)*keep[:,None][:,0]
out=base[a]*det[:,None]
# hair keeps a softer version of its painted bands, except the fishbone on the back of the head
band=(a==HA)&(ti==4); soft=np.where(head|neck,.0,.38)
out[band]=out[band]*(1-soft[band,None])+np.array([246,188,112],np.float32)*soft[band,None]
# denim keeps its own two blues
dk=(a==DE)&(ti==15); out[dk]*=.86
ck=(a==CU)&(ti==17); out[ck]*=.88
# skin: a touch of pink on knees and elbows
ks=a==SK
for sd in ('Left','Right'):
    for up,lo,r,s_,z in ((sd+'UpLeg',sd+'Leg',45,.0,1),(sd+'Arm',sd+'ForeArm',26,.28,-1)):
        U=pos[(bone==names.index(up))&ks]; L=pos[(bone==names.index(lo))&ks]
        if len(U)<100 or len(L)<100: continue
        ax=1 if up.endswith('UpLeg') else 0; e=(np.percentile(U[:,ax],1 if ax==1 or sd=='Right' else 99)+np.percentile(L[:,ax],99 if ax==1 or sd=='Right' else 1))/2
        near=np.abs(L[:,ax]-e)<20; ce=L[near].mean(0); g=np.exp(-((pos-ce)**2).sum(1)/(2*(r*1.0)**2))*np.clip(nor[:,2]*z*1.2,0,1)*s_*ks*(leg|arm); out=out*(1-g[:,None])+np.array([250,176,160],np.float32)*g[:,None]; out=out.astype(np.float32)
# one clean ink line where two materials meet (none between red and white, that is a print)
pr=np.minimum(a,b).astype(np.int16)*10+np.maximum(a,b); inked=np.isin(pr,[DE*10+CU,SK*10+HA])
line=np.clip(1-(gap-.07)/.07,0,1)*inked*(pb>.2); dark=np.minimum(base[a],base[b])*np.array([.34,.26,.32],np.float32)
sk_h=(pr==SK*10+HA); dark[sk_h]=(150,84,52)
out=out*(1-line[:,None])+dark*line[:,None]
aa=np.clip(gap/.1,0,1)*.5+.5; plain=~inked; out[plain]=out[plain]*aa[plain,None]+base[b][plain]*(1-aa[plain,None])
out[frozen]=c[frozen]; fs=frozen&(cl==SK)&~foot; fw=(np.clip((pos[fs][:,2]-10)/45,0,1)*np.clip((y0+150-hy[fs])/10,0,1)*(head[fs])+(~head[fs]))[:,None]; out0=base[SK]*np.where(TC[ti[fs]]==SK,1.0,own[fs])[:,None]
out[fs]=c[fs]*(base[SK]/np.array([254,221,199],np.float32))*fw+out0*(1-fw)
out[pend]=np.array([250,186,70],np.float32)*np.clip((c[pend]@lum)/235,.3,1.05)[:,None]
# mask for the shader: face, hair, skin
res=im.copy(); res[ok]=out.clip(0,255).astype(np.uint8)
mk=np.zeros_like(im); mk[ok]=(np.stack([head*np.clip((pos[:,2]+5)/45,0,1)*((cl==SK)|eyes),(a==HA)&~frozen,(a==SK)|fs],1)*255).astype(np.uint8)
np.save('/tmp/look/res.npy',res); np.save('/tmp/look/mk.npy',mk); np.save('/tmp/look/ok.npy',ok); g=pos[gold]; say('gold at',np.percentile(g,[5,25,50,75,95],0).round(1).tolist())
import os; os.execv('/usr/bin/env',['env','python3','-I','/home/claude/saved/alley_paint/spread.py'])
