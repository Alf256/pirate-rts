"""Original, deterministic storm graphics (NumPy, SciPy, Pillow).

Offline rendering of two participating cloud volumes: a top-down column
integration with directional extinction. The result is a packed *linear data*
texture, RG = optical opacity / luminance of the main cloud bank, BA = optical
opacity / luminance of a second bank. No external assets. Four independent
branching lightning masks occupy RGBA channels of the second texture.
Run from anywhere: python3 tools/models/storm_textures.py
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter, shift
from scipy.interpolate import CubicSpline
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SIZE = 768
DEPTH = 64

def sat(a):
    return np.clip(a, 0, 1)

def smooth(a, b, x):
    t = sat((x-a)/(b-a))
    return t*t*(3-2*t)

def cloud_volume(seed, secondary=False):
    """Render a soft, layered cumulonimbus cloud from vertically sampled
    density. Each cloud cell is a hierarchy of overlapping smooth, irregular
    updraft lobes, eroded by coherent 3D noise. No hard max-union spheres.
    """
    rng = np.random.default_rng(seed)
    n, nz = SIZE, DEPTH
    x = np.linspace(-1, 1, n, dtype=np.float32)[None, None, :]
    y = np.linspace(-1, 1, n, dtype=np.float32)[None, :, None]
    z = np.linspace(-.20, 1.23, nz, dtype=np.float32)[:, None, None]
    # North-west line of developing towers and a trailing ragged anvil.
    # Elongated, asymmetrical, with gaps of open sea. Not a radial envelope.
    if secondary:
        groups = [(-.59,.02,.20,.19,.16,.42),(-.32,.21,.23,.18,.18,.49),
                  (-.03,.30,.23,.19,.14,.53),(.26,.26,.23,.18,.16,.54),
                  (.51,.12,.17,.13,.14,.39),(.49,-.19,.15,.13,.15,.28),
                  (.49,.45,.12,.08,.10,.28),(-.38,.49,.11,.08,.09,.19),
                  (-.64,-.29,.10,.08,.13,.25)]
    else:
        groups = [(-.48,-.25,.20,.19,.27,.54),(-.24,-.35,.24,.18,.32,.62),
                  (-.02,-.16,.22,.21,.35,.64),(.18,-.23,.17,.15,.26,.48),
                  (.27,.07,.22,.19,.29,.57),(.44,.24,.17,.17,.23,.47),
                  (.08,.29,.21,.17,.24,.50),(-.22,.13,.19,.16,.24,.42),
                  (-.46,.11,.14,.14,.19,.28)]
    mass=np.zeros((nz,n,n),np.float32)
    def add(cx,cy,cz,rx,ry,rz,weight):
        # Compact soft Gaussian-like lobe. The tails overlap and fade naturally.
        xi=np.flatnonzero(np.abs(x.ravel()-cx)<rx*1.7)
        yi=np.flatnonzero(np.abs(y.ravel()-cy)<ry*1.7)
        zi=np.flatnonzero(np.abs(z.ravel()-cz)<rz*1.7)
        if not (len(xi) and len(yi) and len(zi)):
            return
        sl=np.s_[zi[0]:zi[-1]+1,yi[0]:yi[-1]+1,xi[0]:xi[-1]+1]
        q=((x[:,:,xi]-cx)/rx)**2+((y[:,yi,:]-cy)/ry)**2+((z[zi,:,:]-cz)/rz)**2
        mass[sl]+=weight*np.exp(-1.85*q)*sat((2.89-q)/.75)
    for cx,cy,rx,ry,rz,weight in groups:
        cz=(.26 if secondary else .43)+rng.uniform(-.06,.07)
        add(cx,cy,cz,rx,ry,rz,weight)
        # Successive convective puffs of several scales break the large ellipsoids.
        # Tall cells have growing towers; low banks have wind-stretched wisps.
        for _ in range(10 if not secondary else 8):
            phi=rng.uniform(0,2*np.pi)
            r=rng.uniform(.25,1.05)
            sx=cx+np.cos(phi)*rx*r
            sy=cy+np.sin(phi)*ry*r
            sz=cz+rz*rng.uniform(-.22,.72)
            scale=rng.uniform(.35,.68)
            ax=rx*scale*rng.uniform(.80,1.25)
            ay=ry*scale*rng.uniform(.85,1.20)
            az=rz*scale*rng.uniform(.60,1.35)
            add(sx,sy,sz,ax,ay,az,rng.uniform(.20,.56))
            for _ in range(5):
                t=rng.uniform(0,2*np.pi)
                d=rng.uniform(.4,1.15)
                k=rng.uniform(.30,.62)
                add(sx+np.cos(t)*ax*d,sy+np.sin(t)*ay*d,sz+az*rng.uniform(-.4,.60),
                    ax*k,ay*k,az*k,rng.uniform(.08,.27))
    # Smooth coherent fractal erosion (cubic interpolation rather than
    # discontinuous fine texture warping). A decreasing influence of fine
    # scales produces billows first, then small scallops and vapour.
    rough=np.zeros_like(mass)
    for dz,dy,dx,w in [(5,10,11,.31),(9,20,23,.30),(17,43,47,.23),(30,90,96,.11),(48,180,185,.05)]:
        grid=rng.random((dz,dy,dx),dtype=np.float32)
        # Separable cubic interpolation uses far less work than sampling a
        # 3D spline at every voxel. Keeping each intermediate float32 saves RAM.
        val=CubicSpline(np.arange(dx),grid,axis=2,bc_type="natural")(
            np.linspace(0,dx-1,n)).astype(np.float32)
        val=CubicSpline(np.arange(dy),val,axis=1,bc_type="natural")(
            np.linspace(0,dy-1,n)).astype(np.float32)
        val=CubicSpline(np.arange(dz),val,axis=0,bc_type="natural")(
            np.linspace(0,dz-1,nz)).astype(np.float32)
        rough+=(val-.50)*w
        del val,grid

    # Density is softly sculpted, not a thresholded 2D boundary.
    base=smooth(.025,.16,mass)
    density=smooth(.06,.57,mass+rough*.91*base)*base
    density*=sat(.92+rough*.34)
    # Wispy entrainment in the thin outer layers; no artificial ring.
    density+=smooth(.01,.17,mass)*(1-smooth(.16,.50,mass))*smooth(.01,.20,rough)*.078
    safety=(1-smooth(.84,.99,np.abs(x)))*(1-smooth(.84,.99,np.abs(y)))
    density*=safety
    if secondary: density*=.64
    del mass,rough,base
    # Forward extinction along a diagonal light ray. A shallow light direction
    # creates broad, three-dimensional shadows between the updraft towers.
    # A darker ambient component and a broad diffuse lobe approximate multiple
    # scattering: lighting remains soft rather than looking like solid rock.
    light_depth=np.zeros((n,n),np.float32)
    transmission=np.ones((n,n),np.float32)
    radiance=np.zeros((n,n),np.float32)
    for k in range(nz-1,-1,-1):
        layer=density[k]
        light_depth=shift(light_depth,(4.1,7.8),order=1,mode="constant",cval=0,prefilter=False)
        tau=light_depth+layer*.13
        illumination=.08+.59*np.exp(-tau*2.3)+.33*np.exp(-tau*.35)
        # A soft powder term, common in cloud shading, improves the contrast
        # of the face of thick clouds while keeping tenuous edges translucent.
        powder=.87+.13*(1-np.exp(-layer*2.7))
        lit=illumination*powder
        opacity=1-np.exp(-layer*.27)
        radiance+=transmission*opacity*lit
        transmission*=1-opacity
        light_depth+=layer*.31
    alpha=1-transmission
    # Filter premultiplied luminance, never create a glowing hard rim.
    soft=gaussian_filter(alpha,1.0)
    filtered=gaussian_filter(radiance,1.0)
    lum=np.divide(filtered,soft,out=np.full_like(soft,.36),where=soft>.001)
    # Thin evaporating vapour arises from the same density, in addition to
    # the sharpest interior billow shapes.
    diffuse=gaussian_filter(alpha,8.0)*.10
    alpha=sat(np.maximum(soft,diffuse))
    lum=np.where(soft>.001,lum,.36)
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
