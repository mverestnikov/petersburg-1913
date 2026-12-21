import bpy, os, glob
from mathutils import Vector
root=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
out=os.path.join(root,'docs/research/landmarks-brush/renders'); os.makedirs(out,exist_ok=True)
for f in glob.glob(os.path.join(root,'game/assets/audit/landmarks_brush/*.glb')):
    if 'brush_two' not in f: continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
    bpy.ops.object.camera_add(location=(18,-24,13)); cam=bpy.context.object
    target=Vector((0,0,4)); direction=target-cam.location; cam.rotation_euler=direction.to_track_quat('-Z','Y').to_euler()
    bpy.context.scene.camera=cam
    bpy.ops.object.light_add(type='AREA', location=(4,-8,18)); bpy.context.object.data.energy=1800; bpy.context.object.data.shape='DISK'; bpy.context.object.data.size=10
    bpy.ops.object.light_add(type='AREA', location=(-10,6,8)); bpy.context.object.data.energy=900; bpy.context.object.data.size=8
    bpy.ops.mesh.primitive_plane_add(size=80, location=(0,0,0)); p=bpy.context.object
    m=bpy.data.materials.new('street'); m.diffuse_color=(.16,.17,.18,1); p.data.materials.append(m)
    s=bpy.context.scene; s.render.engine='BLENDER_EEVEE_NEXT'; s.render.resolution_x=700; s.render.resolution_y=500; s.render.resolution_percentage=100
    s.render.filepath=os.path.join(out,os.path.basename(f).replace('.glb','.png'))
    s.world=bpy.data.worlds.new('audit_world'); s.world.color=(.08,.1,.14)
    bpy.ops.render.render(write_still=True)
