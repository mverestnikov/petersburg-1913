import bpy, math, pathlib
from mathutils import Vector

ROOT=pathlib.Path(__file__).resolve().parents[1]
SRC=ROOT/'docs/research/strelka-nevsky/sources/audit-round2'
bpy.ops.wm.read_factory_settings(use_empty=True)

def group(path):
    before=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    return [o for o in bpy.data.objects if o not in before]
def bounds(obs):
    bpy.context.view_layer.update(); d=bpy.context.evaluated_depsgraph_get(); p=[]
    for o in obs:
        e=o.evaluated_get(d)
        if e.type=='MESH':
            m=e.to_mesh(); p += [e.matrix_world@v.co for v in m.vertices]; e.to_mesh_clear()
    return Vector((min(x.x for x in p),min(x.y for x in p),min(x.z for x in p))),Vector((max(x.x for x in p),max(x.y for x in p),max(x.z for x in p)))
horse=group(SRC/'horse.glb'); lo,hi=bounds(horse); root=bpy.data.objects.new('Horse',None); bpy.context.collection.objects.link(root); hs=set(horse)
for o in horse:
    if o.parent not in hs: w=o.matrix_world.copy(); o.parent=root; o.matrix_world=w
s=1.6/max(hi.z-lo.z,1e-6); root.scale=(s,s,s); root.rotation_euler.z=math.pi/2; bpy.context.view_layer.update(); lo,hi=bounds(horse); root.location.z-=lo.z
for o in horse:
    if o.type=='MESH':
        for q in o.material_slots:
            if q.material: q.material.diffuse_color=(.68,.12,.03,1)
arm=next((o for o in horse if o.type=='ARMATURE'),None); act=next((a for a in bpy.data.actions if 'Walk' in a.name),None)
if arm and act: arm.animation_data_create(); arm.animation_data.action=act
rig=bpy.data.objects.new('AuthoredChaiseRig',None); bpy.context.collection.objects.link(rig); root.parent=rig
wood=bpy.data.materials.new('ChaiseWood'); wood.diffuse_color=(.18,.055,.02,1)
iron=bpy.data.materials.new('WheelIron'); iron.diffuse_color=(.08,.04,.02,1)
leather=bpy.data.materials.new('HarnessLeather'); leather.diffuse_color=(.06,.018,.008,1)
def cube(name,loc,scale,mat):
    bpy.ops.mesh.primitive_cube_add(location=loc,scale=scale); o=bpy.context.object; o.name=name; o.data.materials.append(mat); o.parent=rig; return o
cube('OpenBody',(-1.55,0,.58),(.52,.55,.06),wood); cube('Seat',(-1.55,0,.88),(.42,.48,.06),wood); cube('Back',(-1.92,0,1.10),(.06,.48,.28),wood)
radius=.34; hubs=[]
for y in (-.58,.58):
    h=bpy.data.objects.new('IndependentWheelHub',None); bpy.context.collection.objects.link(h); h.location=(-1.55,y,radius); h.parent=rig; hubs.append(h)
    bpy.ops.mesh.primitive_torus_add(major_radius=radius,minor_radius=.035,major_segments=24,minor_segments=8,location=h.location,rotation=(math.pi/2,0,0)); r=bpy.context.object; r.data.materials.append(iron); r.parent=h; r.location=(0,0,0)
    bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=.075,depth=.12,location=h.location,rotation=(math.pi/2,0,0)); a=bpy.context.object; a.data.materials.append(iron); a.parent=h; a.location=(0,0,0)
    for i in range(8):
        ang=2*math.pi*i/8; sp=cube('Spoke',h.location,(radius/2,.018,.018),iron); sp.parent=h; sp.location=(math.cos(ang)*radius/2,0,math.sin(ang)*radius/2); sp.rotation_euler.y=-ang
for y in (-.17,.17): cube('Shaft',(-.35,y,.72),(.70,.018,.018),leather)
bpy.ops.mesh.primitive_plane_add(size=20,location=(0,0,0)); floor=bpy.context.object
bpy.ops.object.light_add(type='AREA',location=(0,4,6)); bpy.context.object.data.energy=1000
bpy.context.view_layer.update(); lo,hi=bounds([o for o in bpy.context.scene.objects if o.type=='MESH' and o!=floor]); hi_phase=hi+Vector((.42,0,0)); c=(lo+hi_phase)/2
bpy.ops.object.camera_add(location=c+Vector((0,-10,2.8))); cam=bpy.context.object; bpy.context.scene.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=max((hi_phase.x-lo.x)*1.25,(hi.z-lo.z)*1.35); cam.rotation_euler=(c+Vector((0,0,.2))-cam.location).to_track_quat('-Z','Y').to_euler()
sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'; sc.display.shading.light='STUDIO'; sc.display.shading.color_type='MATERIAL'; sc.display.shading.show_shadows=True; sc.render.resolution_x=960; sc.render.resolution_y=540
for n in (1,15):
    d=n*.03; rig.location.x=d
    for h in hubs: h.rotation_euler.y=d/radius
    sc.frame_set(n); bpy.context.view_layer.update(); sc.render.filepath=str(SRC/f'alt-chaise-{n:02d}.png'); bpy.ops.render.render(write_still=True)
print('ALT_CHAISE_WHEEL_RADIUS',radius,'CONTACT_Z',radius,'AXIS','Y','PHASES',1,15)
