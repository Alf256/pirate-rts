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
# Relief de l'eau : même générateur périodique que la refonte PBR.
from pbr_textures import generate_water_normal
generate_water_normal()
# Bouffée détaillée, partagée par les cheminées, les canons et les épaves.
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from generate_weather import generate_puff
generate_puff()
