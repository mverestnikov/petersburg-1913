"""Rebuild baked citizens in the cloud. Dependencies: numpy, scipy, Pillow.
See docs/citizens/SOURCES.md for licenses. Only data files are downloaded.
"""

import gzip
import json
import os
import struct
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation

ROOT = Path(__file__).resolve().parents[1]
outdir = ROOT / "game/assets/citizens"
cache = ROOT / "build/wardrobe"


def fetch(source, file, local=None):
    target = cache / (local or Path(file).name)
    if not target.is_file():
        temp = target.with_suffix(target.suffix + ".part")
        subprocess.run(
            [
                "curl",
                "-fsSL",
                "--retry",
                "3",
                "https://raw.githubusercontent.com/" + source + "/" + file,
                "-o",
                str(temp),
            ],
            check=True,
        )
        temp.replace(target)


def sources():
    cache.mkdir(parents=True, exist_ok=True)
    outdir.mkdir(parents=True, exist_ok=True)
    fetch(
        "una-dinosauria/cmu-mocap/09a07f54f3bbb58797325f009282d0b2048a2871",
        "data/007/07_03.bvh",
    )
    for name in ["Male", "Female", "Hairs"]:
        fetch(
            "Opsykmedia/krachtlog-assets/999286f672ebc1d4eebd9f0489e9f1ada8960404",
            name + ".glb",
            "ub" + name + ".glb",
        )
    fetch(
        "webie344/The-last-train/3669f8a29ee1c1c020afdb99b38cdc21fa391b5f",
        "assets/UAL1_Standard.glb",
        "UAL1.glb",
    )
    for path in [
        "3dobjs/base.obj",
        "rigs/standard/weights.game_engine.json",
        "rigs/standard/rig.game_engine.json",
    ]:
        fetch(
            "makehumancommunity/mpfb2/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data",
            path,
        )
    for key in [
        "fedora01",
        "fedora_cocked",
        "aethelraed_unraed_cloche_hat",
        "toigo_ankle_boots_male",
        "toigo_ankle_boots_female",
        "toigo_long_full_skirt",
        "male_elegantsuit01",
        "female_elegantsuit01",
    ]:
        for path in [
            "items/" + key + ".json",
            "items/" + key + ".bin.gz",
            "textures/view/" + key + ".jpg",
        ]:
            fetch(
                "ffunch/vrm-avatar-maker/1435345c66da752e0e7a3b6cbae2c09bb1766c98/web/assets",
                path,
            )
    for folder, key in [
        ("Winter_coat", "coat"),
        ("uniform_jacket_train_driver", "uniform_jacket"),
    ]:
        for ext in ["png", "mhclo", "obj"]:
            fetch(
                "k3yg4n/glamcam-makehuman-clothing-assets/92118047e35fd678096eb861751dc58f75c67132/finalized_clothes",
                folder + "/" + key + "." + ext,
            )


