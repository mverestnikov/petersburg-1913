"""Blender 4.3.2. Extract a distant drum and cupola from the library's aligned scan."""
import sys
from pathlib import Path
import bpy
import bmesh
from mathutils import Matrix

library = Path(sys.argv[sys.argv.index('--')+1])
source = library / 'architecture/kazan_cathedral_02/kazan_cathedral_02.glb'
target = Path(__file__).resolve().parents[2] / 'game/assets/nevsky/dome.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source.resolve()))
obj, = [o for o in bpy.context.scene.objects if o.type == 'MESH']
obj.data.transform(obj.matrix_world)
obj.parent = None
obj.matrix_world = Matrix.Identity(4)
bm = bmesh.new()
bm.from_mesh(obj.data)
# Avoid residual cars, terrain and scan holes in the arcade.
bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z<28 or v.co.xy.length>19],context='VERTS')
bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                       plane_co=(0,0,31.5),plane_no=(0,0,1),clear_inner=True)
bm.to_mesh(obj.data)
bm.free()
obj.name = 'KazanDrum'
obj.data.update()
for image in bpy.data.images:
    if image.type=='IMAGE':
        image.name='KazanDomeAtlas'
print('DOME',len(obj.data.loop_triangles))
credit = ('Kazanskiy Kafedralniy Sobor #2, SPB by Dmitrii (@pankow), '
          'https://sketchfab.com/3d-models/b608d693abd44c02aa6bb32a9b29a497 '
          'CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ '
          'Cropped, oriented, rescaled and trimmed to the cupola and drum.')
bpy.ops.export_scene.gltf(filepath=str(target),export_format='GLB',export_copyright=credit)
