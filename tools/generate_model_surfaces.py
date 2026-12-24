"""Original tileable micro-material array for Les Frères de la Côte.
RG: tangent-space normal X/Y; B: roughness; A: neutral-centred pigment patina.
No source images used; original model atlases and UVs remain intact.
Requires numpy, scipy and Pillow. Run from anywhere.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
from PIL import Image

N = 512
OUT = Path(__file__).resolve().parents[1] / "assets" / "models"
LAYERS = ("wood", "limestone", "plaster", "terracotta", "linen",
          "metal", "rope", "leaf", "leather", "fur")
Y, X = np.mgrid[:N, :N].astype(np.float32) / N
TAU = np.pi * 2

def field(rng, ny, nx=None):
    nx = ny if nx is None else nx
    return map_coordinates(rng.random((ny, nx), dtype=np.float32),
                           [Y * ny, X * nx], order=3, mode="grid-wrap")

def smooth(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)

def cells(rng, k):
    pts = rng.random((k, k, 2), dtype=np.float32)*.76+.12
    xx, yy = X*k, Y*k
    ix, iy = xx.astype(int), yy.astype(int)
    a = np.full(X.shape, 99., dtype=np.float32)
    b = a.copy()
    for j in (-1, 0, 1):
        for i in (-1, 0, 1):
            gx, gy = ix+i, iy+j
            p = pts[gy%k, gx%k]
            d = (xx-gx-p[...,0])**2 + (yy-gy-p[...,1])**2
            m = d < a
            b = np.where(m, a, np.minimum(b, d))
            a = np.minimum(a,d)
    return np.sqrt(a), np.sqrt(b)

def make(name, seed):
    rng = np.random.default_rng(seed)
    broad = field(rng, 6)-.5
    medium = field(rng, 28)-.5
    fine = field(rng, 120)-.5
    tiny = field(rng, 240)-.5
    warp = field(rng, 11)-.5
    # Heights are small and deliberately do not introduce new plank/masonry seams.
    h = .07*medium + .06*fine + .035*tiny
    patina = .50 + .15*broad + .12*medium + .10*fine
    rough = .83 + .11*medium
    if name == "wood":
        fibers = field(rng, 144, 9)-.5
        waves = np.sin(TAU*(Y*40+warp*.9+field(rng, 13, 5)*1.6))
        pores = smooth(.50,.73,field(rng, 120, 21))
        h += .15*fibers+.04*waves-.09*pores
        patina += .31*fibers+.06*waves-.10*pores
        rough = .81 + .16*fibers+.06*pores
    elif name == "limestone":
        dist, other = cells(rng, 56)
        pits = (1-smooth(.10,.30,dist))*smooth(-.1,.22,medium)
        crack = (1-smooth(.015,.08,other-dist))*smooth(.08,.27,broad)
        h += .24*medium+.13*fine-.18*pits-.07*crack
        patina += .22*medium-.12*pits-.12*crack
        rough = .88+.10*medium+.06*pits
    elif name == "plaster":
        dist, _ = cells(rng, 92)
        grains = 1-smooth(.08,.30,dist)
        flakes = smooth(.12,.30,broad+.5*medium)
        h += .10*medium+.09*grains-.08*flakes
        patina += .13*broad+.06*grains-.11*flakes
        rough = .88+.06*medium+.05*flakes
    elif name == "terracotta":
        dist, _ = cells(rng, 70)
        pinholes = (1-smooth(.08,.25,dist))*smooth(.0,.24,fine)
        ridges = field(rng, 70, 9)-.5
        h += .11*ridges+.14*medium-.14*pinholes
        patina += .15*ridges+.16*broad-.10*pinholes
        rough = .76+.13*medium+.10*pinholes
    elif name == "linen":
        # Alternating interlaced warp and weft, with variable yarn widths.
        u,v = X*48+warp*.13, Y*48+warp*.13
        s,t = np.abs(np.sin(np.pi*u))**.75, np.abs(np.sin(np.pi*v))**.75
        over = (np.floor(u)+np.floor(v))%2
        weave = np.where(over==0, .8*s+.2*t, .2*s+.8*t)
        slub = field(rng, 70, 9)-.5
        h += .15*weave+.08*slub
        patina += .14*(weave-.5)+.12*slub+.12*broad
        rough = .89+.06*medium+.04*(1-weave)
    elif name == "metal":
        scratch = field(rng, 160, 6)-.5
        oxidized = smooth(.06,.27,broad+.55*medium)
        h += .085*scratch-.08*oxidized
        patina += .19*scratch-.18*oxidized
        rough = .55+.24*oxidized+.11*fine
    elif name == "rope":
        twist = (.5+.5*np.sin(TAU*(X*18+Y*28+warp*.22)))**1.8
        filament = field(rng, 180, 16)-.5
        h += .20*twist+.10*filament
        patina += .19*(twist-.5)+.11*filament
        rough = .92+.05*filament
    elif name == "leaf":
        # Fine veins only: macro leaf silhouettes and central veins are in the atlas.
        veins = (.5+.5*np.sin(TAU*(Y*18+X*11+warp*1.6)))**8
        veins2 = (.5+.5*np.sin(TAU*(Y*20-X*7+warp*1.5)))**10
        h += .046*(veins+veins2)+.048*medium
        patina += .065*(veins+veins2)-.04+.20*broad
        rough = .73+.11*medium-.05*veins
    elif name == "leather":
        dist, other = cells(rng, 61)
        pores = 1-smooth(.03,.16,other-dist)
        h += .10*medium-.09*pores
        patina += .15*broad-.12*pores
        rough = .77+.12*medium+.07*pores
    elif name == "fur":
        strands = field(rng, 11, 150)-.5
        h += .08*strands
        patina += .22*strands+.09*broad
        rough = .91+.08*strands
    # Wrap gradients across the edge; no discontinuity between repetitions.
    h = gaussian_filter(h, .60, mode="wrap")
    dx = (np.roll(h,1,1)-np.roll(h,-1,1))*5.2
    dy = (np.roll(h,-1,0)-np.roll(h,1,0))*5.2
    norm = np.sqrt(1+dx*dx+dy*dy)
    rgba = np.stack((.5+.5*dx/norm, .5+.5*dy/norm, rough, patina), axis=-1)
    return np.uint8(np.clip(rgba,0,1)*255+.5)

def main():
    OUT.mkdir(parents=True, exist_ok=True)
    layers = [make(name, 9083+137*i) for i,name in enumerate(LAYERS)]
    Image.fromarray(np.concatenate(layers,axis=0), "RGBA").save(
        OUT/"surface_detail.webp", lossless=True, method=6, exact=True)
    print(f"{len(layers)} layers, {N} × {N}, RGBA lossless")

if __name__ == "__main__":
    main()
