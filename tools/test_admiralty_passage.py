import bpy, os
from mathutils import Vector

if not bpy.app.background:
    raise RuntimeError("Run with blender -b --factory-startup")
path = os.path.abspath("docs/research/landmarks-brush/models/admiralty_blockout.glb")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=path)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]


def hit(z):
    origin = Vector((0, -50, z))
    direction = Vector((0, 1, 0))
    hits = []
    for o in meshes:
        inv = o.matrix_world.inverted()
        ro = inv @ origin
        rd = (inv.to_3x3() @ direction).normalized()
        hit, loc, normal, index = o.ray_cast(ro, rd)
        if hit:
            hits.append(o.name)
    return hits


low = hit(1.5)
high = hit(10.0)
print("ray_x0_z1.5:", low or "CLEAR")
print("ray_x0_z10.0:", high or "CLEAR")
assert not low, low
assert high, "expected upper tower/arch hit"
