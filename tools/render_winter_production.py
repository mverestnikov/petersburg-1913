import bpy, os
from mathutils import Vector
root=os.path.abspath(os.path.join(os.path.dirname(__file__),'..')); f=os.path.join(root,'game/assets/audit/landmarks_brush/winter_palace_1913_redwall_production.glb'); out=os.path.join(root,'docs/research/landmarks-brush/renders')
for label,offset in [('front_minus_y',(0,-1.6,0)),('front_plus_y',(0,1.6,0)),('threequarter_minus_y',(1.0,-1.0,.55)),('threequarter_plus_y',(-1.0,1.0,.55))]:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f); pts=[o.matrix_world@Vector(c) for o in bpy.context.scene.objects if o.type=='MESH' for c in o.bound_box]; lo=Vector((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts))); hi=Vector((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts))); center=(lo+hi)/2; span=max(hi.x-lo.x,hi.y-lo.y,hi.z-lo.z)
    bpy.ops.object.camera_add(location=center+Vector(offset)*span); cam=bpy.context.object; cam.data.type='ORTHO'; cam.data.ortho_scale=span*1.35; cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.camera=cam
    bpy.ops.object.light_add(type='AREA', location=(4,-8,18)); bpy.context.object.data.energy=1800; bpy.context.object.data.size=10
    s=bpy.context.scene; s.render.engine='BLENDER_EEVEE_NEXT'; s.render.resolution_x=700; s.render.resolution_y=500; s.render.resolution_percentage=100; s.world=bpy.data.worlds.new('production_world'); s.world.color=(.08,.1,.14); s.render.filepath=os.path.join(out,'winter_production_'+label+'.png'); bpy.ops.render.render(write_still=True)
