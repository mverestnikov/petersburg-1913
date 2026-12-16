"""Generate periodic physical detail maps, independent of Blender."""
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
write('water',np.stack([noise(12),noise(3),noise(.85)],-1)*.17+.5)