class GLB:
    def __init__(self, f):
        b = Path(f + ".glb").read_bytes()
        end = 20 + struct.unpack_from("<I", b, 12)[0]
        self.d = json.loads(b[20:end])
        self.data = b[end + 8 :]

    def get(self, i):
        a = self.d["accessors"][i]
        v = self.d["bufferViews"][a["bufferView"]]
        t = np.dtype(
            {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
        )
        w = {"VEC3": 3, "VEC4": 4, "VEC2": 2, "SCALAR": 1, "MAT4": 16}[a["type"]]
        return np.ndarray(
            (a["count"], w),
            t,
            self.data,
            v.get("byteOffset", 0) + a.get("byteOffset", 0),
            (v.get("byteStride", w * t.itemsize), t.itemsize),
        ).copy()

    def mesh(self, i):
        p = self.d["meshes"][i]["primitives"][0]
        a = p["attributes"]
        return [
            self.get(a[k]) for k in ["POSITION", "NORMAL", "JOINTS_0", "WEIGHTS_0"]
        ] + [self.get(p["indices"]).reshape(-1, 3)]


def color(hex):
    return np.array(list(bytes.fromhex(hex))) / 255.0


def pos(k, end="head"):
    x, y, z = rig[k][end]["default_position"]
    return np.array([x, z, -y])


def garment(name):
    if Path(name + ".bin.gz").exists():
        d = json.loads(Path(name + ".json").read_text())
        a = gzip.decompress(Path(name + ".bin.gz").read_bytes())

        def get(k):
            o, c, t = d["layout"][k]
            return np.frombuffer(a, t, c, o)

        src = get("source")
        uv = get("uv").reshape(-1, 2)
        tri = get("indices").reshape(-1, 3)
        refs = get("refs").reshape(-1, 3)
        w = get("weights").reshape(-1, 3)
        off = get("offsets").reshape(-1, 3)
        tex = name + ".jpg"
    else:
        tex = name + ".png"
        file = Path(name + ".obj").read_text().splitlines()
        coords = np.array([l.split()[1:3] for l in file if l.startswith("vt ")], float)
        faces = [
            [tuple(int(i) - 1 for i in v.split("/")[:2]) for v in l.split()[1:]]
            for l in file
            if l.startswith("f ")
        ]
        pairs, index = np.unique(
            np.array(
                [[f[0], f[i], f[i + 1]] for f in faces for i in range(1, len(f) - 1)]
            ).reshape(-1, 2),
            axis=0,
            return_inverse=True,
        )
        src = pairs[:, 0]
        uv = coords[pairs[:, 1]]
        tri = index.reshape(-1, 3)
        spec = (
            Path(name + ".mhclo")
            .read_text()
            .split("verts 0")[1]
            .strip()
            .splitlines()[: max(src) + 1]
        )
        mat = np.array(
            [
                (l.split() if len(l.split()) > 1 else [int(l), 0, 0, 1, 0, 0, 0, 0, 0])
                for l in spec
            ],
            float,
        )
        refs = mat[:, :3].astype(int)
        w = mat[:, 3:6]
        off = mat[:, 6:]
    p = (base[refs] * w[:, :, None]).sum(1) + off
    return p[src] / 10, refs[src], w[src], uv, tri, tex


def bind(body):
    d = body.d
    skin = d["skins"][0].copy()
    names = [d["nodes"][i]["name"].lower() for i in skin["joints"]]
    dst = np.linalg.inv(
        body.get(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    )[:, :3, 3]
    W = np.zeros((len(base), len(names)))
    for k, items in raw.items():
        for i, s in items:
            W[i, names.index(k.lower())] = s
    return names, dst, W


def tailor_wool(rgb):
    """Stitched seams and pressed folds in MakeHuman male_elegantsuit01 UVs."""
    v, u = np.indices(rgb.shape[:2], dtype=float) + 4
    light = np.ones_like(u)

    def seam(distance, width):
        return np.exp(-(distance/width)**2)

    # Centre back with a short vent, side-body seams, shallow folds at the waist.
    back = (u < 239) & (v > 86) & (v < 351)
    mid = u-129
    dart = abs(mid) - 53 - .0021*(v-231)**2
    panel = 1 - .41*seam(mid, 1.37) + .17*seam(mid-2, 1.6)
    panel -= .31*seam(mid, 2.8)*(v>297)
    panel -= .25*seam(dart, 1.3) + .16*seam(dart, 8.)
    panel += .12*seam(dart+4, 3.)
    panel -= .16*seam(v-231-.46*abs(mid), 4.)*seam(abs(mid)-53, 26.)
    panel += .12*seam(v-235-.46*abs(mid), 4.)*seam(abs(mid)-53, 26.)
    panel -= .065*seam(v-335, 2.)
    light[back] = panel[back]
    # Subtle herringbone, and a pale collar against the melton facing.
    weave = np.cos((v + abs(u%16 - 8)*.55)*2.1)
    wool = rgb.mean(axis=2)<146
    light[wool] += .067*weave[wool]
    light[(v>370) & (u<557)] *= .88
    light[(u>100) & (u<246) & (v<85)] *= 1.48
    rgb *= light[:,:,None]
    return rgb


def portrait(atlas, style):
    """Paint the free atlas slots in bind-space millimetres, separate for each UBC head."""
    female = style in (2, 5)
    eye = 1656.0 if female else 1698.6
    mouth = 1584.5 if female else 1622.0
    nose = 1607 if female else 1646
    centre = 34.55 if female else 33.78
    bearded = style in (1, 4)

    def paste(pixels, x, y):
        atlas.paste(Image.fromarray(np.uint8(np.clip(pixels, 0, 255))), (x, y))

    # Warm underpainting, temple and orbital shadows, flushed cheeks,
    # reflected light on the lower lip and nose, undercut below the jaw.
    row, col = np.indices((256, 256), dtype=float) + .5
    x = abs(col - 128) * .8
    y = eye + (106 - row) * .8
    skin = np.full((256, 256, 3), [247., 239., 232.])

    def wash(dx, dy, rx, ry, tint):
        amount = np.exp(-(dx/rx)**2 - (dy/ry)**2)
        skin[:] += amount[:, :, None] * tint

    wash(x - 35, y - eye - 5, 24, 14, [-43,-52,-53])
    wash(x - 33, y - eye + 9, 18, 5, [-22,-34,-28])
    wash(x - 40, y - eye + 17, 16, 5, [20,18,16])
    wash(x - 48, y - eye + 28, 19, 16, [1,-18,-12])
    wash(x - 80, y - eye + 15, 11, 40, [-7,-31,-25])
    wash(x - 12, y - eye + 14, 8, 24, [-26,-40,-38])
    wash(x, y - nose - 19, 5, 20, [23,19,17])
    wash(x, y - nose - 10, 9, 4, [8,-23,-10])
    wash(x, y - nose + 1, 16, 5, [-46,-76,-68])
    wash(x - 9, y - nose, 4, 2, [-83,-83,-85])
    crease = y - mouth + 1.5*np.exp(-(x/5)**2) - .004*x*x
    wash(x, crease, 23, 6, [-16,-60,-49])
    wash(x, crease, 23, 1.2, [-79,-68,-72])
    wash(x, y - mouth + 5, 11, 1.6, [29,21,19])
    wash(x, y - mouth + 11, 15, 3, [-45,-53,-52])
    wash(x, y - mouth + 42, 69, 13, [-52,-58,-56])
    if bearded:
        # Stubble around the chin and sideburns blends the beard into skin.
        wash(x - 31, y - mouth + 17 - .022*(x-26)**2, 32, 21, [-74,-84,-87])
        wash(x - 68, y - eye + 40, 8, 35, [-71,-71,-66])
    paste(skin, 768, 512)

    # Iris, limbal ring and catchlight. Use one patch for both eyes so the
    # highlights point in the same direction.
    a = (col - 128) * .15
    b = (row - 128) * .15
    r = np.hypot(a,b)
    tint = ["59716c","836044","577481","835838","6b7778","755647"][style]
    iris = 255*color(tint)*(1 + .26*np.sin(21*np.arctan2(a,b)) + b*.064)[:,:,None]
    sclera = np.clip(185 + b*5 - .14*r*r, 91, 214)
    eyes = sclera[:,:,None] * [1.01, .98, .93]
    eyes[r < 6.9] = [41,30,29]
    eyes[r < 5.6] = iris[r < 5.6]
    eyes[r < 3.6] = [19,16,17]
    eyes[np.hypot(a-2.7,b+2.2)<1.5] = [255,254,241]
    paste(eyes, 256, 768)

    # Swept waves and shorter locks on the facial hair.
    t = col + 6*np.sin(.048*row+.08*col) - .24*row
    strand = 191 + 23*np.cos(t*.34) + 35*np.cos(t*1.52) + 14*np.sin(t*.09 + row*.1)
    paste(strand[:,:,None]*[1.04,1.,.96], 512, 768)

    def map_uv(x, y, left, top):
        return (np.clip(np.column_stack((x, y)), 5, 251) + [left, top])/1024

    def assign(p, idx):
        x, y, z = (p.T * 1000)
        if idx == 0:
            # Thin and relax the heavy inner brow without moving the lashes.
            brow = y > eye + 10 if female else y > eye + 6.3
            arch = eye + 16 + 4*np.exp(-((abs(x)-41)/17)**2)
            line = eye + (18 if female else 12) + .13*(abs(x)-12)
            line -= np.maximum(abs(x)-48,0)*.44
            p[brow,1] = (arch + (y-line)*(.62 if female else .55))[brow]/1000
            return None
        if idx == 1:
            return map_uv(128 + (x-np.sign(x)*centre)/.15,128 - (y-eye)/.15,256,768)
        if idx == 2:
            # Wrap the projection towards the temples and move the back of
            # the neck below the chin. Never cross a different atlas cell.
            edge = np.clip((-z+18)/45, 0, 1)
            u = 128 + (x*(1-edge) + np.sign(x)*97*edge)/.8
            v = np.maximum(106-(y-eye)/.8, 244*edge)
            uv = map_uv(u, v, 768, 512)
            uv[(abs(x)>140) | (y < 900)] = .875
            return uv
        if idx == 3:
            return map_uv(128 + x, 1790-y, 512,768)
        return map_uv(128 + x*1.45, 28+(1690-y)*1.45, 512,768)

    return assign


def build(slot):
    global body, uv_all
    # Slot 0 owns the clips and player material. Dress the player in the
    # bearded bowler outfit and pass the overcoat to the bowler NPC.
    style = (1, 0, 2, 3, 4, 5)[slot]
    female = style in (2, 5)
    body = GLB("ub" + ("Female" if female else "Male"))
    names, dst, W = bind(body)
    V = []
    F = []
    C = []
    J = []
    SW = []
    UV = []

    def join(p, tri, col, j, w, uv=None):
        F.extend(np.array(tri) + len(V))
        V.extend(p)
        J.extend(j)
        SW.extend(w)
        C.extend(np.tile(color(col), (len(p), 1)) if type(col) == str else col)
        UV.extend(np.tile([0.875, 0.875], (len(p), 1)) if uv is None else uv)

    atlas = Image.new("RGB", (1024, 1024), "white")
    paint = portrait(atlas, style)
    hair = ["5b453b","614339","805541","513b34","c6b6a2","513937"][style]
    p, n, j, w, f = body.mesh(2)
    centre = p[f].mean(axis=1)
    x, y, z = centre.T
    keep = ((abs(x) < 0.122) & (y > (1.47 if female else 1.534))) | (
        abs(x) > (0.58 if female else 0.631)
    )
    skin = np.tile(color("cd916f"), (len(p), 1))
    skin[(p[:, 1] > (1.58 if female else 1.608)) & (p[:, 2] < -0.048)] = color(hair)
    if female:
        keep |= (y > 0.061) & (y < 0.235)
        skin[p[:, 1] < 0.55] = color("392b2a")
    join(p, f[keep], skin, j, w, paint(p, 2))
    hairs = GLB("ubHairs")
    for g, idx, col in [
        (body, 0, "63483b" if style != 4 else "967f70"),
        (body, 1, "ffffff"),
        (hairs, 5 if female else 4, hair),
    ] + ([(hairs, 2, hair)] if style in (1, 4) else []):
        p, n, j, w, f = g.mesh(idx)
        uv = paint(p, idx if g is body else (4 if idx == 2 else 3))
        join(
            p,
            f,
            col,
            np.tile([6, 0, 0, 0], (len(p), 1)),
            np.tile([1.0, 0, 0, 0], (len(p), 1)),
            uv,
        )

    def item(key, rect, tint):
        p, r, w, uv, tri, tex = garment(key)
        wt = np.maximum(0, (W[r] * w[:, :, None]).sum(1))
        wt /= wt.sum(1)[:, None]
        # Retarget MPFB A-pose binding to the T-pose by aligning matching segments.
        fitted = np.zeros_like(p)
        for m in np.where(wt.max(0) > 0)[0]:
            k = names[m]
            a = pos(k)
            q = p - a
            if k.startswith(("upperarm", "lowerarm", "thigh", "calf")):
                vec = pos(k, "tail") - a
                goal = dst[m + 1] - dst[m]
                rot = Rotation.align_vectors(goal[None, :], vec[None, :])[0]
                q = rot.apply(q)
                axis = goal / np.linalg.norm(goal)
                q = q * 1.04 + np.outer(q @ axis, axis) * (
                    np.linalg.norm(goal) / np.linalg.norm(vec) - 1.04
                )
                q[:, 2] -= 0.015
            elif k.startswith(("ball", "foot")):
                q[:, 2] -= 0.023
            else:
                q[:, 0] *= 1.09
                q[:, 2] = q[:, 2] * 1.05 - 0.032
            fitted += (q + dst[m]) * wt[:, m, None]
        x, y, z = p.T
        if key.startswith(("fedora", "aethel")):
            fitted = (p - [0, 0.767, 0.057]) * [1.16, 1.08, 1.12] + [
                0,
                1.687 if female else 1.739,
                -0.012,
            ]
            wt *= 0
            wt[:, 6] = 1
            if style == 2:
                fitted[:, [0, 2]] *= 1.38
            if female:
                fitted[:, 1] += 0.024
            if style == 1:
                fitted[:, 1] += 0.024 * (y - y.min()) / (y.max() - y.min())
            if style == 3:
                fitted[:, 1] = 1.74 + (fitted[:, 1] - 1.74) * 0.74
                fitted[:, 0] *= 0.89
        elif "boots" in key:
            fitted = np.stack(
                [x - np.sign(x) * 0.066, (y - y.min()) * 1.03, z - 0.101], 1
            )
            wt *= 0
            toe = np.clip((z - 0.132) / 0.066, 0, 1)
            for side, b in [(x > 0, 57), (x <= 0, 62)]:
                wt[side, b] = 1 - toe[side]
                wt[side, b + 1] = toe[side]
        else:
            low = y < 0.065
            fitted[low, 1] = 0.941 + (y[low] - 0.046) * 1.064
            fitted[low, 0] = (
                x[low] - np.sign(x[low]) * np.maximum(0.0, 0.04 - y[low]) * 0.084
            )
            fitted[low, 2] = z[low] - 0.049 - np.maximum(0.04 - y[low], 0.0) * 0.057
            if key == "male_elegantsuit01":
                fitted[low, 1] -= 0.028 * np.clip(-y[low] * 2, 0, 1)
                fitted[low, 0] += np.sign(x[low]) * 0.009
            if "skirt" in key or "dress" in key:
                fitted[:, 0] = x * 0.82
                fitted[:, 1] = 0.929 + (y - 0.046) * 1.066
                fitted[:, 2] = z * 0.88 - 0.04
                wt *= 0
                drape = np.clip((0.14 - y) * 0.94, 0.0, 0.77)
                left = np.clip(0.5 + x * 1.55, 0, 1)
                wt[:, 1] = 1 - drape
                wt[:, 55] = drape * left
                wt[:, 60] = drape * (1 - left)
            if key == "female_elegantsuit01":
                tri = tri[y[tri].mean(1) > 0.14]
            if key == "coat":
                fitted[:, 0] *= 1.035
        if key in [
            "male_elegantsuit01",
            "female_elegantsuit01",
            "uniform_jacket",
            "coat",
            "vintagetop",
        ]:
            # Keep layered cloth together by mapping a single continuous pattern per torso.
            from scipy.sparse import coo_matrix
            from scipy.sparse.csgraph import connected_components

            _, ii = np.unique(p.round(4), axis=0, return_inverse=True)
            a = ii[tri].flatten()
            b = ii[tri[:, [1, 2, 0]]].flatten()
            _, lab = connected_components(
                coo_matrix((np.ones(len(a)), (a, b)), shape=(ii.max() + 1,) * 2),
                directed=False,
            )
            pants = (
                np.isin(lab[ii], np.unique(lab[ii][y < -0.55]))
                if key == "male_elegantsuit01"
                else np.zeros(len(x), bool)
            )
            torso = ~pants
            if key == "male_elegantsuit01" and style == 3:
                tri = tri[pants[tri].all(1)]
            arm = wt[:, [8, 9, 10, 32, 33, 34]].sum(1)
            strength = np.clip((np.abs(x) - 0.161) / 0.115, 0, 1) * np.clip(
                arm * 1.15, 0, 1
            )
            high = np.clip((y - 0.4) / 0.18, 0, 1)
            shape = np.column_stack(
                [
                    x * (1.139 if not female else 1.04),
                    y * 1.096 + 0.921 - (0.035 if female else 0),
                    z * 1.14 - 0.051 - 0.023 * high,
                ]
            )
            if key == "coat":
                shape[:, [0, 2]] *= 1.08
            if key == "uniform_jacket":
                shape[:, [0, 2]] *= 1.07
            for sign in (-1, 1):
                side = "l" if sign == 1 else "r"
                ind = 8 if sign == 1 else 32
                armpos = []
                for m in [ind, ind + 1]:
                    k = names[m]
                    q = p - pos(k)
                    axis = pos(k, "tail") - pos(k)
                    goal = dst[m + 1] - dst[m]
                    rot = Rotation.align_vectors(goal[None, :], axis[None, :])[0]
                    result = rot.apply(q) * 1.13
                    result[:, 0] = q @ axis * goal[0] / (axis @ axis)
                    armpos.append(result + dst[m])
                t = np.clip((wt[:, ind + 1] + wt[:, ind + 2]), 0, 1)[:, None]
                sleeve = armpos[0] * (1 - t) + armpos[1] * t
                sleeve[:, 1] -= 0.02
                sel = (sign * x > 0) & torso
                shape[sel] = (
                    shape * (1 - strength[:, None]) + sleeve * strength[:, None]
                )[sel]
            fitted[torso] = shape[torso]
            # Match the jacket to the collar, keeping the shirt placket tucked.
            throat = torso & (abs(x) < 0.096) & (y > 0.52)
            fitted[throat, 1] += 0.022
            fitted[throat, 2] += 0.018
            if key == "male_elegantsuit01":
                fitted[torso, 2] -= 0.008
                fitted[torso, 2] += np.maximum(0, z[torso]) * 0.14

            if pants.any():
                fitted[pants, 1] = 0.941 + (y[pants] - 0.046) * 1.04
                fitted[pants, 0] = (
                    x[pants]
                    - np.sign(x[pants]) * np.maximum(0.05 - y[pants], 0.0) * 0.078
                )
                fitted[pants, 2] = (
                    z[pants] - 0.054 - np.maximum(0.04 - y[pants], 0.0) * 0.056
                )
                fitted[pants, 0] += (
                    np.sign(x[pants]) * np.clip(-y[pants] - 0.28, 0, 0.4) * 0.024
                )
                fitted[pants, 2] = -0.052 + (fitted[pants, 2] + 0.056) * 0.96
                fitted[pants, 1] -= 0.023 * np.clip(-y[pants] * 1.6, 0, 1)
        if "boots" in key:
            fitted[:, 0] = (x - np.sign(x) * 0.18) * 0.77 + np.sign(x) * 0.114
            fitted[:, 2] = z * 0.91 - 0.095
            fitted[:, 1] *= 0.97 if female else 0.82
            for sign, bone in [(1, "foot_l"), (-1, "foot_r")]:
                side = sign * x > 0
                sole = fitted[side, 0]
                fitted[side, 0] += (
                    dst[names.index(bone), 0] - (sole.min() + sole.max()) / 2
                )

        # Smooth skinning across duplicate seam vertices.
        if key == "male_elegantsuit01" and style != 3:
            for region in [pants, torso]:
                ids = np.where(region)[0]
                dist, nei = cKDTree(p[ids]).query(p[ids], k=10)
                a = np.exp(-((dist / 0.041) ** 2))
                a /= a.sum(1, keepdims=True)
                wt[ids] = (wt[ids[nei]] * a[:, :, None]).sum(1)
                delta = fitted[ids] - p[ids]
                fitted[ids] = p[ids] + (delta[nei] * a[:, :, None]).sum(1)
        # Refit imported sleeve rings in the bind pose, keeping the original UVs,
        # buttons, darts, cuff edges and local wrinkles.
        if key in [
            "male_elegantsuit01",
            "uniform_jacket",
            "female_elegantsuit01",
            "coat",
        ]:
            a = np.abs(fitted[:, 0])
            bias = np.clip((a - 0.203) / 0.084, 0.0, 1.0) * (fitted[:, 1] > 1.26)
            along = np.clip((a - 0.23) / (0.41 if female else 0.46), 0.0, 1.0)
            for column, centres, goal in [
                (1, [1.437, 1.43, 1.436, 1.446, 1.459, 1.46, 1.46], 1.448),
                (2, [-0.068, -0.07, -0.069, -0.055, -0.042, -0.041, -0.028], -0.069),
            ]:
                shift = 0.036 if female and column == 1 else 0
                origin = np.interp(along, np.linspace(0, 1, 7), centres) - shift
                ease = np.interp(
                    along, [0, 0.25, 0.5, 0.75, 1], [1.10, 1.3, 1.48, 1.48, 1.46]
                )
                if key != "male_elegantsuit01":
                    ease = 1.12
                cut = (fitted[:, column] - origin) * ease + goal - shift
                fitted[:, column] += bias * (cut - fitted[:, column])
            if key == "male_elegantsuit01":
                ht = fitted[pants, 1]
                ease = np.interp(
                    ht, [0.09, 0.24, 0.41, 0.62, 0.81], [1.63, 1.58, 1.15, 1.13, 1.0]
                )
                mid = np.interp(
                    ht,
                    [0.09, 0.28, 0.41, 0.56, 0.77],
                    [0.17, 0.165, 0.136, 0.126, 0.112],
                )
                old = fitted[pants, 0]
                fitted[pants, 0] = np.sign(old) * ((abs(old) - mid) * ease + 0.115)
                fitted[pants, 2] = -0.066 + (fitted[pants, 2] + 0.066) * np.interp(
                    ht, [0.11, 0.42, 0.64, 0.85], [1.21, 1.15, 1.05, 1]
                )
                fitted[pants, 1] += (
                    0.008 * np.sin(20 * x[pants]) * np.clip((0.31 - ht) / 0.21, 0, 1)
                )
                # Ease the waist to remove the sculpted taper above the pockets.
                centre = (np.abs(x) < 0.212) & torso
                fitted[centre, 0] *= 1 + 0.088 * np.exp(
                    -(((y[centre] - 0.235) / 0.129) ** 2)
                )

                # Make the original cuff and sleeve hang on a continuous line.
                for sign, upper, thigh in [(1, 8, 55), (-1, 32, 60)]:
                    ids = (fitted[:, 0] * sign > 0.257) & (fitted[:, 1] > 1.24)
                    u = np.abs(fitted[ids, 0])
                    bend = np.clip((u - 0.35) / 0.213, 0, 1)
                    bend = bend * bend * (3 - 2 * bend)
                    wt[ids] = 0
                    wt[ids, upper] = 1 - bend
                    wt[ids, upper + 1] = bend
                    fitted[ids, 1:] = [1.448, -0.067] + (
                        fitted[ids, 1:] - [1.448, -0.067]
                    ) * (0.84 + 0.13 * np.clip((u - 0.5) / 0.18, 0, 1))[:, None]
                    ids = pants & (sign * x > 0) & (fitted[:, 1] < 0.745)
                    bend = np.clip((0.65 - fitted[ids, 1]) / 0.23, 0, 1)
                    wt[ids] = 0
                    wt[ids, thigh] = 1 - bend
                    wt[ids, thigh + 1] = bend
                # Cover the ankle above the leather upper.
                fitted[pants, 1] -= 0.012 * np.clip((0.28 - ht) / 0.17, 0, 1)
                if slot == 0:
                    # Recut the hero's sack suit in the bind pose. Roll the sleeve
                    # head down from the neck and taper from shoulder to waist.
                    height = fitted[:, 1]
                    span = abs(fitted[:, 0])
                    sleeve = np.clip((span - .10) / .16, 0., 1.)
                    sleeve *= np.clip((height - 1.28) / .15, 0., 1.)
                    sleeve *= np.clip((.30 - span) / .075, 0., 1.)
                    fitted[:, 1] -= .023 * sleeve
                    cuff = np.clip((span-.30)/.05, 0., 1.) * np.clip((.65-span)/.09, 0., 1.)
                    cuff *= np.clip((height-1.42)/.06, 0., 1.)
                    fitted[:, 1] -= .012 * cuff
                    cut = np.interp(height, [.87, 1.06, 1.2, 1.32, 1.46, 1.59],
                                    [.088, .096, .074, -.032, .044, .014])
                    fitted[torso, 0] *= 1 - (cut * np.clip((.34-span)/.11, 0., 1.))[torso]
                    # Carry the front quarter of the sleeve into the chest.
                    # Retargeting the upper arm had pulled the sleeve behind
                    # the shoulder seam and left a visible horizontal ledge.
                    cap = np.interp(span, [.14,.18,.22,.27,.33,.41,.49],
                                    [0.,.10,.42,1.,.82,.48,0.])
                    cap *= np.clip((height-1.355)/.085, 0., 1.)
                    front = np.clip((fitted[:, 2]+.134)/.107, 0., 1.)
                    fitted[:, 2] += cap*(-.005 + .083*front)
                    fitted[:, 1] += .009*cap
                    # Ease the abrupt transition between the two stitched panels.
                    patch = (span > .135) & (span < .43) & (height > 1.31)
                    dist, neighbours = cKDTree(p[patch]).query(p[patch], k=18)
                    influence = np.exp(-(dist/.044)**2)
                    influence /= influence.sum(axis=1, keepdims=True)
                    strength = np.interp(span[patch], [.135,.18,.33,.41], [0.,.75,.75,0.])
                    for _ in range(2):
                        mean = (influence[:,:,None]*fitted[patch][neighbours]).sum(axis=1)
                        fitted[patch] += (mean-fitted[patch])*strength[:,None]
                    # Follow the back and skirt without drawing in the waist.
                    back = np.clip((-fitted[:, 2]-.07)/.11, 0., 1.)
                    fitted[torso, 2] += (.024 * back * np.clip((1.19-height)/.19, 0., 1.))[torso]
                    # Straight trouser legs with a pressed crease and a break
                    # over the instep. Preserve original hem height and weights.
                    h = height[pants]
                    offset = abs(fitted[pants, 0])-.115
                    fitted[pants, 0] -= np.sign(x[pants])*offset*np.interp(
                        h,[.08,.24,.46,.74,.85],[.16,.19,.12,.046,0.])
                    depth = fitted[pants, 2]+.057
                    crease = np.exp(-(offset/.022)**2)
                    fold = np.sin((h + offset * .38)*81)*np.exp(-((h-.195)/.078)**2)
                    fitted[pants, 2] += depth * (.115*crease+.086*fold-.08)
        if style in (0, 1) and key.startswith("fedora"):
            # Block the existing felt hat into a rounded high crown and curled brim.
            rad = np.hypot(x / 0.082, (z - 0.055) / 0.103)
            crown = np.clip((y - 0.789) / 0.049, 0, 1)
            fitted[:, 1] = (
                fitted[:, 1] * (1 - crown)
                + (1.785 + 0.096 * np.sqrt(np.maximum(0, 1 - rad**2))) * crown
            )
            fitted[:, 1] += 0.019 * np.clip((rad - 1.02) / 0.25, 0, 1)
            fitted[:, 0] *= 1.09
        if key == "male_elegantsuit01" and style == 0:
            tri = tri[
                (pants | ((y > 0.484) & (abs(x) < 0.08) & (z > 0.037)))[tri].all(1)
            ]
            fitted[pants, 2] = -0.056 + (fitted[pants, 2] + 0.056) * 0.93
            hide = np.clip((fitted[pants, 1] - 0.49) / 0.19, 0, 1)
            fitted[pants, 0] *= 1 - 0.18 * hide
            fitted[pants, 2] = -0.058 + (fitted[pants, 2] + 0.058) * (1 - 0.32 * hide)
            tri = tri[~(pants[tri].all(1) & (fitted[tri, 1].min(1) > 0.65))]
        if key == "coat":
            # Limit the hem's split at the knees on long steps.
            hem = np.clip((0.09 - y) / 0.38, 0, 1)
            left = np.clip(0.5 + x * 2.7, 0, 1)
            lower = np.zeros_like(wt)
            lower[:, 1] = 0.16
            lower[:, 55] = left * 0.84
            lower[:, 60] = (1 - left) * 0.84
            wt = wt * (1 - hem[:, None]) + hem[:, None] * lower
            fitted[:, 1] += hem * 0.094
            # Narrow skirt of the coat, flatten high contrast panels.
            fitted[:, 0] *= 1 - 0.118 * hem
            fitted[:, 2] = -0.04 + (fitted[:, 2] + 0.04) * (1 + 0.035 * hem)
            waist = np.exp(-(((y - 0.21) / 0.15) ** 2)) * np.clip(
                (0.285 - abs(x)) / 0.085, 0, 1
            )
            fitted[:, 0] *= 1 + 0.145 * waist
            fitted[:, 2] *= 1 + 0.075 * waist
            # Keep the belt and lapels with the spine instead of the leg helpers.
            band = (
                np.clip((0.275 - abs(x)) / 0.07, 0, 1)
                * np.clip((y + 0.22) / 0.2, 0, 1)
                * np.clip((0.43 - y) / 0.18, 0, 1)
            )
            chest = np.zeros_like(wt)
            chest[:, 2] = np.clip((y + 0.01) / 0.22, 0, 1)
            chest[:, 1] = 1 - chest[:, 2]
            wt = wt * (1 - band[:, None]) + band[:, None] * chest
            for sign, upper in [(1, 8), (-1, 32)]:
                sel = (fitted[:, 0] * sign > 0.255) & (fitted[:, 1] > 1.24)
                u = abs(fitted[sel, 0])
                bend = np.clip((u - 0.35) / 0.213, 0, 1)
                wt[sel] = 0
                wt[sel, upper] = 1 - bend
                wt[sel, upper + 1] = bend
                fitted[sel, 1:] = [1.45, -0.069] + (
                    fitted[sel, 1:] - [1.45, -0.069]
                ) * (1.09 + 0.18 * np.clip((u - 0.4) / 0.22, 0, 1))[:, None]
            fitted[(y > 0.56) & (z < 0.035), 1] += 0.014

        if key == "female_elegantsuit01":
            for sign, upper in [(1, 8), (-1, 32)]:
                sel = (fitted[:, 0] * sign > 0.212) & (fitted[:, 1] > 1.24)
                u = abs(fitted[sel, 0])
                bend = np.clip((u - 0.28) / 0.226, 0, 1)
                wt[sel] = 0
                wt[sel, upper] = 1 - bend
                wt[sel, upper + 1] = bend
                fitted[sel, 1:] = [1.41, -0.059] + (
                    fitted[sel, 1:] - [1.41, -0.059]
                ) * 0.91
        j = np.argsort(-wt, axis=1)[:, :4]
        sw = np.take_along_axis(wt, j, 1)
        sw /= sw.sum(1)[:, None]
        left, top, width = rect
        im = (
            Image.open(tex)
            .convert("RGB")
            .resize((width - 8, width - 8), Image.Resampling.LANCZOS)
        )
        arr = np.array(im, dtype=float)
        if key == "male_elegantsuit01":
            arr = arr * (1 + 1.75 * np.exp(-arr / 98))
            # Preserve the shirt and tie, vary the weave of the wool.
            cloth = arr.mean(axis=2) < 146
            felt = np.asarray(
                Image.open("fedora01.jpg").convert("L").resize(im.size), float
            )
            from scipy.ndimage import gaussian_filter

            grain = np.clip(felt - gaussian_filter(felt, 3), -20, 20)
            arr[cloth] *= 1 + grain[cloth, None] / 165
            if slot == 0:
                arr = tailor_wool(arr)
            if style == 0:
                arr[~cloth] *= [1.6, 1.21, 0.98]
        elif key == "female_elegantsuit01":
            arr = arr * 0.68 + ([38, 8, 16] if style == 2 else [125, 118, 87])
        elif key == "coat":
            felt = np.asarray(
                Image.open("fedora01.jpg").convert("L").resize(im.size), float
            )
            from scipy.ndimage import gaussian_filter

            grain = np.clip(felt - gaussian_filter(felt, 3), -17, 17)
            arr = 123 + arr * 0.49 + grain[:, :, None] * 1.6
        elif key == "fedora01" or key == "fedora_cocked":
            arr *= 1.28
        elif "boots" in key and not female:
            arr = np.minimum(arr * 1.35, 105)
        atlas.paste(
            Image.fromarray(np.uint8(np.clip(arr, 0, 255))), (left + 4, top + 4)
        )

        st = (
            np.clip(uv, 0, 1) * [width - 9, 9 - width] + [left + 4, top + width - 5]
        ) / 1024
        join(fitted, tri, tint, j, sw, st)

    main = (0, 0, 768)
    shoe = (768, 256, 256)
    hat = (768, 0, 256)
    item(
        "toigo_ankle_boots_" + ("female" if female else "male"),
        shoe,
        "493935" if female else "8a7772",
    )
    item(
        [
            "fedora01",
            "fedora01",
            "fedora_cocked",
            "fedora_cocked",
            "fedora01",
            "aethelraed_unraed_cloche_hat",
        ][style],
        hat,
        ["494343", "6f6a70", "edb588", "9d806c", "9a8474", "ddb895"][style],
    )
    if not female:
        item(
            "male_elegantsuit01",
            (0, 768, 256) if style == 0 else main,
            ["b7b3b0", "a7b2c2", "", "8d8686", "9a9b94"][style],
        )
        if style == 3:
            item("uniform_jacket", (0, 768, 256), "eee0bc")
        if style == 0:
            item("coat", main, "394354")
    else:
        item("female_elegantsuit01", main, "facbc5" if style == 2 else "f0eddf")
        item(
            "toigo_long_full_skirt", (0, 768, 256), "a05262" if style == 2 else "619589"
        )
    atlas.save(outdir / (str(slot) + ".jpg"), quality=92)
    uv_all = np.array(UV)
    export(slot, V, F, J, SW, C)


def export(slot, v, tr, j, w, c):
    d = body.d
    raw = bytearray()
    views = []
    access = []

    def attr(a, t, fmt="f", bounds=False):
        a = np.asarray(a, dtype=fmt)
        views.append(dict(buffer=0, byteLength=a.nbytes, byteOffset=len(raw)))
        raw.extend(a.tobytes())
        raw.extend(bytes(-len(raw) % 4))
        obj = dict(
            type=t,
            componentType={"f": 5126, "B": 5121, "H": 5123}[fmt],
            bufferView=len(views) - 1,
            count=len(a),
        )
        if bounds:
            obj.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        access.append(obj)
        return len(access) - 1

    ids, indices = np.unique(np.array(tr).flatten(), return_inverse=True)
    v = np.array(v)[ids]
    tr = indices.reshape(-1, 3)
    j, w, c = [np.array(data)[ids] for data in [j, w, c]]
    norm = np.zeros_like(v)
    a, b, e = v[tr].transpose(1, 0, 2)
    face = np.cross(b - a, e - a)
    for i in range(3):
        np.add.at(norm, tr[:, i], face)
    if slot == 0:
        # Keep the cloth shading continuous over split UV seams on the shoulders.
        span = np.abs(v[:, 0])
        shoulder = (span > .10) & (v[:, 1] > 1.31) & (v[:, 1] < 1.575)
        patch = v[shoulder]
        distance, neighbours = cKDTree(patch).query(patch, k=28)
        weight = np.exp(-(distance/.055)**2)
        smooth = (weight[:, :, None]*norm[shoulder][neighbours]).sum(axis=1)
        mix = np.interp(span[shoulder], [.1,.16,.29,.43], [0.,1.,1.,0.])
        norm[shoulder] += smooth * mix[:, None]
    norm /= np.maximum(1e-10, np.linalg.norm(norm, axis=1)[:, None])
    mesh = dict(
        name="Tailored",
        primitives=[
            dict(
                attributes=dict(
                    TEXCOORD_0=attr(uv_all[ids], "VEC2"),
                    POSITION=attr(v, "VEC3", bounds=True),
                    NORMAL=attr(norm, "VEC3"),
                    COLOR_0=attr(np.array(c) ** 1.17, "VEC3"),
                    JOINTS_0=attr(j, "VEC4", "B"),
                    WEIGHTS_0=attr(w, "VEC4"),
                ),
                indices=attr(tr.flatten(), "SCALAR", "H"),
                material=0,
            )
        ],
    )
    skin = d["skins"][0].copy()
    skin["inverseBindMatrices"] = attr(body.get(skin["inverseBindMatrices"]), "MAT4")
    nodes = d["nodes"][:65] + [
        dict(name="Tailored", mesh=0, skin=0),
        dict(name="Armature", children=[65, 64]),
    ]
    out = dict(
        asset={
            "version": "2.0",
            "copyright": "Quaternius and MakeHuman. See docs/citizens for credits and licenses.",
        },
        scene=0,
        scenes=[dict(nodes=[66])],
        nodes=nodes,
        meshes=[mesh],
        skins=[skin],
        materials=[
            dict(
                doubleSided=True,
                pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=0.93),
            )
        ],
        bufferViews=views,
        accessors=access,
    )
    if slot in (0, 2):
        from cmu_walk import walk

        arm_axes = {}
        out["animations"] = [walk(body, v, j, w, attr, arm_axes)]
        bind_frames = np.linalg.inv(
            body.get(d["skins"][0]["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1)
        )
        bind_axes = {i: Rotation.from_matrix(m[:3,:3]) for i,m in zip(skin["joints"],bind_frames)}
        parents = {child: i for i in bind_axes for child in nodes[i].get("children", [])}
        # Static sagittal calibration in model space. Decouple the shoulder
        # girdle from the source crouch so the hands still rest by the thighs.
        pitch_deg = {"spine_01": -10, "spine_02": -7, "spine_03": 8,
                     "neck_01": 0, "Head": 3, "clavicle_l": 8, "clavicle_r": 8}
        def idle_axis(i):
            name = nodes[i]["name"]
            if name in arm_axes:
                return arm_axes[name]
            roll = {"clavicle_l": -5, "clavicle_r": 5}.get(name, 0)
            return Rotation.from_euler("zx", [roll, pitch_deg.get(name, 0)], degrees=True) * bind_axes[i]
        for a in ual.d["animations"]:
            name = a["name"]
            if slot == 2 and name != "Idle_Loop":
                continue
            if name not in [
                "Idle_Loop",
                "Jog_Fwd_Loop",
                "Sprint_Loop",
                "Sitting_Idle_Loop",
            ]:
                continue
            sam = []
            ch = []
            for channel in a["channels"]:
                tar = channel["target"]
                i = tar["node"]
                path = tar["path"]
                if path != "rotation" and not (i == 63 and path == "translation"):
                    continue
                assert nodes[i]["name"] == ual.d["nodes"][i]["name"]
                src = a["samplers"][channel["sampler"]]
                ts = ual.get(src["input"])
                data = ual.get(src["output"])
                if name == "Idle_Loop" and path == "rotation":
                    # Preserve breathing, soften combat stance with the symmetric cycle mean.
                    formal = next(
                        z
                        for z in ual.d["animations"]
                        if z["name"] == "Walk_Formal_Loop"
                    )
                    cue = next(z for z in formal["channels"] if z["target"] == tar)
                    samples = ual.get(formal["samplers"][cue["sampler"]]["output"])
                    mean = (samples * np.sign(samples @ data[0])[:, None]).mean(axis=0)
                    data += 0.65 * (mean - data.mean(axis=0))
                    data /= np.linalg.norm(data, axis=1)[:, None]
                    # Retain breathing and head movement relative to the upright
                    # bind pose. The source torso compensates for crouched legs.
                    joint = nodes[i]
                    if joint["name"] in pitch_deg or joint["name"] in arm_axes:
                        motion = Rotation.from_quat(data)
                        neutral = idle_axis(parents[i]).inv() * idle_axis(i)
                        data = (neutral * motion.mean().inv() * motion).as_quat()
                # Idle is a planted stance. Averaging the swing and support
                # phases of Walk Formal here left the heels 5–7 cm high.
                if name == "Idle_Loop" and i in range(53, 64):
                    joint = nodes[i]
                    if path == "translation":
                        data[:] = joint["translation"]
                        data[:, 2] -= .0017
                    else:
                        data[:] = joint.get("rotation", [0, 0, 0, 1])
                        if joint["name"].startswith("foot_"):
                            # Align heel and forefoot in the footwear bind pose.
                            pitch = -.021 if slot == 2 else -.014
                            data[:] = (Rotation.from_quat(data[0]) *
                                       Rotation.from_rotvec([pitch, 0, 0])).as_quat()
                elif path == "translation":
                    data[:, 2] += (
                        0.018 if "Sitting" in name else 0.021
                    )
                    if "Sitting" in name:
                        data[:, 1] -= 0.285
                if np.ptp(data, axis=0).max() < 0.0001:
                    ts = ts[[0, -1]]
                    data = data[[0, -1]]
                ch.append(dict(target=tar, sampler=len(sam)))
                sam.append(
                    dict(
                        input=attr(ts, "SCALAR", bounds=True),
                        output=attr(data, "VEC4" if path == "rotation" else "VEC3"),
                    )
                )
            out["animations"].append(dict(name=name, channels=ch, samplers=sam))
    out["buffers"] = [dict(byteLength=len(raw))]
    text = json.dumps(out, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    (outdir / f"{slot}.glb").write_bytes(
        struct.pack(
            "<4sIII4s", b"glTF", 2, len(text) + len(raw) + 28, len(text), b"JSON"
        )
        + text
        + struct.pack("<I4s", len(raw), b"BIN\0")
        + raw
    )


if __name__ == "__main__":
    sources()
    os.chdir(cache)
    ual = GLB("UAL1")
    base = np.array(
        [
            l.split()[1:4]
            for l in Path("base.obj").read_text().splitlines()
            if l.startswith("v ")
        ],
        float,
    )
    raw = json.loads(Path("weights.game_engine.json").read_text())["weights"]
    rig = json.loads(Path("rig.game_engine.json").read_text())
    for arg in sys.argv[1:] or range(6):
        build(int(arg))
