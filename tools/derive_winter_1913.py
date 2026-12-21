import bpy, os
src='/tmp/winter-palace-mint.glb'; out=os.path.abspath('game/assets/audit/landmarks_brush/winter_palace_1913_derived.glb')
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src)
mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
def material(name,color):
    m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(*color,1); return m
brick=material('1913_red_brick',(0.38,0.055,0.028))
trim=material('light_stone_decor',(0.78,0.68,0.50))
roof=material('dark_copper_roof',(0.16,0.12,0.08))
mesh.data.materials.clear()
for m in (brick,trim,roof): mesh.data.materials.append(m)
zs=[(mesh.matrix_world @ v.co).z for v in mesh.data.vertices]; lo,hi=min(zs),max(zs); h=hi-lo
for p in mesh.data.polygons:
    c=mesh.matrix_world @ p.center; n=mesh.matrix_world.to_3x3() @ p.normal
    if n.z>0.45 and c.z>lo+h*.72: p.material_index=2
    elif p.area < 0.00015: p.material_index=1
    else: p.material_index=0
for o in bpy.context.scene.objects: o.select_set(o.type=='MESH')
bpy.context.view_layer.objects.active=mesh
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=True)
print(out)
