import bpy, os, glob
from mathutils import Vector
root=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
out=os.path.join(root,'docs/research/landmarks-brush/renders'); os.makedirs(out,exist_ok=True)
for f in glob.glob(os.path.join(root,'game/assets/audit/landmarks_brush/*.glb')):
    if os.getenv('ONLY_ASSET') and os.getenv('ONLY_ASSET') not in os.path.basename(f): continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
    close = os.path.basename(f).startswith('brush_')
    pts=[o.matrix_world @ Vector(c) for o in bpy.context.scene.objects if o.type=='MESH' for c in o.bound_box]
    lo=Vector((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts))); hi=Vector((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts))); center=(lo+hi)/2; span=max(hi.x-lo.x,hi.y-lo.y,hi.z-lo.z)
    bpy.ops.object.camera_add(location=center+Vector((span,-span,.55*span))); cam=bpy.context.object
    target=center; cam.data.type='ORTHO'; cam.data.ortho_scale=span*1.35; direction=target-cam.location; cam.rotation_euler=direction.to_track_quat('-Z','Y').to_euler()
    bpy.context.scene.camera=cam
    bpy.ops.object.light_add(type='AREA', location=(4,-8,18)); bpy.context.object.data.energy=1800; bpy.context.object.data.shape='DISK'; bpy.context.object.data.size=10
    bpy.ops.object.light_add(type='AREA', location=(-10,6,8)); bpy.context.object.data.energy=900; bpy.context.object.data.size=8
    bpy.ops.mesh.primitive_plane_add(size=80, location=(0,0,0)); p=bpy.context.object
    m=bpy.data.materials.new('street'); m.diffuse_color=(.16,.17,.18,1); p.data.materials.append(m)
    s=bpy.context.scene; s.render.engine='BLENDER_EEVEE_NEXT'; s.render.resolution_x=700; s.render.resolution_y=500; s.render.resolution_percentage=100
    s.render.filepath=os.path.join(out,os.path.basename(f).replace('.glb','_street.png'))
    s.world=bpy.data.worlds.new('audit_world'); s.world.color=(.08,.1,.14)
    bpy.ops.render.render(write_still=True)
    cam.location=center+Vector((span*0.75,-span*0.8,span*1.5)); direction=target-cam.location; cam.rotation_euler=direction.to_track_quat('-Z','Y').to_euler()
    s.render.filepath=os.path.join(out,os.path.basename(f).replace('.glb','_top.png'))
    bpy.ops.render.render(write_still=True)
    if close:
        cam.location=center+Vector((span*1.6,0,span*.35)); direction=target-cam.location; cam.rotation_euler=direction.to_track_quat('-Z','Y').to_euler()
        s.render.filepath=os.path.join(out,os.path.basename(f).replace('.glb','_front.png'))
        bpy.ops.render.render(write_still=True)
    else:
        # GLB import reverses the authored Y-facing facade; +Y is the visible facade plane after import.
        cam.location=center+Vector((0,span*1.6,0)); direction=target-cam.location; cam.rotation_euler=direction.to_track_quat('-Z','Y').to_euler()
        s.render.filepath=os.path.join(out,os.path.basename(f).replace('.glb','_front.png'))
        bpy.ops.render.render(write_still=True)
        if 'admiralty' in f:
            bpy.ops.object.light_add(type='AREA', location=(0,5,5)); bpy.context.object.data.energy=3000; bpy.context.object.data.size=3
            s.render.filepath=os.path.join(out,'admiralty_passage_light.png'); bpy.ops.render.render(write_still=True)
