import bpy, math, os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
OUT = os.path.join(ROOT, 'game/assets/audit/landmarks_brush')
os.makedirs(OUT, exist_ok=True)

def mat(name, color):
    m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); return m
stone=mat('warm_stone',(0.55,0.43,0.28)); pale=mat('pale_stucco',(0.72,0.61,0.43)); dark=mat('tram_iron',(0.06,0.07,0.065)); wood=mat('tram_wood',(0.28,0.12,0.045)); glass=mat('tram_windows',(0.12,0.24,0.27)); copper=mat('oxidized_copper',(0.22,0.10,0.045))

def cube(n, loc, scale, material, bevel=0):
    bpy.ops.mesh.primitive_cube_add(location=loc); o=bpy.context.object; o.name=n; o.scale=scale; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(material)
    if bevel:
        mod=o.modifiers.new('small_soft_edges','BEVEL'); mod.width=bevel; mod.segments=2
    return o
def prism(n, loc, width, depth, height, material):
    verts=[(-width/2,-depth/2,0),(width/2,-depth/2,0),(width/2,depth/2,0),(-width/2,depth/2,0),(0,-depth/2,height),(0,depth/2,height)]
    faces=[(0,1,2,3),(0,4,5,3),(1,2,5,4),(0,1,4),(3,2,5)]
    me=bpy.data.meshes.new(n); me.from_pydata(verts,[],faces); me.materials.append(material); o=bpy.data.objects.new(n,me); bpy.context.collection.objects.link(o); o.location=loc; return o
def cyl(n, loc, r, depth, material, verts=12, rot=None):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot or (0,0,0)); o=bpy.context.object; o.name=n; o.data.materials.append(material); return o
def sphere(n, loc, scale, material):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, location=loc); o=bpy.context.object; o.name=n; o.scale=scale; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(material); return o
def roof_profile(n, length, material):
    yz=[(-1.02,2.25),(-.92,2.48),(-.55,2.68),(0,2.78),(.55,2.68),(.92,2.48),(1.02,2.25)]
    verts=[(-length/2,y,z) for y,z in yz]+[(length/2,y,z) for y,z in yz]
    faces=[tuple(range(7)),tuple(range(7,14))]+[(i,i+1,7+i+1,7+i) for i in range(6)]
    me=bpy.data.meshes.new(n); me.from_pydata(verts,[],faces); me.materials.append(material); o=bpy.data.objects.new(n,me); bpy.context.collection.objects.link(o); return o
def arch_ring(n, y, base, outer, inner, depth, material, steps=12):
    verts=[]
    for yy in (-depth/2,depth/2):
        for r in (outer,inner):
            for i in range(steps+1):
                a=math.pi*i/steps; verts.append((r*math.cos(a), y+yy, base+r*math.sin(a)))
    faces=[]; nside=2*(steps+1)
    for side in (0,1):
        off=side*nside; faces.append(tuple(off+i for i in range(steps+1))); faces.append(tuple(off+steps+1+i for i in range(steps,-1,-1)))
    for i in range(steps):
        faces.append((i,i+1,nside+i+1,nside+i)); faces.append((steps+1+i,steps+1+i+1,nside+steps+1+i+1,nside+steps+1+i))
    me=bpy.data.meshes.new(n); me.from_pydata(verts,[],faces); me.materials.append(material); o=bpy.data.objects.new(n,me); bpy.context.collection.objects.link(o); return o
def export(name, objects):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects: o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,name+'.glb'), export_format='GLB', use_selection=True)

def bourse():
    a=[]
    a += [cube('Bourse_main',(0,0,4),(7,5,4),stone,0.15), cube('Bourse_podium',(0,0,0.7),(8,6,0.7),pale)]
    for x in range(-6,7,2):
        a.append(cyl('Bourse_column',(x,-5.2,4),.38,7.2,pale,16)); a.append(cyl('Bourse_column',(x,5.2,4),.38,7.2,pale,16))
    a += [cube('Bourse_entablature',(0,0,8.5),(7.5,5.5,.45),pale), prism('Bourse_fronton',(0,-5.65,8.9),6.4,.35,2.2,pale), cube('Bourse_roof',(0,0,9.5),(6.6,4.7,.6),copper), cube('Bourse_roof_ridge',(0,0,10.25),(5.6,.22,.18),copper), prism('Bourse_roof_end',(0,0,10.0),5.8,8.0,.75,copper)]
    for z in (0.15,0.45,0.75): a.append(cube('Bourse_stair',(0,-6.0,z),(4.0,0.35,0.12),pale))
    for x in (-4,-2,0,2,4):
        a.append(cube('Bourse_window',(x,-5.12,4),(0.45,.08,1.3),dark)); a.append(cube('Bourse_window',(x,5.12,4),(0.45,.08,1.3),dark))
    export('bourse_blockout',a)

