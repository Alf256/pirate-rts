"""Original 512px tiled architectural materials for Les Frères de la Côte.

Generates new albedo and packed surface (normal XY, roughness, AO) arrays.
The order matches the old atlas cells except the palette cell (12) and the
last row of faction pictures, which remain in the original atlas at runtime.
No existing artwork is read or changed. Requires NumPy, SciPy, Pillow.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
from scipy.spatial import cKDTree
from PIL import Image

N = 512
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "models"
LAYERS = ("planks", "darkPlanks", "greyPlanks", "stone", "redRoof", "blueRoof",
          "orangeRoof", "shingles", "plaster", "whitePlaster", "ochrePlaster",
          "paleStone", "paving", "thatch", "crateSide")
Y, X = np.mgrid[:N, :N].astype(np.float32)/N
TAU = np.pi*2

def sat(x): return np.clip(x, 0, 1)
def smooth(a,b,x):
    t = sat((x-a)/(b-a))
    return t*t*(3-2*t)
def field(rng, ny, nx=None):
    nx = ny if nx is None else nx
    return map_coordinates(rng.random((ny,nx),dtype=np.float32),[Y*ny,X*nx],
                           order=3,mode="grid-wrap").astype(np.float32)
def fnoise(rng, scales, weights):
    return sum(field(rng,*s)*w if isinstance(s,tuple) else field(rng,s)*w
               for s,w in zip(scales,weights))/sum(weights)
def lerp(a,b,t):
    return np.asarray(a,np.float32)*(1-t[...,None])+np.asarray(b,np.float32)*t[...,None]
def color(base, amount):
    return np.array(base,np.float32)[None,None,:]*amount[...,None]
def wrap_delta(x,c): return (x-c+.5)%1-.5

def courses(rng, rows, columns, jitter, warp=.006, stagger=True):
    """Staggered courses of irregular blocks; signed distance and per-block id.
    All coordinates, including the perturbations, wrap at the texture boundary.
    """
    wx = (X+(field(rng,24)-.5)*warp+(field(rng,73)-.5)*warp*.42)%1
    wy = (Y+(field(rng,28)-.5)*warp+(field(rng,78)-.5)*warp*.4)%1
    rid = (wy*rows).astype(np.int32)
    along = (wy*rows)%1
    edge = np.zeros_like(X)
    stone_value = np.zeros_like(X)
    stone_tone = np.zeros_like(X)
    nails = np.zeros_like(X)
    for row in range(rows):
        offset = ((row%2)*.5/columns if stagger else 0)+rng.uniform(-.35,.35)/columns
        widths = rng.uniform(1-jitter,1+jitter,columns); widths/=widths.sum()
        starts=np.r_[0,np.cumsum(widths)]
        u=(wx-offset)%1
        for ci in range(columns):
            a,b=starts[ci:ci+2]
            mask=(rid==row)&(u>=a)&(u<b)
            dx=np.minimum(u-a,b-u)
            dy=np.minimum(along,1-along)/rows
            # A rounded, chipped corner rather than an exact rectangle.
            radius=min(.009,(b-a)*.10,1/rows*.09)
            d=np.minimum(dx,dy)-np.maximum(0,radius-np.maximum(dx,dy))*.45
            edge[mask]=d[mask]
            stone_value[mask]=rng.uniform(.66,1.32)
            stone_tone[mask]=rng.uniform(-1,1)
            if columns<=4:
                for end in (a+.013,b-.013):
                    for y in (.22,.78):
                        dist=((u-end)/.0035)**2+((along-y)/(rows*.0035))**2
                        n=np.exp(-dist*1.6)*mask
                        nails=np.maximum(nails,n)
    return edge, stone_value, stone_tone, along, nails

def wild_stones(rng, count, gap=.14, stray=.36, warp=.012):
    """Stones of every shape and size, laid without rows: the cells around strayed seeds.
    `count`: seeds along one side, `gap`: share of missing ones, whose neighbours grow.
    Same results as `courses`, and it wraps at the texture boundary too.
    """
    seeds=np.array([((c+(r%2)*.5+.5+rng.uniform(-stray,stray))/count,(r+.5+rng.uniform(-stray,stray))/count)
                    for r in range(count) for c in range(count) if rng.random()>gap])%1
    around=np.concatenate([seeds+(i,j) for i in (-1,0,1) for j in (-1,0,1)])
    wx=(X+(field(rng,24)-.5)*warp+(field(rng,73)-.5)*warp*.5)%1
    wy=(Y+(field(rng,28)-.5)*warp+(field(rng,78)-.5)*warp*.5)%1
    place=np.stack([wx,wy],-1)
    _,near=cKDTree(around).query(place,k=7)
    own=around[near[...,0]]
    # Corners are worn: the closest joints add up instead of meeting in a sharp point.
    joints=[]
    for k in range(1,7):
        other=around[near[...,k]]
        span=np.linalg.norm(other-own,axis=-1)
        joints.append(((other-place)**2).sum(-1)/(2*span)-((own-place)**2).sum(-1)/(2*span))
    joints=np.sort(np.stack(joints),axis=0)
    edge=1.7*joints[0]-.35*np.maximum(0,.02-joints[1])
    which=near[...,0]%len(seeds)
    return edge.astype(np.float32), rng.uniform(.80,1.18,len(seeds))[which], rng.uniform(-1,1,len(seeds))[which]

def wood(rng, base, rows=6, columns=2, silver=0.0, crate=False):
    broad=fnoise(rng,[4,13,35],[.48,.33,.19])-.5
    warp=fnoise(rng,[(8,5),(21,8),(53,18)],[.55,.3,.15])-.5
    stretch=(Y+warp*.028)%1
    grain=map_coordinates(field(rng,145,9),[stretch*N,X*N],order=1,mode="grid-wrap")-.5
    filaments=map_coordinates(field(rng,250,27),[stretch*N,X*N],order=1,mode="grid-wrap")-.5
    ridges=np.sin(TAU*(stretch*48+field(rng,19,6)*1.6))
    pores=smooth(.12,.29,grain)*smooth(.0,.24,filaments)
    knot=np.zeros_like(X); knot_h=np.zeros_like(X)
    for _ in range(10):
        cx,cy=rng.uniform(0,1,2)
        dx=wrap_delta(X,cx); dy=wrap_delta(Y,cy)
        shape=np.sqrt((dx/rng.uniform(.028,.065))**2+(dy/rng.uniform(.012,.026))**2)
        cover=np.exp(-shape**2*1.35)
        rings=(.5+.5*np.cos(shape*16+warp*2))**3
        knot=np.maximum(knot,cover*(.45+.55*rings))
        knot_h+=cover*(rings-.5)
    edge,board,tone,along,nails=courses(rng,rows,columns,.45,.0025,True)
    face=smooth(.002,.014,edge)
    seam=smooth(.0018,.0085,edge)
    amount=board*(1+.52*grain+.24*filaments+.045*ridges+.14*broad-.23*knot-.16*pores)
    wood_rgb=color(base,amount)
    wood_rgb+=tone[...,None]*np.array([6,3,-2],np.float32)
    if silver:
        grey=color([142,137,123],.92+.19*grain+.15*broad)
        wood_rgb=lerp(wood_rgb,grey,silver*smooth(-.2,.3,broad))
    rgb=lerp(color([30,23,17],.8+.30*broad),wood_rgb,seam)
    rgb=lerp(rgb,color([53,51,47],.9+.3*broad),nails*.86)
    h=.17+.55*face+.065*grain+.035*filaments+.025*ridges-.10*knot+.025*knot_h-.15*nails
    rough=.83+.12*grain+.05*silver-.12*nails
    ao=.72+.28*face-.09*nails
    if crate:
        # Raised frame and diagonal brace: same visual layout as the original cell.
        outer=np.minimum(np.minimum(X,1-X),np.minimum(Y,1-Y))
        frame=1-smooth(.119,.135,outer)
        diag=1-smooth(.068,.086,np.abs(X+Y-1)/np.sqrt(2))
        bracing=np.maximum(frame,diag)
        brace_edge=np.maximum(1-smooth(.126,.143,outer),1-smooth(.077,.095,np.abs(X+Y-1)/np.sqrt(2)))
        upright=(np.minimum(X,1-X)<.13)&(np.minimum(Y,1-Y)>.13)
        vertgrain=field(rng,9,160)-.5
        brace_grain=np.where(upright,vertgrain,grain)
        brace_rgb=color([94,68,46],1+.35*brace_grain+.18*broad)
        rgb=lerp(rgb,brace_rgb,bracing)
        h+=bracing*.23; ao-=.10*(brace_edge-bracing)
        for cx in (.06,.94):
            for cy in (.06,.94):
                pin=np.exp(-((X-cx)**2+(Y-cy)**2)/.000018)
                rgb=lerp(rgb,color([55,52,48],1+.15*broad),pin)
                h-=.13*pin
    return rgb,h,rough,ao

def masonry(rng, base, rows, columns, paving=False, wild=False):
    broad=fnoise(rng,[5,14,39],[.45,.35,.2])-.5
    grit=fnoise(rng,[64,140,270],[.40,.38,.22])-.5
    stonegrain=field(rng,32,55)-.5
    if wild: edge,tint,tone=wild_stones(rng,rows)
    else: edge,tint,tone,_,_=courses(rng,rows,columns,.40,.011 if paving else .008,True)
    # Imperfect chiselled edges and mortar recession.
    chips=(field(rng,77)-.5)*.003
    face=smooth(.003,.020,edge+chips)
    stone_cover=smooth(.003,.010,edge+chips)
    mottled=1+.30*broad+.24*stonegrain+.30*grit
    stone_rgb=color(base,tint*mottled)+tone[...,None]*np.array([7,3,-4])
    mineral=smooth(.13,.33,field(rng,20)-.5)
    stone_rgb=lerp(stone_rgb,color([189,182,155],.87+.28*grit),mineral*.19)
    moss=smooth(.15,.36,broad)*(1-smooth(.002,.016,edge))
    stone_rgb=lerp(stone_rgb,color([95,101,63],.85+.22*grit),moss*.40)
    mortar=color([54,48,40] if not paving else [66,58,46],.86+.25*broad+.28*grit)
    rgb=lerp(mortar,stone_rgb,stone_cover)
    h=.16+.55*face+.115*stonegrain*face+.095*grit+.08*broad
    rough=.89+.10*grit
    ao=.67+.33*face
    return rgb,h,rough,ao

def clay(rng, base):
    cols,rows=10,8
    broad=fnoise(rng,[7,22,55],[.45,.35,.2])-.5
    grain=fnoise(rng,[65,125,240],[.44,.32,.24])-.5
    warp=field(rng,40)-.5
    u=(X*cols+warp*.08)%cols
    cx=np.floor(u).astype(int); across=u%1
    is_back=across<.66
    v=(Y*rows+np.where(is_back,0,.50)+warp*.11)%rows
    cy=np.floor(v).astype(int); along=v%1
    # Alternating convex cover tiles and concave channels (mission roof).
    arch=np.where(is_back,np.maximum(0,np.sin(np.pi*sat(across/.66)))**.72,.10+.13*np.sin(np.pi*sat((across-.66)/.34)))
    joint=smooth(.010,.09,along)
    # Raised round backs and recessed overlapping ends, not baked light/shadow.
    scale=rng.uniform(.70,1.30,(rows,cols))[cy,cx]
    tone=rng.uniform(-1,1,(rows,cols))[cy,cx]
    salt=smooth(.12,.32,broad+.4*grain)
    rgb=color(base,scale*(1+.21*broad+.28*grain))
    rgb+=tone[...,None]*np.array([9,4,0])
    rgb=lerp(rgb,color([177,139,112],.80+.20*grain),salt*.15)
    dirt=(1-smooth(.015,.10,across))+(smooth(.62,.85,across))+(1-joint)*.65
    rgb=lerp(rgb,color([48,28,22],.86+.22*grain),sat(dirt)*.74)
    h=.16+.67*arch+.22*along*joint+.10*grain-.11*(1-joint)
    rough=.76+.12*grain+.09*salt
    ao=.66+.34*arch-.09*(1-joint)
    return rgb,h,rough,ao

def shingles(rng,base,wooden):
    rows,cols=(7,9) if wooden else (12,14)
    broad=fnoise(rng,[6,21,49],[.45,.35,.2])-.5
    grain=fnoise(rng,[(90,125),(185,245)],[.62,.38])-.5 if not wooden else field(rng,12,175)-.5
    edge,tint,tone,along,_=courses(rng,rows,cols,.29,.008 if wooden else .004,True)
    side=smooth(.0010,.009,edge)
    lower=1-smooth(.0,.075,1-along)
    rgb=color(base,tint*(1+.28*grain+.23*broad))
    # Une ardoise tire sur le brun, sa voisine sur le bleu.
    rgb+=tone[...,None]*np.array([4,3,2] if wooden else [6,3,-2])
    weather=smooth(.14,.37,broad)
    rgb=lerp(rgb,color([132,136,124] if wooden else [126,129,128],.92+.21*grain),weather*.27)
    rgb=lerp(color([30,27,22] if wooden else [27,30,36],.94+.28*grain),rgb,side)
    h=.18+.40*side+.19*along*side+.08*grain+.05*broad-.12*lower
    rough=(.85 if wooden else .76)+.13*grain+.05*weather
    ao=.73+.27*side-.10*lower
    return rgb,h,rough,ao

def plaster(rng,base):
    cloud=fnoise(rng,[5,13,31],[.6,.27,.13])-.5
    grain=fnoise(rng,[60,125,270],[.42,.34,.24])-.5
    streak=field(rng,7,48)-.5
    # Two or three small chips exposing clay brick, ragged rather than circular.
    breakup=fnoise(rng,[37,85],[.67,.33])-.5
    peel=np.zeros_like(X); wide=np.zeros_like(X)
    for _ in range(3):
        cx,cy=rng.uniform(0,1,2)
        dx=wrap_delta(X,cx)/rng.uniform(.045,.105)
        dy=wrap_delta(Y,cy)/rng.uniform(.025,.055)
        boundary=np.sqrt(dx*dx+dy*dy)+.54*breakup
        peel=np.maximum(peel,1-smooth(.83,1.04,boundary))
        wide=np.maximum(wide,1-smooth(.94,1.21,boundary))
    speckle=smooth(.13,.28,grain)
    rgb=color(base,1+.12*cloud+.11*grain+.07*streak)
    damp=smooth(.09,.30,cloud+.5*streak)
    rgb=lerp(rgb,color([147,132,102],.91+.20*grain),damp*.52)
    rgb-=speckle[...,None]*7
    edge,brick,tone,_,_=courses(rng,22,12,.21,.003,True)
    brick_face=smooth(.0003,.0035,edge)
    bricks=lerp(color([112,104,89],.93+.26*grain),color([139,88,65],brick*(1+.23*grain)),brick_face)
    rgb=lerp(rgb,color([174,153,119],.92+.2*grain),wide*.67)
    rgb=lerp(rgb,bricks,peel)
    # Short hairline cracks, gated by the broad weathering field.
    fissure=(1-smooth(.018,.075,np.abs(field(rng,16)-.50)))*smooth(.17,.34,cloud)*.35
    rgb=lerp(rgb,color([111,102,88],.92+.23*grain),fissure)
    h=.71+.065*grain+.048*cloud-.10*wide-.18*peel+.07*brick_face*peel-.08*fissure
    rough=.90+.08*grain+.03*damp
    ao=1-.12*wide-.12*peel-.09*fissure
    return rgb,h,rough,ao

def thatch(rng):
    warp=field(rng,17)-.5
    wave=(X+Y*.018+warp*.0035)%1
    stalk=map_coordinates(field(rng,16,230),[Y*N,wave*N],order=1,mode="grid-wrap")-.5
    thin=map_coordinates(field(rng,42,360),[Y*N,wave*N],order=1,mode="grid-wrap")-.5
    broad=field(rng,8)-.5
    bands=(.5+.5*np.sin(TAU*(Y*7+field(rng,15,7)*.16)))**5
    rgb=color([141,117,69],1+.41*stalk+.28*thin+.22*broad)
    rgb=lerp(rgb,color([185,162,100],.96+.21*thin),smooth(.03,.31,stalk)*.54)
    rgb*=1-.42*bands[...,None]
    h=.49+.18*stalk+.10*thin+.11*bands+.06*broad
    rough=.91+.08*stalk
    ao=.90+.10*(1-bands)
    return rgb,h,rough,ao

def make(name,seed):
    rng=np.random.default_rng(seed)
    if name=="planks": result=wood(rng,[131,95,60])
    elif name=="darkPlanks": result=wood(rng,[92,65,47],rows=5)
    elif name=="greyPlanks": result=wood(rng,[111,105,87],silver=.73)
    elif name=="stone": result=masonry(rng,[138,129,112],6,4)
    elif name=="redRoof": result=clay(rng,[143,74,54])
    elif name=="blueRoof": result=shingles(rng,[97,99,102],False)
    elif name=="orangeRoof": result=clay(rng,[196,122,74])
    elif name=="shingles": result=shingles(rng,[111,96,74],True)
    elif name=="plaster": result=plaster(rng,[219,207,181])
    elif name=="whitePlaster": result=plaster(rng,[232,227,210])
    elif name=="ochrePlaster": result=plaster(rng,[221,185,124])
    elif name=="paleStone": result=masonry(rng,[168,151,121],5,4)
    elif name=="paving": result=masonry(rng,[146,133,108],11,11,True,True)
    elif name=="thatch": result=thatch(rng)
    elif name=="crateSide": result=wood(rng,[137,101,62],rows=4,columns=2,crate=True)
    else: raise ValueError(name)
    rgb,h,rough,ao=result
    h=gaussian_filter(h.astype(np.float32),.58,mode="wrap")
    # À la distance de jeu, un pixel couvre plusieurs points du dessin et le relief seul
    # disparaît : les creux et le bas des tuiles sont donc aussi peints dans la couleur.
    slope=gaussian_filter(np.roll(h,-3,0)-np.roll(h,3,0),1.2,mode="wrap")
    rgb=rgb*(.55+.45*ao[...,None])*np.clip(1-.9*slope,.62,1.38)[...,None]*1.12
    dx=(np.roll(h,1,1)-np.roll(h,-1,1))*8.0
    dy=(np.roll(h,-1,0)-np.roll(h,1,0))*8.0
    length=np.sqrt(1+dx*dx+dy*dy)
    srgb=np.uint8(np.clip(rgb,0,255)+.5)
    surfaces=np.uint8(sat(np.stack((.5+.5*dx/length,.5+.5*dy/length,rough,ao),axis=-1))*255+.5)
    return srgb,surfaces

def main():
    OUT.mkdir(parents=True,exist_ok=True)
    colors, surfaces=zip(*(make(name,8079+193*i) for i,name in enumerate(LAYERS)))
    Image.fromarray(np.concatenate(colors,axis=0),"RGB").save(OUT/"architecture_albedo.webp",quality=94,method=6)
    Image.fromarray(np.concatenate(surfaces,axis=0),"RGBA").save(OUT/"architecture_surface.webp",lossless=True,method=6,exact=True)
    print(f"{len(LAYERS)} original materials at {N} × {N}")

if __name__=="__main__": main()
