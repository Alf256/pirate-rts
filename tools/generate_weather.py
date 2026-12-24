"""Generate original storm data and the shared particle smoke sprite.
Periodic 1024px RGBA weather data: R cloud density, G turbulent detail,
B wind-driven rain, A branching lightning filament.
The 512px smoke sprite has straight alpha and transparent borders.
No external textures are read. NumPy, SciPy, Pillow.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
from PIL import Image, ImageDraw

ROOT=Path(__file__).resolve().parents[1]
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

def generate_storm(root=ROOT):
    root=Path(root)
    n=1024
    rng=np.random.default_rng(2659)
    y,x=np.mgrid[:n,:n].astype(np.float32)/n
    warp_x=fbm(rng,y,x,[4,9,21],[.5,.32,.18])-.5
    warp_y=fbm(rng,y,x,[5,12,25],[.52,.3,.18])-.5
    xx=(x+warp_x*.23)%1
    yy=(y+warp_y*.23)%1
    # Large cloud convective cells, smaller billows and entrained wisps.
    mass=fbm(rng,yy,xx,[5,11,23,49,105],[.38,.26,.18,.12,.06])
    billows=fbm(rng,yy,xx,[16,32,63,131,257],[.33,.27,.19,.13,.08])
    fine=fbm(rng,y,x,[42,89,181,360],[.42,.3,.19,.09])
    density=smooth(.19,.81,mass*.78+billows*.22)
    density=sat(density*.84+.12*billows+.04*fine)
    turbulence=sat(.49+1.6*(billows-.5)+.52*(fine-.5))
    # Rain streaks are tapered, staggered and wrap at every edge. Vertical
    # streaks are sheared/advected by the shader; the texture itself tiles.
    rain=np.zeros((n,n),np.float32)
    for _ in range(3300):
        cx,cy=rng.integers(0,n,2)
        length=rng.uniform(8,38)
        width=rng.uniform(.42,1.05)
        size=int(length)+2
        yy0,xx0=np.mgrid[-size:size+1,-2:3].astype(np.float32)
        along=yy0/length
        cover=(1-smooth(.15,1,np.abs(along)))*np.exp(-(xx0/width)**2*1.6)
        cover*=rng.uniform(.32,.95)
        xi=(np.arange(cx-2,cx+3)%n)[None,:]
        yi=(np.arange(cy-size,cy+size+1)%n)[:,None]
        rain[yi,xi]=np.maximum(rain[yi,xi],cover)
    rain=gaussian_filter(rain,.45,mode="wrap")
    # Rare cloud-to-cloud glows: three narrow zigzags with forks. A periodic
    # canvas with copies at offsets makes the filaments seamless.
    lightning_img=Image.new("L",(n*3,n*3),0)
    draw=ImageDraw.Draw(lightning_img)
    for _ in range(6):
        x0,y0=rng.uniform(.05,.95,2)*n
        pts=[(x0,y0)]
        direction=rng.uniform(0,2*np.pi)
        for k in range(rng.integers(8,15)):
            direction+=rng.uniform(-.75,.75)
            step=rng.uniform(12,40)
            p=pts[-1];pts.append((p[0]+np.cos(direction)*step,p[1]+np.sin(direction)*step))
        branches=[(pts,2,235)]
        for idx in rng.choice(np.arange(2,len(pts)-1),size=3,replace=False):
            start=pts[idx]; fork=[start]
            theta=direction+rng.choice([-1,1])*rng.uniform(.8,2.1)
            for _ in range(rng.integers(3,7)):
                theta+=rng.uniform(-.5,.5)
                p=fork[-1];length=rng.uniform(7,22)
                fork.append((p[0]+np.cos(theta)*length,p[1]+np.sin(theta)*length))
            branches.append((fork,1,145))
        for branch,width,intensity in branches:
            for j in range(3):
                for i in range(3):
                    draw.line([(a+i*n,b+j*n) for a,b in branch],fill=intensity,width=width)
    lightning=np.asarray(lightning_img,dtype=np.float32)[n:2*n,n:2*n]/255
    lightning=sat(lightning*.72+gaussian_filter(lightning,2.5,mode="wrap")*2.7)
    out=root/"assets/world";out.mkdir(parents=True,exist_ok=True)
    Image.fromarray(packed(np.stack((density,turbulence,rain,lightning),axis=-1)),"RGBA").save(out/"storm_weather.webp",lossless=True,method=6,exact=True)
    print("Storm: 1024 x 1024 RGBA")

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
    generate_storm()
    generate_puff()
