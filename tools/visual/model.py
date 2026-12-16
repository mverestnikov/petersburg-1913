"""Blender 4.3 factory for Nevsky. Dimensions in metres, Godot axes until export."""
import math
import random
from math import sin, cos, pi, tau
from pathlib import Path
import bpy
from mathutils import Vector as V

OUT = Path(__file__).resolve().parents[2] / "game/assets/nevsky"
OUT.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = random.Random(1913)
both = (-1, 1)
iron = '29252a'
brass = 'c29250'
cream = 'dfc8a4'
wood = '502d25'
stone = 'bda68c'
shadow = '63524c'
glass = '39414f'
materials = {}


def material(name):
    if name not in materials:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        m.use_backface_culling = name != 'foliage'
        p = m.node_tree.nodes.get('Principled BSDF')
        p.inputs['Roughness'].default_value = dict(bronze=.32, glass=.14, wood=.43, enamel=.27).get(name, .81)
        p.inputs['Metallic'].default_value = dict(bronze=.64, enamel=.24, glass=.13).get(name, 0)
        c = m.node_tree.nodes.new('ShaderNodeVertexColor')
        c.layer_name = 'Tints'
        m.node_tree.links.new(c.outputs[0], p.inputs['Base Color'])
        if name in ('lit', 'flame'):
            p.inputs['Emission Color'].default_value = (1, .34, .077, 1)
            p.inputs['Emission Strength'].default_value = .22 if name == 'lit' else 2.2
        materials[name] = m
    return materials[name]


points, faces, paints = [], [], []


def vec(p):
    return p[0], -p[2], p[1]


def add(vertices, polygons, color, mat='stone', smooth=False):
    base = len(points)
    points.extend(map(vec, vertices))
    for poly in polygons:
        faces.append(tuple(base+i for i in poly))
        paints.append((color, mat, smooth))


def object_mesh(name, pivot=(0, 0, 0)):
    # One surface per moving part. At street scale silhouette carries the detail.
    if name in ('Torso','ArmL','ArmR','LegL','LegR'):
        paints[:] = [(c,'cloth',smooth) for c,_,smooth in paints]
    mesh = bpy.data.meshes.new(name)
    origin = V(vec(pivot))
    mesh.from_pydata([V(p)-origin for p in points], [], faces)
    mesh.update()
    assert not mesh.validate(verbose=True)
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(ob)
    ob.location = origin
    slots = list(dict.fromkeys(m for c,m,s in paints))
    for m in slots:
        mesh.materials.append(material(m))
    attr = mesh.color_attributes.new(name='Tints', type='BYTE_COLOR', domain='CORNER')
    uv = mesh.uv_layers.new(name='Metres')
    attr = mesh.color_attributes['Tints']
    for f, (c, m, smooth) in zip(mesh.polygons, paints):
        f.material_index = slots.index(m)
        f.use_smooth = smooth
        rgba = tuple(v/255 for v in bytes.fromhex(c))+(1,)
        axis = max(range(3), key=lambda k: abs(f.normal[k]))
        for i in f.loop_indices:
            x,y,z = points[mesh.loops[i].vertex_index]
            u,v = [(y,z), (x,z), (x,y)][axis]
            uv.data[i].uv = (u*.55, v*.55)
            attr.data[i].color = rgba
    points.clear()
    faces.clear()
    paints.clear()
    return ob


def export(name):
    if faces:
        object_mesh(name)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')), export_format='GLB',
                              export_yup=True, export_animations=False, export_tangents=False)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    bpy.context.view_layer.update()


def loft(rings, color, mat='stone', smooth=True, caps=True):
    n = len(rings[0])
    polys = []
    for row in range(len(rings)-1):
        for i in range(n):
            a = row*n+i
            b = row*n+(i+1)%n
            polys.append((a, a+n, b+n, b))
    add(sum(rings, []), polys, color, mat, smooth)
    if caps:
        add(rings[0], [range(n)], color, mat)
        add(rings[-1], [reversed(range(n))], color, mat)


