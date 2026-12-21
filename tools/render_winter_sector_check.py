import bpy, os
from mathutils import Vector
root=os.path.abspath(os.path.join(os.path.dirname(__file__),'..')); out=os.path.join(root,'docs/research/landmarks-brush/renders')
paths=[('sector_delta','game/assets/audit/landmarks_brush/winter_palace_1913_redwall_sector_delta.glb'),('sector_redwall','game/assets/audit/landmarks_brush/winter_palace_1913_redwall_sector.glb')]
for label,rel in paths:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.join(root,rel))
    pts=[o.matrix_world@Vector(c) for o in bpy.context.scene.objects if o.type=='MESH' for c in o.bound_box]; lo=Vector((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts))); hi=Vector((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts))); center=(lo+hi)/2; span=max(hi.x-lo.x,hi.y-lo.y,hi.z-lo.z)
    bpy.ops.object.camera_add(location=center+Vector((0,-span*1.6,0))); cam=bpy.context.object; cam.data.type='ORTHO'; cam.data.ortho_scale=span*1.35; cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.camera=cam
    bpy.ops.object.light_add(type='AREA', location=(4,-8,18)); bpy.context.object.data.energy=1800; bpy.context.object.data.size=10
    s=bpy.context.scene; s.render.engine='BLENDER_EEVEE_NEXT'; s.render.resolution_x=700; s.render.resolution_y=500; s.render.resolution_percentage=100; s.world=bpy.data.worlds.new('sector_check'); s.world.color=(.08,.1,.14); s.render.filepath=os.path.join(out,'winter_'+label+'_check.png'); bpy.ops.render.render(write_still=True)
