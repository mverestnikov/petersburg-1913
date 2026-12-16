"""Generate periodic physical detail maps, independent of Blender."""
from math import tau
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

out = Path(__file__).resolve().parents[2] / "game/assets/nevsky"
rng = np.random.default_rng(1913)
n = 512
y,x = np.mgrid[:n,:n]/n


def noise(radius):
    field = gaussian_filter(rng.normal(size=x.shape),radius,mode='wrap')
    return field/field.std()


def write(name,data):
    Image.fromarray(np.uint8(np.clip(data*255,0,255))).save(out/(name+'.png'))


def surface(name, height, albedo, strength):
    write(name,albedo)
    dx,dy = [(np.roll(height,1,k)-np.roll(height,-1,k))*strength for k in (1,0)]
    normal = np.stack((dx,dy,np.ones_like(x)),axis=-1)
    write(name+'_n',.5+.5*normal/np.linalg.norm(normal,axis=-1,keepdims=True))


grain = noise(.6)
pits = np.maximum(0,noise(1)-1.4)
cloud = noise(26)
stone = grain*.045+noise(4)*.045+cloud*.038-pits*.12
surface('lime',stone,.86+stone,.95)
stripes = np.sin(tau*(x*47+.37*noise(17)+.13*noise(6)))
grain = .062*stripes+.06*noise((18,1))+.02*grain
surface('oak',grain,.81+grain,.73)
# Eight by sixteen staggered granite setts. Bevel and puddle masks
# are periodic so the wetness field can run at a second scale.
u = x*8+.5*(np.floor(y*16)%2)+noise(5)*.009
v = y*16+noise(4)*.017
a,b = abs(u%1-.5)*2,abs(v%1-.5)
dist = np.hypot(np.maximum(a-.87,0),np.maximum(b-.37,0))
rim = np.clip((.14-dist)/.126,0,1)
tone = rng.normal(size=(16,8))[v.astype(int)%16,u.astype(int)%8]
h = gaussian_filter(.62*rim+.07*tone+.075*noise(5)+stone*.73,1,mode='wrap')
surface('setts',h,.45+.25*rim+.076*tone+stone,1.3)
write('water',np.stack([noise(12),noise(3),noise(.85)],-1)*.17+.5)
