"""Dessine la bouffée de fumée partagée par les cheminées, les tirs et les naufrages.
Aucune image extérieure. NumPy, SciPy, Pillow."""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
from PIL import Image

ROOT=Path(__file__).resolve().parents[2]
def sat(x):return np.clip(x,0,1)
def smooth(a,b,x):
    t=sat((x-a)/(b-a))
    return t*t*(3-2*t)
def field(rng,y,x,ny,nx=None):
    nx=ny if nx is None else nx
    return map_coordinates(rng.random((ny,nx),dtype=np.float32),[y*ny,x*nx],
                           order=3,mode="grid-wrap").astype(np.float32)
def fbm(rng,y,x,scales,weights):
    return sum(field(rng,y,x,*s)*w if isinstance(s,tuple) else field(rng,y,x,s)*w
               for s,w in zip(scales,weights))/sum(weights)
def packed(a):return np.uint8(sat(a)*255+.5)

def generate_puff(root=ROOT):
    root=Path(root);n=512
    rng=np.random.default_rng(8894)
    y,x=np.mgrid[:n,:n].astype(np.float32)/(n-1)*2-1
    u=(x+1)*.5;v=(y+1)*.5
    broad=fbm(rng,v,u,[7,15,34,71],[.43,.30,.18,.09])-.5
    fine=fbm(rng,v,u,[40,90,190],[.46,.34,.2])-.5
    # Combine irregular, overlapping billows into one translucent smoke cloud.
    volume=np.zeros_like(x)
    for i in range(62):
        theta=i*2.399963+rng.uniform(-.4,.4)
        d=.53*np.sqrt(i/61)
        radius=rng.uniform(.10,.30)*(1.12-.25*d)
        cx=d*np.cos(theta)+rng.uniform(-.04,.04)
        cy=d*np.sin(theta)+rng.uniform(-.04,.04)
        dx=(x-cx+broad*.085)/radius
        dy=(y-cy+fine*.045)/(radius*rng.uniform(.85,1.14))
        q=dx*dx+dy*dy
        # A soft density distribution, unlike a hard sphere silhouette.
        lobe=np.exp(-q*2.1)*rng.uniform(.44,1.05)
        volume+=lobe
    volume=sat(volume*.77)
    radial=np.sqrt(x*x+y*y)
    edge=1-smooth(.73,.98,radial+broad*.10)
    alpha=sat((1-np.exp(-volume*3.1))*(.90+.35*broad+.16*fine))*edge
    alpha*=smooth(.018,.11,volume)
    height=gaussian_filter(volume+.13*broad+.035*fine,1.25)
    dx=np.gradient(height,axis=1)*9;dy=np.gradient(height,axis=0)*9
    norm=np.sqrt(1+dx*dx+dy*dy)
    lit=sat((.82-dx*.29-dy*.48)/norm)
    gray=sat(.61+.30*lit+.08*broad-.10*volume)
    # RGB is neutral outside the alpha cloud, preventing dark mip halos.
    gray=np.where(alpha>.002,gray,.78)
    out=root/"assets/effects";out.mkdir(parents=True,exist_ok=True)
    Image.fromarray(packed(np.stack((gray,gray,gray,alpha),axis=-1)),"RGBA").save(out/"puff.png",optimize=True)
    print("Smoke: 512 x 512 RGBA")

if __name__=="__main__":
    generate_puff()