def admiralty():
    gold=mat('Admiralty_gold',(0.72,0.42,0.08))
    a=[cube('Admiralty_wing_left',(-6,0,4),(6,2.3,4),pale,0.1), cube('Admiralty_wing_right',(6,0,4),(6,2.3,4),pale,0.1), cube('Admiralty_gate_left',(-1.8,0,5),(1.2,2.7,5),pale), cube('Admiralty_gate_right',(1.8,0,5),(1.2,2.7,5),pale), arch_ring('Admiralty_semicircular_tunnel',0,4.2,2.0,1.35,2.8,pale), cube('Admiralty_tower_shaft',(0,0,11.1),(2.2,2.4,1.7),pale), cube('Admiralty_tier1',(0,0,13.5),(3.7,3.2,.8),pale), cube('Admiralty_tier2',(0,0,15.2),(2.7,2.5,.75),pale)]
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=.75, radius2=.18, depth=5.2, location=(0,0,19.0)); sp=bpy.context.object; sp.name='Admiralty_faceted_golden_spire'; sp.data.materials.append(gold); a += [sp, sphere('Admiralty_spire_finial',(0,0,21.7),(.25,.25,.35),gold)]
    for x in range(-11,12,2):
        a.append(cube('Admiralty_window',(x,-2.35,4),(0.42,.06,1.1),dark)); a.append(cube('Admiralty_window',(x,2.35,4),(0.42,.06,1.1),dark))
    for z in (2,4,6): a.append(cube('Admiralty_central_window',(0,-2.79,z),(0.65,.06,.8),dark))
    for z in (2,4,6):
        for x in (-8,-6,-4,4,6,8): a.append(cube('Admiralty_upper_window',(x,-2.4,z),(0.30,.06,.72),dark))
    a += [cube('Admiralty_entablature_left',(-6,0,8.3),(5.8,2.6,.35),stone), cube('Admiralty_entablature_right',(6,0,8.3),(5.8,2.6,.35),stone), cube('Admiralty_dome',(0,0,14),(1.5,1.5,1.0),copper)]
    export('admiralty_blockout',a)

def brush_tram():
    steel=mat('Brush_steel',(0.16,0.15,0.13)); wood_light=mat('Brush_oiled_wood',(0.30,0.20,0.12)); lamp=mat('Brush_lamp_glass',(0.70,0.62,0.42))
    a=[cube('Brush_body',(0,0,1.4),(3.0,1.0,.85),wood_light,.12), cube('Brush_lower',(0,0,.7),(2.8,.95,.35),steel), roof_profile('Brush_barrel_roof',6.0,steel), cube('Brush_roof_cornice_front',(0,-1.02,2.28),(3.05,.055,.08),steel), cube('Brush_roof_cornice_back',(0,1.02,2.28),(3.05,.055,.08),steel)]
    for x in (-1.9,1.9):
        a += [cyl('Brush_wheel',(x,-.95,.40),.48,.18,dark,16,(math.pi/2,0,0)), cyl('Brush_wheel',(x,.95,.40),.48,.18,dark,16,(math.pi/2,0,0)), cyl('Brush_axle',(x,0,.40),.10,2.0,steel,12,(math.pi/2,0,0)), cube('Brush_truck_frame',(x,0,.62),(.48,.82,.10),steel)]
    for x in (-1.8,-.9,0,.9,1.8):
        a += [cube('Brush_window',(x,-1.02,1.6),(.3,.05,.45),glass), cube('Brush_window',(x,1.02,1.6),(.3,.05,.45),glass)]
        a += [cube('Brush_window_frame_top',(x,-1.08,2.12),(.34,.04,.04),dark), cube('Brush_window_frame_bottom',(x,-1.08,1.08),(.34,.04,.04),dark)]
    for x in (-3.05,3.05):
        a += [cube('Brush_end_window',(x,0,1.62),(.05,.42,.34),glass), cube('Brush_end_door',(x,0,1.05),(.06,.52,.52),wood_light), cube('Brush_end_panel_left',(x,-.72,1.25),(.06,.18,.65),wood_light), cube('Brush_end_panel_right',(x,.72,1.25),(.06,.18,.65),wood_light)]
        for y in (-.82,.82): a.append(cyl('Brush_platform_post',(x,y,1.35),.045,.8,steel,10))
        a.append(cyl('Brush_platform_rail',(x,0,1.72),.045,2.0,steel,10,(math.pi/2,0,0)))
    a += [cyl('Brush_trolley_pole',(0,0,4.0),.06,3.2,dark,10,(0.35,0,0)), sphere('Brush_front_lantern',(3.18,0,2.18),(.18,.18,.24),lamp), cube('Brush_front_platform',(3.25,0,.95),(.35,1.05,.12),wood_light), cube('Brush_rear_platform',(-3.25,0,.95),(.35,1.05,.12),wood_light)]
    export('brush_two_axle_tram_blockout',a)

def winter_palace():
    red=mat('historical_red_brick',(0.42,0.075,0.045)); white=mat('winter_stone_trim',(0.82,0.72,0.55))
    a=[cube('Winter_main',(0,0,5),(10,2.2,5),red,.08), cube('Winter_central',(0,0,8),(3.0,2.5,3),red), cube('Winter_portico',(0,-2.7,5.2),(3.4,.45,2.7),red), cube('Winter_pediment',(0,-3.2,10),(3.6,.25,1.1),white), cube('Winter_cornice',(0,0,10.3),(10.5,2.5,.3),white), cube('Winter_balustrade',(0,-2.45,10.9),(9.5,.18,.35),white)]
    for level,z in enumerate((2.2,5.0,7.7)):
        for x in range(-9,10,2):
            w=.36 if level<2 else .30
            a.append(cube('Winter_window_level%d'%level,(x,-2.28,z),(w,.06,.72),white)); a.append(cube('Winter_window_back_level%d'%level,(x,2.28,z),(w,.06,.72),white))
    for x in (-8,-6,-4,-2,2,4,6,8):
        a.append(cube('Winter_pilaster',(x,-2.48,5),(.12,.12,4.8),white))
    for x in (-1.4,1.4): a.append(cube('Winter_portico_column',(x,-3.25,6),(.22,.22,2.4),white))
    export('winter_palace_redbrick_blockout',a)

bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
bourse(); bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
admiralty(); bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
brush_tram()
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
winter_palace()
