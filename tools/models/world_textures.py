# Fabrique assets/world. Usage, depuis la racine du dépôt : python3 tools/models/world_textures.py
import numpy as np
from PIL import Image
n=512; rng=np.random.default_rng(4)
# trois bruits qui se répètent sans bord : large, moyen, fin
def fbm(f0,oct):
    fx=np.fft.fftfreq(n)*n; r=np.hypot(*np.meshgrid(fx,fx)); r[0,0]=1
    a=np.where((r>=f0)&(r<=f0*2**oct),r**-1.6,0)
    v=np.fft.ifft2(a*np.exp(2j*np.pi*rng.random((n,n)))).real
    v=(v-v.mean())/v.std(); return np.clip(.5+v*.2,0,1)
ch=[fbm(3,3),fbm(8,3),fbm(24,3)]
Image.fromarray((np.stack(ch,-1)*255).astype('uint8')).save('assets/world/noise.png')
# relief de l'eau : somme de vagues périodiques
y,x=np.mgrid[0:n,0:n]/n*2*np.pi; h=np.zeros((n,n))
for _ in range(60):
    k=rng.uniform(3,30); a=rng.normal(.6,.5); i,j=round(k*np.cos(a)),round(k*np.sin(a))
    if (i,j)==(0,0): continue
    p=rng.random()*6.28; s=np.sin(i*x+j*y+p+.8*np.sin(2*x-3*y+p)); h+=(1-np.abs(s))*k**-1.05
dx=np.roll(h,-1,1)-np.roll(h,1,1); dy=np.roll(h,-1,0)-np.roll(h,1,0)
s=.33/np.std(dx); nrm=np.stack([-dx*s,dy*s,np.ones_like(h)],-1); nrm/=np.linalg.norm(nrm,axis=-1,keepdims=True)
Image.fromarray(((nrm*.5+.5)*255).astype('uint8')).save('assets/world/water_normal.png')
# bouffée de fumée : un disque aux bords rongés, éclairé par le haut
import os; os.makedirs('assets/effects',exist_ok=True)
m=128; rng=np.random.default_rng(9); y,x=np.mgrid[0:m,0:m]/(m-1)*2-1
dome=np.zeros((m,m)); light=np.zeros((m,m))
for i in range(26):
    a=i*2.4; d=.5*np.sqrt(i/26); r=rng.uniform(.26,.4); u,v=(x-d*np.cos(a))/r,(y-d*np.sin(a))/r
    z=np.sqrt(np.clip(1-u*u-v*v,0,1)); up=z*r+rng.uniform(0,.12)*(z>0); top=up>dome
    light=np.where(top,.74+.26*np.clip(-.7*v+.5*z,-.4,1),light); dome=np.maximum(dome,up)
alpha=np.clip(dome/.34,0,1)**1.2*np.clip((1-np.hypot(x,y))/.3,0,1)
grey=np.where(alpha>0,light,.9)
Image.fromarray((np.stack([grey,grey,grey,alpha],-1)*255).clip(0,255).astype('uint8')).save('assets/effects/puff.png')