def turn(x,z,profile,color,mat='stone',n=16,flute=0,smooth=True):
    rings = []
    for y,r,*dims in profile:
        d,dx,dz = (dims+[0,0])[:3] if dims else (r,0,0)
        ring = []
        for i in range(n):
            a = tau*i/n
            k = 1+flute*cos(a*(n//4))
            ring.append((x+dx+r*cos(a)*k,y,z+dz+d*sin(a)*k))
        rings.append(ring)
    loft(rings,color,mat,smooth)


def block(x,y,z,w,h,d,c,m='stone',chamfer=0):
    a,b = w/2,d/2
    r = min(chamfer,a*.9,b*.9)
    outline = [(-a,-b),(a,-b),(a,b),(-a,b)]
    if r:
        outline = [(-a+r,-b),(a-r,-b),(a,-b+r),(a,b-r),(a-r,b),(-a+r,b),(-a,b-r),(-a,-b+r)]
    loft([[(x+i,y+s*h/2,z+j) for i,j in outline] for s in both],c,m,False)


def path(coords,r,c,m='bronze',n=7):
    line = list(map(V,coords))
    rings = []
    normal = None
    for i,p in enumerate(line):
        tangent = (line[min(i+1,len(line)-1)]-line[max(i-1,0)]).normalized()
        if normal is None:
            normal = tangent.orthogonal().normalized()
        v = normal.cross(tangent).normalized()
        normal = tangent.cross(v).normalized()
        radius = r[i] if isinstance(r,list) else r
        rings.append([p+radius*(normal*cos(tau*j/n)+v*sin(tau*j/n)) for j in range(n)])
    loft(rings,c,m)


def sheet(vertices,c,m='cloth'):
    add(vertices,[range(len(vertices))],c,m)
    add(vertices,[reversed(range(len(vertices)))],c,m)


def lettering(label,x,y,z,height,angle=0):
    font = bpy.data.curves.new('Type','FONT')
    font.body = label
    font.font = bpy.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf',check_existing=True)
    font.align_x = 'CENTER'
    font.align_y = 'CENTER'
    font.size = height
    font.resolution_u = 3
    ob = bpy.data.objects.new('Temp',font)
    bpy.context.collection.objects.link(ob)
    deps = bpy.context.evaluated_depsgraph_get()
    evaluated = ob.evaluated_get(deps)
    mesh = evaluated.to_mesh()
    add([(x+p.co.x*cos(angle),y+p.co.y,z-p.co.x*sin(angle)) for p in mesh.vertices],
        [f.vertices[:] for f in mesh.polygons], 'ffda92','enamel')
    evaluated.to_mesh_clear()
    bpy.data.objects.remove(ob,do_unlink=True)


def awning(x, dye):
    # Sewn canvas with sagging ribs and scalloped valance.
    for i in range(10):
        left = x-1.42+i*.284
        c = cream if i%2 else dye
        for j in range(4):
            def at(k,t):
                return left+.284*k, 3.49-.74*t-.09*sin(pi*t)-.028*sin(pi*k), .32+1.6*t
            a,b = j/4,(j+1)/4
            sheet([at(a,0),at(a,.5),at(b,.5),at(b,0)],c)
            sheet([at(a,.5),at(a,1),at(b,1),at(b,.5)],c)
            sheet([at(a,1), (left+.284*a,2.64-.09*sin(pi*a),1.92),
                   (left+.284*b,2.64-.09*sin(pi*b),1.92),at(b,1)],c)
    for s in both:
        path([(x+s*1.39,2,.22),(x+s*1.39,2.73,1.9),(x+s*1.39,3.47,.28)],.022,iron)


def bay(x, books):
    block(x,1.84,-.58,2.94,3.32,.11,'683621','lit')
    if x:
        block(x,1.91,.222,2.66,2.62,.015,'e8c196','pane')
        for side in both:
            block(x+side*1.12,2,-.12,.08,2.69,.06,brass,'bronze')
        for j in range(9):
            block(x-1.2+.3*j,.31,.464,.21,.39,.06,'724a33','wood')
    for s in both:
        block(x+s*1.41,1.9,-.15,.22,3.8,1.24,wood,'wood')
        block(x+s*1.41,1.9,.51,.1,3.7,.04,brass,'bronze')
        block(x+s*1.41,.4,.32,.4,.8,.54,shadow,'stone',.05)
    if x==0:
        block(x,1.36,.1,2.6,2.72,.23,wood,'wood')
        for s in both:
            block(s*.63,1.67,.222,1.01,1.7,.04,'774029','glass')
            block(s*.63,1.67,.25,1.01,1.7,.01,'e8c196','pane')
            for j in range(4):
                block(s*.63,1.04+j*.42,.27,1.03,.026,.027,brass,'bronze')
            block(s*.63,1.67,.27,.034,1.7,.045,wood,'wood')
            block(s*.63,.49,.224,.98,.46,.06,'714131','wood')
            path([(s*.14,.96,.25),(s*.14,1,.36),(s*.14,1.38,.36),(s*.14,1.43,.25)],.028,brass)
        block(0,.08,.54,2.7,.16,.91,stone,'stone',.08)
    else:
        block(x,.31,.06,2.78,.6,.81,wood,'wood')
        for j in range(3):
            y = .63+j*.49
            block(x,y,-.15,2.7,.07,.63,wood,'wood')
            for k in range(17 if books else 9):
                u = x-1.2+k*(.15 if books else .30)
                h = rng.uniform(.21,.41)
                if books:
                    c = rng.choice(['58372a','aa6133','284742','60222b','b99862'])
                    block(u,y+h/2,.065,.132,h,.22,c,'wood')
                    block(u,y+h*.78,.18,.13,.021,.01,brass,'bronze')
                else:
                    turn(u,.02,[(y,.095),(y+h*.66,.09),(y+h*.8,.04),(y+h,.04)],'42543d','glass',8)
                    turn(u,.02,[(y+.06,.096),(y+.16,.096)],cream,'cloth',8)
        for k in both:
            block(x+k*.48,1.96,.28,.064,2.81,.1,wood,'wood')
        path([(x,3.55,-.16),(x,2.48,-.16)],.019,iron)
        turn(x,-.16,[(2.24,.23),(2.38,.17),(2.46,.06)],'fff1b1','flame')
    for y in [.6,2.59,3.41]:
        block(x,y,.31,2.81,.1,.18,wood,'wood')
    if x:
        awning(x,'792f37' if books else '344843')


def window(x,y,grand,lit):
    block(x,y,.03,1.75,2.59,.22,shadow)
    block(x,y,.205,1.49,2.32,.01,'e8c196','pane')
    block(x,y,.16,1.51,2.31,.07,'e1a563' if lit else glass,'lit' if lit else 'glass')
    for s in both:
        block(x+s*.87,y,.21,.17,2.59,.36,stone)
        block(x+s*.763,y,.23,.054,2.32,.11,wood,'wood')
        block(x+s*.955,y,.26,.056,2.61,.22,cream)
        block(x+s*.72,y-1.37,.28,.26,.24,.41,stone,'stone',.06)
        if lit:
            sheet([(x+s*.74,y+1.1,.207),(x+s*.31,y+1.1,.207),
                   (x+s*.55,y-.21,.207),(x+s*.36,y-1.12,.207),(x+s*.74,y-1.12,.207)],'c68c50')
    for h in [-1.22,.47,1.16]:
        block(x,y+h,.234,1.63,.081,.11,wood,'wood')
    block(x,y-.34,.25,.085,1.64,.13,wood,'wood')
    for h,w,d in [(-1.26,2.24,.57),(1.2,2,.43),(1.33,2.14,.55)]:
        block(x,y+h,.24,w,.12,d,cream)
    if grand:
        for i in range(3):
            path([(x-1.17,y+1.33+i*.072,.38),(x,y+1.76+i*.072,.38),
                  (x+1.17,y+1.33+i*.072,.38)],.085,cream if i!=1 else stone,'stone',8)
        block(x,y+1.49,.34,.26,.36,.25,stone,'stone',.04)


def house(books):
    h = 17 if books else 20
    wall = 'b69e89' if books else '9c9991'
    block(0,h/2,-6.43,21,h,11.14,wall,'plaster')
    block(0,h/2+1.92,-.44,21,h-3.84,.9,wall,'plaster')
    for y,w,d in [(3.5,.18,1.65),(4.46,.14,1.65),(4.61,.1,1.4),(7.98,.16,1.26),
                  (h-.58,.15,1.42),(h-.16,.22,1.78),(h+.07,.23,2.09)]:
        block(0,y,-.31,21,w,d,cream)
    for i in range(42):
        block(i*.5-10.23,h-.36,.28,.23,.35,.55,stone)
    for s in both:
        for i in range(int(h/.49)):
            block(s*10.12,.245+i*.49,.04,.74,.46,.56,stone,'stone',.034)
        path([(s*9.67,.1,.59),(s*9.67,.42,.29),(s*9.67,h-.72,.29),(s*9.67,h,.76)],.084,'5b504a')
        block(s*5.25,4,.21,10.15,.86,.54,'302127','wood')
        for y in [3.65,4.35]:
            block(s*5.25,y,.491,10,.035,.04,brass,'bronze')
        title = ('КНИЖНЫЙ МАГАЗИНЪ','ИЗДАНІЯ   •   НОТЫ') if books else ('АПТЕКА','ПАРФЮМЕРІЯ')
        lettering(title[int(s>0)],s*5.25,4,.51,.84)
    if books:
        # Projecting trade sign with a curved wrought iron bracket.
        u=-3.0
        path([(u,4.76,.32),(u,4.76,2.42)],.046,iron)
        path([(u,4.74,.47),(u,5.23,.67),(u,5.05,1.23),(u,4.75,2.23)],.039,iron)
        for k in both:
            path([(u,4.76,1.57+k*.43),(u,4.37,1.57+k*.43)],.018,brass)
        block(u,3.92,1.57,.108,1.21,1.56,brass,'bronze',.034)
        block(u,3.92,1.57,.12,1.12,1.47,'30232a','wood')
        for k in both:
            lettering('КНИГИ',u+k*.068,3.92,1.57,.31,k*pi/2)
            for h1 in [3.58,4.26]:
                block(u+k*.068,h1,1.57,.017,.024,1.06,brass,'bronze')
    for i in range(-3,4):
        x=i*2.94
        bay(x,books)
        for floor in range(4 if books else 5):
            window(x,6.35+floor*3,floor==0 or (floor==1 and i%2==0),rng.random()<.31)
        if abs(i)==2:
            block(x,8.06,.69,2.65,.21,1.47,stone,'stone',.11)
            for k in range(9):
                u=x-1.12+.28*k
                path([(u,8.12,1.34),(u,9.12,1.34)],.02,iron)
                path([(u+.108*sin(t*pi/6),8.64+.32*cos(t*pi/6),1.33) for t in range(13)],.013,iron)
            path([(x-1.21,9.12,0),(x-1.21,9.12,1.35),(x+1.21,9.12,1.35),(x+1.21,9.12,0)],.045,iron)
        for j in range(4):
            block(x,5.86+j*3,-12.04,1.51,2.13,.14,glass,'glass')
    for s in both:
        for i in range(3):
            x=s*(2.25+i*2.96)
            block(x,h+.806,-1.63,1.45,1.31,1.66,wall,'plaster')
            block(x,h+.91,-.781,.99,.87,.07,glass,'glass')
            block(x,h+.91,-.733,.072,.91,.06,stone)
            for k in both:
                sheet([(x,h+1.91,-.42),(x,h+1.91,-3.19),
                       (x+k*.89,h+1.4,-3.19),(x+k*.89,h+1.4,-.42)],'55515a','enamel')
                path([(x,h+1.91,-.42),(x+k*.89,h+1.4,-.42)],.053,'71665d')
            sheet([(x,h+1.9,-.64),(x-.8,h+1.4,-.64),(x+.8,h+1.4,-.64)],stone,'stone')
        for j in range(32):
            u = -10.5+j*21/32
            def roof(x,t):
                return (x,h+.17+2.42*t,-6+s*(1-t)*6.43)
            sheet([roof(u,0),roof(u,1),roof(u+.657,1),roof(u+.657,0)],'3e444b','enamel')
            path([roof(u,0),roof(u,1)],.036,'5c605f','enamel',5)
        block(s*6,h+2,-5.7,1,2.7,1,wall)
        block(s*6,h+3.38,-5.7,1.2,.23,1.2,stone)
    export('books' if books else 'chemist')


house(True)
house(False)


def person(name,coat,accent,hat,dress=False):
    # Height 1.76 m before headwear. Separate objects rotate about hip/shoulder.
    skin='bd8668'
    hair='493328'
    boot='271e20'
    for s in both:
        # Coat vents, piping, back belt and cuffs.
        path([(s*.054,.609,-.217),(s*.047,.75,-.176),(s*.043,.91,-.144),(s*.03,1.04,-.118)],.006,accent,'cloth',5)
        path([(0,1.076,-.12),(s*.102,1.075,-.094),(s*.166,1.075,0)],.017,accent,'cloth',6)

    waist=.133 if dress else .16
    hem=.22 if dress else .58
    turn(0,0,[(hem,.338 if dress else .258,.26 if dress else .199,0,-.025),
              (.75,.218,.173),(.89,.19,.148),(1.08,waist,.116),
              (1.24,.185,.135,0,.009),(1.37,.224,.128),(1.433,.197,.104),
              (1.49,.082,.081)],coat,'cloth',24,.037)
    turn(0,0,[(1.365,.137,.128),(1.46,.107,.095),(1.518,.083,.086)],accent,'cloth')
    turn(0,0,[(1.467,.061,.061),(1.55,.064,.071)],skin,'skin')
    turn(0,0,[(1.524,.043,.052,0,.048),(1.555,.074,.076,0,.033),
              (1.616,.091,.105,0,.014),(1.664,.089,.104,0,.012),
              (1.728,.083,.092),(1.766,.052,.059)],skin,'skin')
    turn(0,-.038,[(1.552,.071,.068),(1.63,.096,.092),(1.699,.095,.114),
                  (1.757,.076,.085),(1.778,.036,.053)],hair,'cloth')
    turn(0,.122,[(1.59,.015,.013),(1.604,.019,.023),(1.647,.008,.003)],skin,'skin',8)
    for s in both:
        turn(.091*s,.003,[(1.58,.009),(1.611,.017),(1.635,.01)],skin,'skin',8)
        path([(.021*s,1.633,.119),(.046*s,1.636,.107),(.06*s,1.632,.096)],.005,hair,'cloth',5)
        path([(.021*s,1.622,.119),(.047*s,1.622,.108)],.004,iron,'cloth',5)
        if not dress:
            path([(0,1.588,.124),(.024*s,1.585,.12),(.05*s,1.575,.107)], [.008,.011,.003],hair,'cloth')
        sheet([(s*.092,1.465,.074),(s*.155,1.386,.104),(s*.105,1.37,.126),
               (s*.14,1.338,.12),(0,1.112,.139)],accent)
        path([(s*.077,1.04,.111),(s*.166,.98,.081)],.01,accent,'cloth')
    path([(-.028,1.573,.114),(0,1.57,.12),(.028,1.573,.114)],.003,'683c36','skin',5)
    if dress:
        turn(0,-.132,[(1.565,.045),(1.62,.08),(1.673,.044)],hair,'cloth')
        turn(0,0,[(1.04,.143,.126),(1.104,.142,.124)],hat,'cloth')
    else:
        path([(0,1.45,.112),(0,1.402,.139),(0,1.24,.154)],[.018,.027,.014],hat,'cloth')
    for j,depth in enumerate([.149,.136,.12,.143,.151]):
        turn(.028,depth,[(1.24-j*.1,.01),(1.257-j*.1,.01)],brass,'bronze',7)
    brim=.223 if dress else .151
    crown=.122 if name=='clerk' else .087
    turn(0,0,[(1.682,brim,brim*1.05),(1.698,brim*1.01,brim*1.06),
              (1.702,.112,.129),(1.7+crown,.105,.114),(1.714+crown,.084,.093)],hat,'cloth',24)
    turn(0,0,[(1.706,.115,.131),(1.738,.113,.126)],accent,'cloth')
    if dress:
        for i in range(3):
            turn(.12,.046*i,[(1.7,.021),(1.735,.042),(1.774,.013)],'a77266','cloth',8)
    object_mesh('Torso')
    for s in both:
        x = .102*s
        turn(x,0,[(.117,.067,.079),(.236,.063,.078),(.39,.075,.09,0,-.014),
                  (.51,.071,.089,0,.011),(.72,.085,.104),(.88,.09,.121)],'34303a','cloth',12)
        turn(x,0,[(.013,.064,.128,0,.045),(.049,.073,.135,0,.044),(.082,.069,.119,0,.036),
                  (.118,.063,.083),(.185,.059,.074)],boot,'wood')
        object_mesh('LegL' if s<0 else 'LegR',(x,.835,0))
        x = .224*s
        turn(x,0,[(.81,.061,.064,s*.038,.072),(.98,.068,.074,s*.03,.036),
                  (1.118,.074,.081,s*.023,-.012),(1.331,.078,.092),
                  (1.405,.067,.081,-s*.014,0),(1.443,.029,.052,-s*.045,0)],coat,'cloth',12)
        turn(x+s*.038,.07,[(.805,.064),( .85,.065)],accent,'cloth',12)
        turn(x+s*.037,.081,[(.686,.025,.036,0,.036),(.754,.043,.058,0,.015),
                             (.829,.036,.044)],boot,'wood',10)
        object_mesh('ArmL' if s<0 else 'ArmR',(x,1.37,0))
    export(name)


person('hero','494052','9e5746','30242c')
person('clerk','433936','292732','24202a')
person('lady','58323d','c4a683','433332',True)
person('walker','79604a','473731','423231')


def carriage():
    wine = '78222a'
    trim = 'ccaa79'

    def hull(profile,c,m='enamel'):
        rings=[]
        for y,length,width in profile:
            ring=[]
            for j in range(32):
                a=tau*j/32
                ring.append(((length-.61)*(1 if cos(a)>0 else -1)+.61*cos(a),y,width*sin(a)))
            rings.append(ring)
        loft(rings,c,m,False)

    hull([(.45,4.76,.97),(.53,5,1.19),(.69,5.04,1.22)],iron)
    hull([(.69,4.98,1.16),(.78,5,1.18),(1.64,5,1.18),(1.71,5,1.2)],wine)
    hull([(1.69,5.03,1.22),(1.78,5.03,1.22)],trim)
    hull([(1.78,4.97,1.15),(3.04,4.97,1.15)],'bb8c51','pane')
    block(0,3.036,0,9.21,.096,2.22,'e4ad6a','lit')
    block(0,1.737,0,9.2,.052,2.28,wood,'wood')
    for s in both:
        block(0,1.93,.85*s,7.44,.38,.12,'704630','wood')
        for i in range(6):
            block(0,1.8+i*.055,.94*s,7.44,.034,.05,'ab7756','wood')
        block(s*3.86,2.35,0,.098,1.4,2.31,wood,'wood')
        block(s*3.923,2.39,0,.036,.89,1.53,'b27d47','lit')
        for j in range(-2,3):
            block(s*3.96,2.39,j*.31,.07,.91,.05,wood,'wood')
    for i,x in enumerate([-3.1,-1.45,-.66,1.33,2.98]):
        z = (-1 if i%2 else 1)*.58
        turn(x,z,[(1.7,.21,.17),(2.09,.217,.138),(2.24,.148,.098),(2.26,.084,.085)],'443635','cloth',10)
        turn(x,z,[(2.227,.061),(2.332,.106),(2.426,.089)],'b3845c','skin',10)
        turn(x,z,[(2.378,.167),(2.408,.178),(2.41,.11),(2.51,.1)],iron,'cloth',12)
    turn(4.29,0,[(1.74,.224),(2.29,.19),(2.37,.095)],'363339','cloth')
    turn(4.29,0,[(2.34,.073),(2.46,.113),(2.59,.094)],'b28464','skin')
    turn(4.29,0,[(2.55,.152),(2.57,.16),(2.65,.122)],iron,'cloth')
    block(4.74,1.9,0,.17,.34,1.24,wood,'wood')
    for j in range(-3,4):
        turn(j,0,[(2.76,.087),(2.88,.141),(2.97,.081)],'fff1cb','flame')
    hull([(3.04,5,1.19),(3.24,5.04,1.21)],cream)
    hull([(3.22,5.16,1.32),(3.32,5.18,1.34),(3.49,5.04,1.1),(3.56,4.86,.68)],'373039')
    hull([(3.53,4.21,.69),(3.88,4.21,.69)],'714938','wood')
    hull([(3.85,4.32,.82),(3.94,4.32,.82),(4.05,4.24,.61),(4.09,4,.12)],'413a40')
    for s in both:
        for i in range(9):
            x=(i-4)*.861
            block(x,2.94,s*1.162,.789,.11,.056,'a57646','lit')
            block(x,2.83,s*1.208,.795,.061,.067,wood,'wood')
            block(x,1.222,s*1.18,.78,.712,.051,'5c1e26','wood')
            block(x,1.222,s*1.21,.705,.64,.029,wine,'enamel')
            block(x,3.713,s*.69,.761,.164,.059,glass,'glass')
            if i%3==1:
                # Interior seat backs visible below the transom.
                block(x,1.93,s*1.201,.62,.21,.03,'744332','wood',.012)
        for i in range(10):
            block((i-4.5)*.861,2.39,s*1.2,.091,1.39,.09,trim,'wood',.016)
        for y in [.81,1.621,3.115]:
            block(0,y,s*1.228,7.92,.032,.035,brass,'bronze')
        for end in both:
            x=end*4.3
            block(x,1.188,s*1.22,.81,.82,.055,iron,'enamel')
            block(x,.405,s*1.26,.98,.12,.43,iron,'bronze')
            for k in both:
                path([(x+k*.39,.73,s*1.256),(x-k*.39,1.633,s*1.256)],.033,trim)
                path([(x+k*.391,.69,s*1.264),(x+k*.391,2.93,s*1.264)],.032,brass)
            z=s*.77
            x=end*2.39
            path([(x,.412,z-.11),(x,.412,z+.11)],.406,iron,'bronze',24)
            path([(x,.412,z+s*.11),(x,.412,z+s*.131)],.28,shadow,'bronze',20)
            block(x,.414,s*.984,1.38,.29,.21,iron,'bronze',.054)
            for k in range(4):
                path([(x-.62,.32+k*.035,s*1.1),(x,.25+k*.035,s*1.1),(x+.62,.32+k*.035,s*1.1)],.023,'735d48')
        for j in range(-2,3):
            a=j*pi/8
            path([(s*(4.39+.61*cos(a)),1.71,1.18*sin(a)),
                  (s*(4.39+.61*cos(a)),3.16,1.18*sin(a))],.049,cream,'wood')
        for y in [.81,1.62,2.85,3.126]:
            path([(s*(4.39+.65*cos(j*pi/16)),y,1.216*sin(j*pi/16)) for j in range(-8,9)],.033,brass)
        for j in range(9):
            block(-3.64+j*.91,3.61,s*.724,.067,.37,.09,trim,'wood')
        # Destination box, painted fleet numerals, sprung buffer and brass headlight.
        block(4.79*s,3.64,0,.24,.68,.78,wood,'wood',.041)
        block(4.924*s,3.64,0,.041,.56,.67,'43211c','wood')
        lettering('5',4.955*s,3.63,0,.62,s*pi/2)
        lettering('124',5.04*s,1.458,0,.31,s*pi/2)
        path([(s*4.93,1.01,0),(s*5.15,1.01,0)],.159,brass,'bronze',20)
        path([(s*5.154,1.01,0),(s*5.18,1.01,0)],.126,'fff2bf','flame',20)
        for h in [.26,.37,.48]:
            path([(s*(4.97+.19*cos(j*pi/8)),h,.96*sin(j*pi/8)) for j in range(-4,5)],.043,iron)
        path([(.38,4.1,s*.45),(-1.3,5.75,s*.39),(-2.01,6.53,s*.74)],.04,iron)
        path([(-.41,4.08,s*.4),(-1.3,5.75,s*.39)],.028,iron)
        for j in range(12):
            x=j*.63-3.46
            path([(x,3.35,s*1.297),(x,3.515,s*1.077),(x,3.56,s*.68)],.016,'756757')
    path([(-2.01,6.53,-.83),(-2.01,6.53,.83)],.04,iron)
    export('car')


def lantern():
    turn(0,0,[(0,.3),(.11,.3),(.14,.265),(.22,.261),(.27,.226),(.76,.19),
              (.89,.226),(.92,.208),(1,.151),(1.11,.141),(1.17,.169),(1.22,.114),
              (3.77,.079),(3.82,.122),(3.89,.105),(4.06,.1),(4.12,.154),
              (4.22,.087),(4.94,.056),(5.27,.078),(5.56,.014)],iron,'bronze',24,.045)
    for y,r in [(.2,.272),(.86,.226),(1.15,.174),(3.84,.132),(4.11,.151)]:
        turn(0,0,[(y-.013,r),(y+.016,r)],brass,'bronze')
    for s in both:
        x=.89*s
        path([(0,3.92,0),(.21*s,4.14,0),(.44*s,4.34,0),(.74*s,4.32,0),
              (x,4.42,0),(x,4.69,0)],.046,iron)
        for scale,base in [(.22,4.14),(.135,4.54)]:
            path([(s*(.355+scale*(1-k/31)*sin(.43*k)),base+scale*(1-k/31)*cos(.43*k),0)
                  for k in range(24)],.021,iron)
        turn(x,0,[(4.37,.043),(4.47,.123),(4.58,.12),(4.63,.196)],iron,'bronze')
        turn(x,0,[(4.62,.177),(5.31,.307)],'ffe8a6','flame',6,0,False)
        for j in range(6):
            a=j*pi/3
            path([(x+.181*cos(a),4.61,.181*sin(a)),(x+.312*cos(a),5.33,.312*sin(a))],.019,iron)
        turn(x,0,[(5.29,.34),(5.36,.34),(5.4,.258),(5.54,.122),(5.57,.14),
                  (5.6,.062),(5.68,.084),(5.77,.014)],iron,'bronze',12)
        turn(x,0,[(5.31,.35),(5.34,.35)],brass,'bronze')
    export('lamp')


carriage()
lantern()


def crown(p,size,flower=False):
    # A spray of folded leaf clusters around a light-permeable core.
    palette = ['313e2a','526031','656838','7c7840','46512c','5a622e']
    for i in range(58):
        a = i*2.399
        h = rng.uniform(-.97,.97)
        r = math.sqrt(1-h*h)
        axis = V((r*cos(a),h,r*sin(a)))
        q = p+axis*size*rng.uniform(.25,1.08)
        color = rng.choice(palette[:3] if h<-.13 else palette[1:])
        if flower and i%6==0:
            color=rng.choice(['ac829b','d7b6bb','8d6284'])
        side = axis.orthogonal().normalized()*size*rng.uniform(.098,.191)
        end = axis.cross(side)
        vertices=[q+.18*size*axis]
        for j in range(11):
            b=tau*j/11
            vertices.append(q+(side*cos(b)+end*sin(b))*(1.12 if j%2 else .57))
        add(vertices,[(0,1+j,1+(j+1)%11) for j in range(11)],color,'foliage',True)


def planting(tree):
    bark = '493a33'
    if tree:
        path([(0,0,0),(.09,.9,0),(-.08,1.91,.04),(.11,3.54,.12),
              (0,5.6,-.18),(.34,7.53,0)],[.24,.17,.14,.12,.082,.021],bark,'wood',11)
        for i in range(11):
            a = i*2.4
            base = V((0,2.1+i*.36,.05))
            d = V((sin(a),0,cos(a)))
            elbow = base+d*rng.uniform(.58,1.16)+V((0,1.29,0))
            tip = elbow+d*(1.64-.114*i)+V((0,1.21,0))
            path([base,elbow,tip],[.106,.075,.026],bark,'wood')
            for j in both:
                twig=tip+V((j*.74*cos(a),rng.uniform(.4,1.12),-j*.74*sin(a)))
                path([elbow,tip.lerp(elbow,.3),twig],[.054,.031,.009],bark,'wood',5)
                crown(twig,rng.uniform(.91,1.38))
        crown(V((0,7.6,0)),1.37)
    else:
        for i in range(5):
            p=V((sin(i*2.4)*.43,rng.uniform(.46,.93),cos(i*2.4)*.37))
            path([(0,0,0),p],[.038,.016],bark,'wood',5)
            crown(p,.57,True)
    export('linden' if tree else 'lilac')


def corinthian():
    # A shallow entasis, 24 flutes, two tiers of folded acanthus and volutes.
    block(0,.84,0,1.76,.39,1.76,shadow,'stone',.055)
    turn(0,0,[(1,.846),(1.095,.864),(1.17,.82),(1.2,.731),(1.28,.72),
              (1.32,.81),(1.42,.823),(1.48,.748)],stone,n=32)
    turn(0,0,[(1.47,.695),(3.48,.687),(7.7,.637),(12.47,.524)],'b6a48f',n=96,flute=.036)
    turn(0,0,[(12.42,.55),(12.5,.588),(12.58,.543),(12.8,.567),
              (13.43,.715),(13.58,.857),(13.73,.844)],'9a876e',n=32)
    for i in range(16):
        a=i*pi/8
        forward=V((cos(a),0,sin(a)))
        side=V((-sin(a),0,cos(a)))
        height=12.49+.32*(i%2)
        u=V((0,height,0))
        rings=[]
        for y,r,w in [(0,.54,.07),(.24,.647,.18),(.47,.719,.156),(.56,.85,.092),(.51,.89,.021)]:
            center=u+forward*r+V((0,y,0))
            rings.append([center+side*w,center+forward*.057,center-side*w,center-forward*.035])
        loft(rings,cream,'stone',False)
        if i%2==0:
            path([forward*(.75+.17*cos(j*.46)*(1-j/21))+V((0,13.43+.17*sin(j*.46)*(1-j/21),0))
                  for j in range(19)],.043,stone,'stone',5)
    for y,r in [(13.72,.91),(13.85,.873),(13.96,.955)]:
        block(0,y,0,r*2,.128,r*2,cream,'stone',.125)
    export('capital')


def cornice():
    # Wedge edges meet on radial planes of adjacent 7.5 degree bays.
    for y,h,depth,c in [(14.09,.21,7.02,cream),(14.26,.15,6.94,stone),
                        (14.43,.19,7.09,cream),(14.99,.96,6.86,stone),
                        (15.5,.13,7.04,cream),(15.81,.18,7.17,stone),
                        (16,.22,7.38,cream),(16.21,.2,7.27,stone),
                        (16.38,.19,7.45,cream),(16.55,.19,7.49,'486265')]:
        rings=[]
        for t in both:
            rings.append([(s*(27.184-z)*math.tan(pi/48),y+t*h/2,z)
                          for s,z in [(-1,-depth),(1,-depth),(1,depth),(-1,depth)]])
        loft(rings,c,'stone',False)
    for side in both:
        z=side*6.92
        span=2*(27.184-z)*math.tan(pi/48)
        for y,d in [(16.69,.55),(17.36,.63)]:
            block(0,y,z,span,.17,d,cream)
        for i in range(8):
            x=span*((i+.5)/8-.5)
            block(x,15.662,z+side*.135,.157,.211,.32,stone)
            turn(x,z,[(16.76,.112),(16.84,.086),(16.98,.11),(17.16,.057),(17.28,.106)],stone,n=8)
        block(0,17,z,.37,.69,.52,stone)
        for i in range(4):
            block((i-1.5)*span/4,15,z,.25,.64,.19,cream)
    export('entablature')


planting(True)
planting(False)
corinthian()
cornice()


def pediment():
    # Tympanum and gilt rays on the north front. Coordinates are local to the drum.
    for z in [25,32.15]:
        sheet([(-19.42,16.3,z),(19.42,16.3,z),(0,21.08,z)],stone,'stone')
    for y,r,h,c in [(26.8,18.22,.19,shadow),(27.1,18.24,.31,cream),
                    (27.6,17.78,.14,cream),(28.52,17.42,.27,shadow),
                    (28.77,17.54,.18,cream),(30.68,17,.14,shadow),
                    (31.46,17.12,.18,cream)]:
        turn(0,0,[(y,r),(y+h,r)],c,n=96)
    front=32.61
    sheet([(-19.42,16.62,front),(19.42,16.62,front),(0,21.08,front)],stone,'stone')
    for s in both:
        for i in range(3):
            path([(0,20.72+i*.24,front+.16),(19.54*s,16.34+i*.24,front+.16)],
                 .148,cream if i!=1 else shadow,'stone',7)
    for i in range(61):
        a=pi*i/60
        ray=V((cos(a),sin(a),0))
        centre=V((0,17.1,front+.066))
        length=(3.42-.26*(i%3))/(sin(a)+.32*abs(cos(a)))
        path([centre+.65*ray,centre+length*ray],[.062,.019],'d9ab57','bronze',5)
    path([(-1.12,17.12,front+.15),(0,18.89,front+.15),(1.12,17.12,front+.15),
          (-1.12,17.12,front+.15)],.105,'f4c368','bronze')
    for y,h,depth,c in [(14.58,.22,.59,cream),(14.8,.14,.53,stone),
                        (15.36,.98,.44,'92765f'),(16.02,.16,.66,stone),(16.43,.22,.91,cream)]:
        block(0,y,32.4,39.6,h,depth,c)
    for j in range(-32,33):
        block(.604*j,16.23,32.76,.29,.26,.31,cream)
    # Low north roof behind the pediment. Rise towards the circular drum
    # instead of exposing the tall rectangular wall of the old blockout.
    copper='45575a'
    for s in both:
        for i in range(16):
            def roof(j,z):
                t=j/16
                return (s*20.3*t,17.35+4.4*(1-t*t)+.34*(25-z),z)
            sheet([roof(i,25),roof(i+1,25),roof(i+1,-1),roof(i,-1)],copper,'stone')
            path([roof(i,25),roof(i,-1)],.067,'71807b','stone',6)
            sheet([roof(i,25),roof(i+1,25),(s*20.3*(i+1)/16,16,25),
                   (s*20.3*i/16,16,25)],stone,'stone')
        sheet([(s*19.7,16.3,25),(s*19.7,17.35,25),
               (s*19.7,26.19,-1),(s*19.7,16.3,-1)],stone,'stone')
        path([(s*20,17.4,25),(s*20,26.24,-1)],.32,copper,'stone')
        for x in [12,15.7,19]:
            turn(s*x,25.15,[(1,1),(1.6,.94),(2,.79),(14,.64),(14.4,.74),
                             (15,1),(15.25,1.04)],stone,n=48,flute=.044)
    for y,h,d,c in [(15.4,.31,1.1,cream),(16,.9,.81,stone),(16.6,.2,1.32,cream),
                    (17,.52,1.67,stone),(17.31,.16,1.8,copper)]:
        block(0,y,25,40.5,h,d,c)
    for i in range(-27,28):
        block(i*.72,16.76,25.74,.35,.32,.45,cream)
    # Recessed fanlight with continuous archivolts.
    def arc(r,z):
        return [(r*cos(i*pi/48),9.2+r*.59*sin(i*pi/48),z) for i in range(49)]
    sheet(arc(9.6,25.39),glass,'stone')
    for radius,width,c in [(9.62,.29,stone),(9.99,.16,cream),(5,.07,cream)]:
        path(arc(radius,25.57),width,c,'stone')
    for end in arc(9.5,25.57)[::4]:
        path([(0,9.2,25.57),end],.076,cream,'stone')
    block(0,9.17,25.55,20,.34,.68,cream)
    turn(0,0,[(24,17.9),(25.7,17.9),(26,18.3),(26.42,18.3),(26.56,17.9),
              (28.2,16.8),(28.4,17),(28.71,17),(28.9,16.6),(30.75,16.6),
              (31,16.93),(31.38,16.93),(31.54,16.42),(32.2,15.5)],stone,n=96)
    for j in range(64):
        a=tau*j/64
        turn(16.52*cos(a),16.52*sin(a),[(28.85,.32),(29,.38),(30.6,.28),
             (30.84,.41)],cream,n=8)
    export('pediment')


pediment()


def pavilion():
    # End gates share the colonnade's mouldings and fluted order.
    for s in both:
        z=5*s
        block(0,7,z,3.18,13.8,3.7,shadow,'stone',.14)
        for i in range(16):
            block(0,1.93+i*.76,z,3.3,.739,3.8,stone if i%3 else 'c2ab90','stone',.06)
        for y,w,h in [(1,5.9,.55),(1.4,5.66,.25),(13.66,5.54,.34)]:
            block(0,y,z,w,h,4.71,cream,'stone',.12)
    for y,h,w,c in [(14,.26,6.12,stone),(14.24,.22,6.38,cream),(14.47,.22,6.14,shadow),
                    (15.08,1.03,5.97,stone),(15.66,.14,6.4,cream),(15.94,.42,6.38,shadow),
                    (16.22,.19,6.86,cream),(16.44,.24,7,stone),(16.63,.18,7.18,cream),
                    (17.21,1,6.46,stone),(17.83,.24,6.84,cream),(18.04,.2,7,stone),
                    (18.2,.15,7.12,'465b5c')]:
        block(0,y,0,w,h,w+8,c,'stone',.066)
    for side in both:
        for i in range(-13,14):
            block(3.24*side,15.92,i*.53,.34,.33,.24,cream)
        for i in range(-5,6):
            block(i*.53,15.92,7.24*side,.24,.33,.34,cream)
        for i in range(-6,7):
            block(3.02*side,15.07,i*1.04,.18,.72,.33,cream)
            block(3.24*side,17.22,i*1.08,.12,.87,.17,cream)
        for i in range(-2,3):
            block(i*1.04,15.07,7.02*side,.33,.72,.18,cream)
            block(i*1.08,17.22,7.24*side,.17,.87,.12,cream)
    export('pavilion')


pavilion()


def cupola():
    # Dimensions in metres. The scan is a proportion reference only.
    teal='374f54'
    edge='657e79'
    gold='d5a350'
    def ring(y,r,h,c,m='stone'):
        turn(0,0,[(y,r),(y+h,r)],c,m,80)
    turn(0,0,[(31.4,16),(31.8,16),(32.4,14.6),(33,14.4),(33.6,13),
              (34.2,12.87),(46.3,12.87),(47.6,13.7),(48.5,13.7)],'887564',n=80)
    for y,r,h,c in [(31.92,15.92,.17,shadow),(32.18,15.38,.26,cream),
                    (33,14.67,.26,stone),(33.44,14.32,.37,cream),
                    (45.82,14.47,.37,stone),(46.21,14.71,.19,cream),
                    (46.44,14.25,.78,'897362'),(47.2,14.65,.18,cream),
                    (47.67,14.96,.21,stone),(48,15.15,.24,cream)]:
        ring(y,r,h,c)
    ring(48.24,15.34,.19,teal,'enamel')
    for i in range(20):
        a=tau*i/20
        def local(dx,y,r):
            return (r*cos(a)-dx*sin(a),y,r*sin(a)+dx*cos(a))
        # Tall recessed lights and stepped stone architraves.
        for w,y,t,r,c,m in [(1.48,34.2,44.82,12.9,stone,'stone'),
                            (1.29,34.45,44.54,13,shadow,'stone'),
                            (1.08,34.7,44.36,13.05,'2f3440','glass')]:
            sheet([local(x,v,r) for x,v in [(-w,y),(w,y),(w,t),(-w,t)]],c,m)
        for x in [-1.23,0,1.23]:
            path([local(x,34.6,13.12),local(x,44.48,13.12)],
                 .09 if x else .05,stone if x else brass,'stone',5)
        for y in [37.1,41.8,44.4]:
            path([local(-1.16,y,13.12),local(1.16,y,13.12)],.055,brass,'bronze',5)
        b=a+pi/20
        turn(13.45*cos(b),13.45*sin(b),[(33.77,.84),(34.08,.84),(34.22,.69),
             (34.39,.76),(34.58,.65),(44.55,.52),(44.73,.63),(44.89,.56),
             (45.53,.81),(45.64,.92),(45.86,.92)],'c8b296',n=32,flute=.03)
        for j in range(5):
            q=a+tau*j/100
            turn(14.55*cos(q),14.55*sin(q),[(47.37,.19),(47.7,.19)],stone,n=6)
        # Copper dormer surrounds and gold finials above the cornice.
        oval=[local(1.08*cos(j*tau/24),50.31+1.36*sin(j*tau/24),14.31) for j in range(25)]
        sheet(oval[:-1],'242b38','glass')
        path(oval,.17,edge,'enamel',7)
        path([local(0,48.55,14.39),local(0,51.57,14.39)],.066,brass,'bronze',5)
        path([local(-1,50.34,14.39),local(1,50.34,14.39)],.056,brass,'bronze',5)
        turn(14.22*cos(a),14.22*sin(a),[(48.44,1.32),(48.78,1.15)],teal,'enamel',12)
        # Raised meridional seams follow the shell, ending beneath the lantern.
        path([(r*cos(b),y,r*sin(b)) for y,r in shell],[.23-.13*j/(len(shell)-1)
             for j in range(len(shell))],edge,'enamel',7)
    turn(0,0,shell,teal,'enamel',80)
    turn(0,0,[(63,3.8),(63.6,3.85),(63.86,3.14),(64.12,2.52),(64.28,2.46),
              (64.75,1.29),(65.18,1.33),(65.63,.69)],edge,'enamel',40)
    turn(0,0,[(65.5,.51),(66,.82),(66.62,.86),(67.12,.49),(67.42,.27)],gold,'bronze',24)
    path([(0,67,0),(0,71.5,0)],.15,'f6cf73','enamel',10)
    path([(-1.34,69.88,0),(1.34,69.88,0)],.144,'f6cf73','enamel',10)
    export('dome')


shell=[(48.36,14.21)]+[(48.4+15.54*sin(i*.083),14.19*cos(i*.083)) for i in range(17)]
cupola()
