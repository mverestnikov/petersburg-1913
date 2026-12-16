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
    if name!="grass":
        write(name,albedo)
    dx,dy = [(np.roll(height,1,k)-np.roll(height,-1,k))*strength for k in (1,0)]
    normal = np.stack((dx,dy,np.ones_like(x)),axis=-1)
    normal = .5+.5*normal/np.linalg.norm(normal,axis=-1,keepdims=True)
    if name!="grass":
        write(name+'_n',normal)
    return albedo,normal


grain = noise(.6)
pits = np.maximum(0,noise(1)-1.4)
cloud = noise(26)
stone = grain*.045+noise(4)*.045+cloud*.038-pits*.12
surface('lime',stone,.86+stone,.95)
write('water',np.stack([noise(12),noise(3),noise(.85)],-1)*.17+.5)

# Fine details for painted metal, wool, foliage and the lawns.
n = 256
y,x = np.mgrid[:n,:n]/n
grain = noise(.54)
cloud = noise(14)
for name,detail,gain in [
    ('patina',.021*grain+.032*cloud+.024*noise(2),.85),
    ('wool',.025*grain+.035*np.sin(2*np.pi*62*(x+y))+.025*np.cos(2*np.pi*55*(x-y)),.64),
    ('canopy',.035*grain+.064*cloud+.054*noise(2),1.2),
    ('grass',.07*grain+.08*cloud+.07*noise(2)+.04*noise(6),1.35)
]:
    result = surface(name,detail,.9+detail,gain)
    if name=="grass":
        lawn = result

# RGB packs tangent-space normal XY and luminance. No sRGB conversion.
# Colour remains in the vertex tint, sharing one draw per procedural mesh.
if __name__ == '__main__':
    import sys
    folder = out.parent/'materials/detail'
    folder.mkdir(exist_ok=True)
    for name in ['lime','plaster','oak','patina','grass','wool','brick_wall_005','granite_tile']:
        if name in ['brick_wall_005','granite_tile']:
            if len(sys.argv)<2:
                continue
            root = Path(sys.argv[1])/'materials'/name
            files = [root/f'{name}_{m}_1k.jpg' for m in ['diff','nor_gl']]
        else:
            ext = '.jpg' if name in ['plaster','oak'] else '.png'
            files = [out/(name+s+ext) for s in ['', '_n']]
        if name=='grass':
            rgb,normal = [Image.fromarray(np.uint8(np.clip(a*255,0,255))).convert('RGB') for a in lawn]
        else:
            rgb,normal = [Image.open(p).convert('RGB') for p in files]
        size = min(rgb.width,512)
        luma = np.asarray(rgb.convert('L').resize((size,size)),float)
        luma = np.clip(luma/luma.mean()*165,0,255)
        Image.merge('RGB', (*normal.resize((size,size)).split()[:2],
                    Image.fromarray(luma.astype('uint8')))).save(folder/(name+'.png'))
