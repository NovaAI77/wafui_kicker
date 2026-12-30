# every texel of her texture -> where it sits on her body, which way it faces, and which bone owns it
import numpy as np, numba as nb
from PIL import Image
Image.MAX_IMAGE_PIXELS=None
b=open('/tmp/look/mesh.bin','rb').read(); nv,ni,per=np.frombuffer(b,np.int32,3); o=12
def take(t,n,s):
    global o; a=np.frombuffer(b,t,n,o).reshape(s); o+=a.nbytes; return a
P=take(np.float32,nv*3,(-1,3)); N=take(np.float32,nv*3,(-1,3)); UV=take(np.float32,nv*2,(-1,2)); I=take(np.int32,ni,(-1,3)); B=take(np.int32,nv*per,(-1,per)); W=take(np.float32,nv*per,(-1,per))
bones=open('/tmp/look/bones.txt').read().split('\n')
print(nv,ni,per,P.min(0),P.max(0),UV.min(0),UV.max(0))
S=4096
@nb.njit
def ras(P,N,UV,I,own,S):
    pos=np.zeros((S,S,3),np.float32); nor=np.zeros((S,S,3),np.float32); bn=np.full((S,S),-1,np.int16)
    for t in range(len(I)):
        i,j,k=I[t]
        ax,ay=UV[i,0]*S-.5,UV[i,1]*S-.5; bx,by=UV[j,0]*S-.5,UV[j,1]*S-.5; cx,cy=UV[k,0]*S-.5,UV[k,1]*S-.5
        d=(by-cy)*(ax-cx)+(cx-bx)*(ay-cy)
        if abs(d)<1e-9: continue
        pad=1.0
        for y in range(max(int(min(ay,by,cy)-pad),0),min(int(max(ay,by,cy)+pad)+2,S)):
            for x in range(max(int(min(ax,bx,cx)-pad),0),min(int(max(ax,bx,cx)+pad)+2,S)):
                l=((by-cy)*(x-cx)+(cx-bx)*(y-cy))/d; m=((cy-ay)*(x-cx)+(ax-cx)*(y-cy))/d; n=1-l-m
                inside=l>=-1e-4 and m>=-1e-4 and n>=-1e-4
                if inside or (bn[y,x]<0 and min(l,m,n)>-0.12):
                    for q in range(3):
                        pos[y,x,q]=l*P[i,q]+m*P[j,q]+n*P[k,q]; nor[y,x,q]=l*N[i,q]+m*N[j,q]+n*N[k,q]
                    bn[y,x]=own[i] if l>=m and l>=n else (own[j] if m>=n else own[k])
    return pos,nor,bn
own=B[np.arange(nv),W.argmax(1)].astype(np.int16)
uv=UV.copy(); uv=np.where((uv<0)|(uv>1),uv%1.0,uv).astype(np.float32)
pos,nor,bn=ras(P,N,uv,I,own,S)
nor/=np.maximum(np.linalg.norm(nor,axis=2,keepdims=True),1e-6)
print('covered',(bn>=0).mean()); np.savez('/tmp/look/maps.npz',pos=pos,nor=nor,bn=bn)
im=np.asarray(Image.open('/home/claude/waifu-bowling/characters/alley_0.png').convert('RGB'))
# main tones
v=im[bn>=0]; r=v[np.random.default_rng(0).integers(0,len(v),60000)].astype(np.float32)
import cv2
_,l,c=cv2.kmeans(r,18,None,(3,60,.5),3,cv2.KMEANS_PP_CENTERS); n=np.bincount(l[:,0]); 
for k in np.argsort(-n): print(c[k].round().astype(int),round(n[k]/len(r)*100,1))
for i,x in enumerate(bones): print(i,x,end='; ')
