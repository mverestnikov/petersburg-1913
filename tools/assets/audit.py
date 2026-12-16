import bpy, json, pathlib
from mathutils import Vector

report = {}
for path in sorted(pathlib.Path("build/originals").glob("*/*/*.gltf")):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path.resolve()))
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    assert meshes and all(o.data.uv_layers and o.data.materials for o in meshes)
    assert all(im.size[0] for im in bpy.data.images)
    coords = list(zip(*(o.matrix_world @ Vector(v) for o in meshes for v in o.bound_box)))
    report[path.parent.parent.name] = dict(
        dimensions_xyz_blender_m=[round(max(axis)-min(axis), 4) for axis in coords],
        triangles=sum(len(o.data.loop_triangles) for o in meshes),
        meshes=len(meshes), materials=len(bpy.data.materials))
pathlib.Path("build/audit.json").write_text(json.dumps(report, indent=2))
