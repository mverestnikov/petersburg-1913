"""Blender 4.3.2, from repository root. Process Dmitrii's CC BY 4.0 scan #2."""
from pathlib import Path
import bpy
import bmesh
from math import radians
from mathutils import Matrix

name = 'kazan_cathedral_02'
source = Path('docs/asset-library/originals') / (name + '.glb')
target = Path('game/assets/library/architecture') / name / source.name
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source.resolve()))
obj, = [o for o in bpy.context.scene.objects if o.type == 'MESH']
mesh = obj.data
assert len(mesh.loop_triangles) == 100000 and mesh.uv_layers
# Centre on dome axis, orient colonnade towards +Z in Godot, estimate scale.
mesh.transform(Matrix.Scale(64, 4) @ Matrix.Rotation(radians(-41), 4, 'Z')
               @ Matrix.Translation((-251.54, -37.37, 5.97)) @ obj.matrix_world)
obj.parent = None
obj.matrix_world = Matrix.Identity(4)
obj.name = name
bm = bmesh.new()
bm.from_mesh(mesh)
# Remove surrounding city blocks and distant ground from the aerial scan.
def outside(v):
    x, y, z = v.co
    if y < -25:
        # Trim the modern plaza inside the colonnade and traffic along the road.
        if y < -101 or x > 78 or (y < -56 and x > 75):
            return True
        if y < -54 and -40 < x < 51 and (x-5)**2 + (y+89)**2 < 45**2:
            return True
    return not (-76 < x < 82 and -107 < y < 57 and z > -3.0
                and (y < -20 or -46 < x < 70) and (y < 30 or abs(x) < 30))

bmesh.ops.delete(bm, geom=[v for v in bm.verts if outside(v)], context='VERTS')
bm.to_mesh(mesh)
bm.free()
mesh.update()
bpy.context.view_layer.update()
print('RESULT', len(mesh.loop_triangles), obj.dimensions[:])
bpy.ops.object.select_all(action='DESELECT')
obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(target.resolve()), use_selection=True,
                          export_format='GLB', export_yup=True,
                          export_copyright='Dmitrii (@pankow), CC BY 4.0, cropped and rescaled. See docs/asset-library/landmarks.md')
