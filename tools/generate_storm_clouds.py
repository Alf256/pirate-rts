"""Original, deterministic storm graphics (NumPy, SciPy, Pillow).

Offline rendering of two participating cloud volumes: a top-down column
integration with directional extinction. The result is a packed *linear data*
texture, RG = optical opacity / luminance of the main cloud bank, BA = optical
opacity / luminance of a second bank. No external assets. Four independent
branching lightning masks occupy RGBA channels of the second texture.
Run from anywhere: python3 tools/generate_storm_clouds.py
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates, shift
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SIZE = 768
DEPTH = 46

def sat(a):
    return np.clip(a, 0, 1)

def smooth(a, b, x):
    t = sat((x-a)/(b-a))
    return t*t*(3-2*t)

def cloud_volume(seed, secondary=False):
    rng = np.random.default_rng(seed)
    n, nz = SIZE, DEPTH
    x = np.linspace(-1, 1, n, dtype=np.float32)[None, None, :]
    y = np.linspace(-1, 1, n, dtype=np.float32)[None, :, None]
    z = np.linspace(-.15, 1.05, nz, dtype=np.float32)[:, None, None]
    # Groups are laid out along an irregular, wind-stretched front, not a circle.
    # (x, y, horizontal radii, vertical radius, altitude)
    if secondary:
        groups = [(-.53,.08,.23,.22,.35,.30),(-.28,.19,.27,.25,.40,.34),
                  (.02,.32,.26,.23,.32,.28),(.28,.28,.25,.18,.27,.25),
                  (.49,.12,.19,.16,.25,.23),(.22,-.28,.28,.20,.32,.32),
                  (.43,-.44,.17,.14,.26,.25),(-.39,-.45,.15,.13,.25,.30)]
    else:
        groups = [(-.52,-.22,.25,.21,.37,.44),(-.31,-.34,.27,.25,.48,.46),
                  (-.03,-.21,.31,.29,.49,.48),(.26,-.04,.28,.29,.47,.45),
                  (.43,.19,.24,.25,.39,.39),(.19,.42,.28,.23,.38,.38),
                  (-.14,.28,.26,.25,.40,.42),(-.45,.13,.22,.18,.33,.32)]
    field = np.zeros((nz,n,n),np.float32)
    # Large lobes carry small cauliflower-shaped turrets, recessed pockets and
    # wisps. Form union by maximum (avoids over-dark summed blobs).
    for cx,cy,rx,ry,rz,cz in groups:
        lobes=[(cx,cy,rx,ry,rz,cz)]
        for _ in range(13):
            a=rng.uniform(0,2*np.pi); r=np.sqrt(rng.random())*.95
            sx=cx+np.cos(a)*rx*r; sy=cy+np.sin(a)*ry*r
            rr=rng.uniform(.25,.57)
            lobes.append((sx,sy,rx*rr,ry*rr,rz*rng.uniform(.35,.76),
                           cz+rng.uniform(-.12,.16)))
        for cx0,cy0,rx0,ry0,rz0,cz0 in lobes:
            xi=np.flatnonzero(np.abs(x.ravel()-cx0)<rx0*1.16)
            yi=np.flatnonzero(np.abs(y.ravel()-cy0)<ry0*1.16)
            zi=np.flatnonzero(np.abs(z.ravel()-cz0)<rz0*1.16)
            if not (len(xi) and len(yi) and len(zi)): continue
            sl=np.s_[zi[0]:zi[-1]+1,yi[0]:yi[-1]+1,xi[0]:xi[-1]+1]
            rr=((x[:,:,xi]-cx0)/rx0)**2+((y[:,yi,:]-cy0)/ry0)**2+((z[zi,:,:]-cz0)/rz0)**2
            field[sl]=np.maximum(field[sl],sat(1-rr))
    # Coherent 3D fractal erosion rather than drawing a 2D noise disc.
    rough = np.zeros_like(field)
    for sz,sy,sx,w in [(4,9,10,.39),(8,20,22,.29),(15,44,47,.19),(23,94,100,.09),(37,186,192,.04)]:
        grid=rng.random((sz,sy,sx),dtype=np.float32)
        coords=np.meshgrid(np.linspace(0,sz-1,nz,dtype=np.float32),
                           np.linspace(0,sy-1,n,dtype=np.float32),
                           np.linspace(0,sx-1,n,dtype=np.float32),indexing='ij')
        noise=map_coordinates(grid,coords,order=1,mode='nearest',prefilter=False)
        rough+=(noise-.5)*w
        del coords, noise, grid
    density=smooth(.045,.38,field+rough*.70)*smooth(.005,.13,field)
    density*=sat(.84+rough*.60)
    # Transparent border is square-domain safety only; the visible boundary is
    # entirely the cloud's irregular shape, not an artificial radial mask.
    safety=(1-smooth(.86,.99,np.abs(x)))*(1-smooth(.86,.99,np.abs(y)))
    density*=safety
    if secondary: density*=.78
    # Light comes from above left. Advect optical depth from the illuminated
    # side at every step, then front-to-back integrate scattering.
    light_depth=np.zeros((n,n),np.float32)
    transmission=np.ones((n,n),np.float32)
    radiance=np.zeros((n,n),np.float32)
    for k in range(nz-1,-1,-1):
        layer=density[k]
        light_depth=shift(light_depth,(2.25,3.8),order=1,mode="constant",cval=0,prefilter=False)
        exposure=np.exp(-(light_depth+layer*.34)*1.12)
        # Multiple scattering + directional extinction; dark hollows remain.
        lit=.14+.74*exposure+.11*np.exp(-light_depth*.22)
        opacity=1-np.exp(-layer*.27)
        radiance+=transmission*opacity*lit
        transmission*=1-opacity
        light_depth+=layer*.31
    alpha=1-transmission
    lum=np.divide(radiance,alpha,out=np.full_like(alpha,.5),where=alpha>1e-4)
    # Soft self-shadow in the valleys between large billows.
    shade=gaussian_filter(alpha,10)-gaussian_filter(alpha,2.1)
    lum=sat(lum+shade*.64)
    # Feather only the fine optical boundary, retaining separate dense billows.
    soft=gaussian_filter(alpha,1.6)
    wisps=gaussian_filter(alpha,8.0)*.15
    weighted=gaussian_filter(lum*alpha,1.6)
    soft_lum=np.divide(weighted,soft,out=np.full_like(soft,.50),where=soft>.001)
    alpha=sat(np.maximum(soft,wisps)*1.02)
    lum=np.where(soft>.001,soft_lum,.50)
    # Avoid garbage data in fully transparent areas (also keeps WebP compact).
    lum=np.where(alpha>.001,lum,.5)
    return alpha,lum

def lightning(seed):
    rng=np.random.default_rng(seed)
    n=512
    factor=2
    canvas=Image.new("L",(n*factor,n*factor))
    draw=ImageDraw.Draw(canvas)
    # Non-repeating branching bolt, all channels have separate silhouettes.
    a=rng.uniform(-.8,.8)
    start=np.array([.50+np.sin(a)*.12,.15])*n
    end=np.array([.50+np.sin(a)*.26,.83])*n
    points=[start]
    for i in range(1,18):
        t=i/17
        p=start*(1-t)+end*t
        p+=np.array([rng.normal(0,13),rng.normal(0,6)])*np.sin(np.pi*t)
        points.append(p)
    def line(pts,width,value):
        draw.line([tuple(p*factor) for p in pts],fill=value,width=width)
    for i in range(len(points)-1):
        line(points[i:i+2],max(2,round(5*(1-i/22))),255)
    for i in [3,6,9,12]:
        fork=[points[i]]
        side=rng.choice([-1,1])
        for j in range(rng.integers(4,8)):
            fork.append(fork[-1]+np.array([side*rng.uniform(10,21),rng.uniform(5,15)]))
        for j in range(len(fork)-1):
            line(fork[j:j+2],max(1,3-j//2),int(215*(1-j/10)))
        tip=fork[min(2,len(fork)-1)]
        line([tip,tip+np.array([-side*9,13]),tip+np.array([-side*25,33])],1,130)
    core=np.asarray(canvas.resize((n,n),Image.Resampling.LANCZOS),dtype=np.float32)/255
    return sat(core+gaussian_filter(core,2.5)*.81+gaussian_filter(core,9)*2.1)

def rain_layers(seed):
    rng = np.random.default_rng(seed)
    n=512
    layers=[]
    for count,lo,hi,wlo,whi in [(580,7,23,.60,1.30),(1150,5,14,.48,.95)]:
        layer=np.zeros((n,n),np.float32)
        for _ in range(count):
            cx,cy=rng.integers(0,n,2)
            half=rng.uniform(lo,hi); width=rng.uniform(wlo,whi)
            size=int(half)+2
            yy,xx=np.mgrid[-size:size+1,-3:4].astype(np.float32)
            # Fine, tapered streaks without regular repeating lines.
            tail=1-smooth(.16,1,np.abs(yy/half))
            mask=tail*np.exp(-(xx/width)**2*1.35)*rng.uniform(.24,.95)
            iy=(np.arange(cy-size,cy+size+1)%n)[:,None]
            ix=(np.arange(cx-3,cx+4)%n)[None,:]
            layer[iy,ix]=np.maximum(layer[iy,ix],mask)
        layers.append(gaussian_filter(layer,.38,mode="wrap"))
    return np.uint8(np.round(np.stack((layers[0],layers[1],np.zeros_like(layers[0])),axis=-1)*255))

def main():
    out=ROOT/"assets/world";out.mkdir(parents=True,exist_ok=True)
    a,l=cloud_volume(7839)
    b,m=cloud_volume(15421,True)
    # Linear packed channels. exact=True prevents RGB values being discarded
    # when the fourth data channel happens to be zero.
    packed=np.uint8(np.round(sat(np.stack((a,l,b,m),axis=-1))*255))
    Image.fromarray(packed,"RGBA").save(out/"storm_clouds.webp",lossless=True,method=6,exact=True)
    bolt=np.uint8(np.round(np.stack([lightning(k) for k in (344,12590,9812,5432)],axis=-1)*255))
    Image.fromarray(bolt,"RGBA").save(out/"storm_lightning.webp",lossless=True,method=6,exact=True)
    Image.fromarray(rain_layers(92319),"RGB").save(out/"storm_rain.webp",lossless=True,method=6)
    print("Cloud banks:", packed.shape, "Lightning:", bolt.shape, "Rain: 512 x 512")

if __name__=="__main__":
    main()
