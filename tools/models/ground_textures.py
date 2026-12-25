"""Original, deterministic terrain texture arrays for Les Frères de la Côte.
Requires numpy, scipy, Pillow. No source artwork. Six vertically stacked 1024 layers.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
from PIL import Image
N=1024
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'assets'/'world'
Y,X=np.mgrid[:N,:N].astype(np.float32)/N
def clamp(x): return np.clip(x,0,1)
def smooth(a,b,x):
    t=clamp((x-a)/(b-a)); return t*t*(3-2*t)
def field(rng,ny,nx=None):
    nx=nx or ny
    return map_coordinates(rng.random((ny,nx),dtype=np.float32),[Y*ny,X*nx],order=3,mode='grid-wrap').astype(np.float32)
def fractal(rng,scales,weights):
    return sum(field(rng,*s) * w if isinstance(s,tuple) else field(rng,s)*w for s,w in zip(scales,weights))/sum(weights)
def blend(a,b,t): return np.asarray(a,np.float32)+(np.asarray(b,np.float32)-a)*t[...,None]
def palette(lo,hi,t): return blend(np.array(lo,np.float32),hi,clamp(t))
def cells(rng,k):
    px=rng.random((k,k),dtype=np.float32)*.8+.1
    py=rng.random((k,k),dtype=np.float32)*.8+.1
    tint=rng.random((k,k),dtype=np.float32)
    xx=X*k; yy=Y*k; ix=xx.astype('int32'); iy=yy.astype('int32')
    a=np.full((N,N),99,dtype='float32'); b=a.copy(); v=np.zeros_like(a)
    for j in (-1,0,1):
        for i in (-1,0,1):
            gx=ix+i; gy=iy+j; idx=(gy%k,gx%k)
            d=((xx-gx-px[idx])**2+(yy-gy-py[idx])**2).astype('float32')
            m=d<a; b=np.where(m,a,np.minimum(b,d)); v=np.where(m,tint[idx],v); a=np.minimum(a,d)
    return np.sqrt(a),np.sqrt(b),v
def warp(rng,a,amount=.025):
    return map_coordinates(a,[(Y+(field(rng,11)-.5)*amount)*N,(X+(field(rng,11)-.5)*amount)*N],order=1,mode='grid-wrap')
def scatter(rng,rgb,height,count,length,width,colors,kind):
    # Analytic leaf silhouettes in a tiny periodic raster; no baked directional shadow.
    for _ in range(count):
        cx,cy=rng.integers(0,N,size=2)
        L=rng.uniform(*length); W=rng.uniform(*width)
        theta=rng.uniform(0,2*np.pi); s=np.sin(theta); c=np.cos(theta)
        size=int(np.ceil(max(L,W)))+2
        yy,xx=np.mgrid[-size:size+1,-size:size+1].astype(np.float32)
        u=(xx*c+yy*s)/L; v=(-xx*s+yy*c)/W
        v-=rng.uniform(-.25,.25)*(1-u*u)
        if kind=="leaf":
            shape=np.abs(v)/(np.maximum(.05,1-u*u)**.7)+np.maximum(0,np.abs(u)-.95)*10
        else:
            shape=np.abs(v)/(np.maximum(.08,1-np.abs(u))**.45)+np.maximum(0,np.abs(u)-.97)*15
        coverage=(1-smooth(.70,1.05,shape))*(np.abs(u)<1)
        if not coverage.any(): continue
        color=np.array(colors[rng.integers(0,len(colors))],np.float32)*rng.uniform(.62,1.34)
        venation=(1-.14*np.exp(-np.abs(v)*9))+(1-u*u)*.04
        ix=(np.arange(cx-size,cx+size+1)%N)[None,:]
        iy=(np.arange(cy-size,cy+size+1)%N)[:,None]
        rgb[iy,ix]=rgb[iy,ix]*(1-coverage[...,None])+color[None,None,:]*venation[...,None]*coverage[...,None]
        height[iy,ix]=height[iy,ix]*(1-coverage)+(.54+.08*(1-u*u)+.05*np.exp(-np.abs(v)*6))*coverage
def material(name,seed):
    rng=np.random.default_rng(seed)
    broad=fractal(rng,[4,9,20],[.40,.33,.27])
    mid=fractal(rng,[32,64,128],[.44,.32,.24])
    fine=fractal(rng,[128,256,512],[.3,.42,.28])
    grain=rng.random((N,N),dtype=np.float32)
    h=.43+.19*(mid-.5)+.22*(fine-.5)
    if name=='sand':
        phase=2*np.pi*(Y*16+X*3+(field(rng,8)-.5)*1.7)
        ripple=(.5+.5*np.sin(phase))**3
        d,_,v=cells(rng,46)
        pebble=(1-smooth(.13,.27,d))*smooth(.90,.93,v)
        h+=.30*ripple+.22*pebble+.07*(grain-.5)
        rgb=palette([160,139,104],[226,204,161],.46+.95*(broad-.5)+.55*(fine-.5)+.42*ripple)
        rgb=blend(rgb,palette([112,98,80],[222,210,186],(v-.9)*10),pebble*.95)
        rough=.87+.08*(fine-.5)
    elif name in ('grass','jungle','dry_grass'):
        # Ground and foliage are both physical features, with separate tone and height.
        if name=='grass':
            rgb=palette([64,80,34],[112,132,58],.55+.6*(broad-.5)+.6*(fine-.5))
            colors=[[74,112,40],[88,126,46],[108,142,54],[130,158,68],[56,90,36],[136,138,62]]
            scatter(rng,rgb,h,17000,(8.0,25.0),(1.4,3.4),colors,'blade')
        elif name=='jungle':
            rgb=palette([46,45,25],[84,84,40],.53+.6*(broad-.5)+.6*(fine-.5))
            colors=[[56,92,34],[70,108,40],[92,124,50],[112,92,48],[46,76,30],[60,98,38],[108,116,56]]
            scatter(rng,rgb,h,8500,(8,23),(3.2,8.4),colors,'leaf')
        else:
            rgb=palette([124,106,58],[188,166,98],.5+.65*(broad-.5)+.5*(fine-.5))
            colors=[[167,149,91],[184,164,103],[142,134,76],[112,116,65],[195,178,119],[127,111,68]]
            scatter(rng,rgb,h,9000,(8,24),(1.3,3.2),colors,'blade')
        h+=.09*(grain-.5)
        rgb+=((broad-.5)*62+(grain-.5)*10)[...,None]
        rough=.91+.06*(mid-.5)
    elif name=='rock':
        d,e,v=cells(rng,9)
        # Les fissures ondulent et s'interrompent : sinon la roche ressemble à un dallage.
        cracks=1-smooth(.01,.07,warp(rng,warp(rng,e-d,.09),.03)+(fine-.5)*.10)
        cracks*=.25+.75*smooth(.42,.62,warp(rng,field(rng,7),.06))
        strata=warp(rng,field(rng,43,9),.052)
        h=.52+.26*(strata-.5)+.17*(mid-.5)+.2*(fine-.5)-.27*cracks
        rgb=palette([99,98,87],[175,169,145],.55+.55*(broad-.5)+1.1*(strata-.5)+.7*(mid-.5)+.45*(v-.5))
        rgb=blend(rgb,[52,48,40],cracks*.62)
        rough=.84+.08*cracks+.06*(fine-.5)
    else:
        d,_,v=cells(rng,44)
        pebble=(1-smooth(.12,.37,d))*smooth(.7,.97,v)
        d2,_,v2=cells(rng,96)
        grit=(1-smooth(.12,.36,d2))*smooth(.63,.98,v2)
        h+=.2*pebble+.10*grit+.08*(grain-.5)
        rgb=palette([89,65,41],[160,119,76],.54+.8*(broad-.5)+.48*(mid-.5)+.5*(fine-.5))
        rgb=blend(rgb,[156,142,111],pebble*.85)
        rgb=blend(rgb,[165,140,96],grit*.55)
        rough=.9+.07*(fine-.5)-.05*pebble
    rgb=np.clip(rgb+((grain-.5)*8)[...,None],0,255)
    h=clamp(h)
    # Height, roughness, AO as linear data channels, not a color map.
    recess=np.maximum(0,gaussian_filter(h,3,mode='wrap')-h)
    ao=clamp(1-recess*1.5)
    data=np.stack([h,clamp(rough),ao],axis=-1)*255
    return Image.fromarray(rgb.round().astype(np.uint8)),Image.fromarray(data.round().astype(np.uint8))
def generate_ground():
    OUT.mkdir(parents=True,exist_ok=True)
    names=['sand','grass','jungle','dry_grass','rock','earth']
    albedo=Image.new('RGB',(N,N*6))
    # 512 per layer is sufficient for the height/roughness detail at RTS scale.
    surface=Image.new('RGB',(N//2,N//2*6))
    for i,name in enumerate(names):
        a,b=material(name,531+i*43)
        albedo.paste(a,(0,N*i))
        surface.paste(b.resize((N//2,N//2),Image.Resampling.BOX),(0,N//2*i))
        print(name,flush=True)
    albedo.save(OUT/'ground.webp',quality=91,method=4)
    surface.save(OUT/'ground_surface.webp',lossless=True,method=4)
if __name__=='__main__':
    generate_ground()
