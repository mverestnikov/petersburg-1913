import bpy, math, pathlib
from mathutils import Vector, Quaternion

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / 'docs/research/strelka-nevsky/sources/audit-round2'
bpy.ops.wm.read_factory_settings(use_empty=True)

def import_group(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    return [o for o in bpy.data.objects if o not in before]

def world_bounds(objects):
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    pts=[]
    for ob in objects:
        ev=ob.evaluated_get(deps)
        if ev.type != 'MESH': continue
        mesh=ev.to_mesh()
        try:
            pts.extend([ev.matrix_world @ v.co for v in mesh.vertices])
        finally:
            ev.to_mesh_clear()
    if not pts: return Vector((0,0,0)),Vector((0,0,0))
    return Vector((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts))), Vector((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts)))

horse = import_group(SRC/'horse.glb')
hmin,hmax=world_bounds(horse)
print('HORSE_EVALUATED_BOUNDS_BEFORE',tuple(hmin),tuple(hmax),'HEIGHT',hmax.z-hmin.z)
for ob in horse:
    if ob.type == 'MESH':
        for slot in ob.material_slots:
            if slot.material:
                slot.material.diffuse_color = (0.7, 0.12, 0.03, 1.0)
root=bpy.data.objects.new('HorseNormalized',None); bpy.context.collection.objects.link(root)
# Preserve the imported armature/mesh hierarchy. Only parent imported roots,
# retaining each object's world matrix; do not flatten the skinned rig.
horse_set=set(horse)
for ob in horse:
    if ob.parent not in horse_set:
        world=ob.matrix_world.copy(); ob.parent=root; ob.matrix_world=world
hmin,hmax=world_bounds(horse); height=max(hmax.z-hmin.z,1e-6)
root.scale=Vector((1.6/height,1.6/height,1.6/height))
bpy.context.view_layer.update(); hmin,hmax=world_bounds(horse)
root.location.z -= hmin.z
bpy.context.view_layer.update(); hmin,hmax=world_bounds(horse)
print('HORSE_EVALUATED_BOUNDS_AFTER',tuple(hmin),tuple(hmax),'HEIGHT',hmax.z-hmin.z)

carriage=import_group(SRC/'carriage.glb')
carroot=bpy.data.objects.new('CarriageRoot',None); bpy.context.collection.objects.link(carroot)
for ob in carriage: ob.parent=carroot
# The source carriage is already upright; its long axis is local Y. Rotate
# both assets so the horse's nose and the carriage axle line run along +X.
carroot.rotation_euler.z=math.pi/2
carroot.location.x=1.75

# Explicit harness and wheel hubs, parented to the same moving rig.
rig=bpy.data.objects.new('MovingRig',None); bpy.context.collection.objects.link(rig)
root.rotation_euler.z=math.pi/2
root.parent=rig; carroot.parent=rig
wood=bpy.data.materials.new('Harness'); wood.diffuse_color=(.2,.05,.02,1)
# Two shafts meet the carriage body; their rear ends sit inside its front face.
for y in (-.38,.38):
    bpy.ops.mesh.primitive_cube_add(location=(1.0,y,.78),scale=(.82,.025,.025)); o=bpy.context.object; o.data.materials.append(wood); o.parent=rig
wheel_objs=[]
# The source has no usable wheel meshes; add one correctly scaled axle pair,
# rather than four oversized cylinders. Their disk normal stays along Y.
for y in (-.52,.52):
    bpy.ops.mesh.primitive_cylinder_add(vertices=32,radius=.30,depth=.10,location=(1.72,y,.30),rotation=(math.pi/2,0,0)); o=bpy.context.object; o.data.materials.append(wood); o.parent=rig; wheel_objs.append(o)

# Drive the actual imported armature action and record a leg pose delta.
armatures=[o for o in horse if o.type=='ARMATURE']
walk=next((a for a in bpy.data.actions if 'Walk' in a.name),None)
pose_delta=0.0
if armatures and walk:
    arm=armatures[0]; arm.animation_data_create(); arm.animation_data.action=walk
    bpy.context.scene.frame_set(1); bpy.context.view_layer.update()
    a0=arm.pose.bones.get('FrontLowerLeg.L'); m0=a0.matrix.copy() if a0 else None
    bpy.context.scene.frame_set(15); bpy.context.view_layer.update()
    a1=arm.pose.bones.get('FrontLowerLeg.L'); pose_delta=(a1.matrix.translation-m0.translation).length if a0 and a1 else 0.0
    print('WALK_ACTION',walk.name,'LEG_POSE_DELTA',pose_delta)

bpy.ops.mesh.primitive_plane_add(size=20, location=(0,0,0)); fo=bpy.context.object; fo.name='floor'
bpy.ops.object.light_add(type='AREA',location=(0,5,6)); bpy.context.object.data.energy=1200; bpy.context.object.data.size=5
bpy.context.view_layer.update()
all_mesh=[o for o in bpy.context.scene.objects if o.type=='MESH' and o.name!='floor']
bmin,bmax=world_bounds(all_mesh); center=(bmin+bmax)*.5
bpy.ops.object.camera_add(location=center+Vector((7,-9,4.5))); cam=bpy.context.object; bpy.context.scene.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=max((bmax.x-bmin.x)*1.25,(bmax.z-bmin.z)*1.35)
def aim(): cam.rotation_euler=(center+Vector((0,0,0.25))-cam.location).to_track_quat('-Z','Y').to_euler()
aim()
scene=bpy.context.scene; scene.render.engine='BLENDER_WORKBENCH'; scene.render.resolution_x=960; scene.render.resolution_y=540; scene.render.resolution_percentage=100
scene.display.shading.light='STUDIO'; scene.display.shading.color_type='MATERIAL'; scene.display.shading.show_shadows=True
for n in (1,15):
    traveled=n*.03
    rig.location.x=traveled
    for w in wheel_objs:
        # Cylinder local Z is the disk normal. Keep that normal along world Y
        # and spin around the hub axis in local space.
        w.rotation_mode='QUATERNION'
        w.rotation_quaternion=Quaternion((1,0,0),math.pi/2) @ Quaternion((0,0,1),traveled/.30)
    scene.frame_set(n); bpy.context.view_layer.update()
    scene.render.filepath=str(SRC/f'audit-evaluated-{n:02d}.png'); bpy.ops.render.render(write_still=True)
