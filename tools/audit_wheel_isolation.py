"""Read-only wheel-isolation experiment for the audit carriage GLB.

This never edits the source GLB. It reports candidate disk windows and how
many mesh vertices they capture, so a later manual split can be based on
measured geometry rather than a guessed wheel animation.
"""
import bpy, math
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="docs/research/strelka-nevsky/sources/audit-round2/carriage.glb")
mesh_obj = next(o for o in bpy.context.scene.objects if o.type == "MESH" and o.name == "Mesh")
verts = [v.co.copy() for v in mesh_obj.data.vertices]

# Transform used by the isolated preview: Z-up, carriage aligned with X,
# carriage root translated to x=-1.45 and body bottom to z=.30.
root_x = -1.45
root_z = 0.30 - min(v.z for v in verts)
def world(v):
    return Vector((-v.y + root_x, v.x, v.z + root_z))
points = [world(v) for v in verts]

# Four visible wheel centres estimated from the actual rim/spoke circles.
# Two axles along X and two sides along Y; radius is measured from the render.
centres = [Vector((x, y, .30)) for x in (-2.05, -0.92) for y in (-.30, .30)]
print("VERTICES", len(points))
print("SOURCE_MESH", len(mesh_obj.data.polygons), "polygons")
for i, c in enumerate(centres, 1):
    selected = []
    for idx, p in enumerate(points):
        radial = math.hypot(p.x-c.x, p.z-c.z)
        if radial < .43 and abs(p.y-c.y) < .14:
            selected.append(idx)
    if selected:
        bb0 = Vector((min(points[i].x for i in selected), min(points[i].y for i in selected), min(points[i].z for i in selected)))
        bb1 = Vector((max(points[i].x for i in selected), max(points[i].y for i in selected), max(points[i].z for i in selected)))
        print("WHEEL", i, "CENTER", tuple(c), "VERTS", len(selected), "WINDOW_BOUNDS", tuple(bb0), tuple(bb1))
    else:
        print("WHEEL", i, "NO_CANDIDATES")

# Connected components are intentionally reported as a warning only: the
# source has many small decorative components and no semantic wheel objects.
adj = [set() for _ in verts]
for poly in mesh_obj.data.polygons:
    for a in poly.vertices:
        adj[a].update(poly.vertices)
seen = set(); sizes = []
for start in range(len(adj)):
    if start in seen: continue
    todo = [start]; seen.add(start); n = 0
    while todo:
        v = todo.pop(); n += 1
        for u in adj[v]:
            if u not in seen: seen.add(u); todo.append(u)
    sizes.append(n)
print("CONNECTED_COMPONENTS", len(sizes), "LARGEST", sorted(sizes, reverse=True)[:12])
# Test whether the spatial wheel windows align with whole topological pieces.
comp_id = [-1] * len(adj); comps=[]; seen.clear()
for start in range(len(adj)):
    if start in seen: continue
    todo=[start]; seen.add(start); comp=[]
    while todo:
        v=todo.pop(); comp_id[v]=len(comps); comp.append(v)
        for u in adj[v]:
            if u not in seen: seen.add(u); todo.append(u)
    comps.append(comp)
for wi,c in enumerate(centres,1):
    selected={idx for idx,p in enumerate(points) if math.hypot(p.x-c.x,p.z-c.z)<.43 and abs(p.y-c.y)<.14}
    touched={comp_id[idx] for idx in selected}
    leaked=sum(1 for cid in touched for idx in comps[cid] if idx not in selected)
    print("WHEEL",wi,"TOUCHED_COMPONENTS",len(touched),"SELECTED",len(selected),"COMPONENT_VERTS_OUTSIDE_WINDOW",leaked)
print("DECISION", "manual split required: spatial windows are not semantic mesh objects; do not animate source carriage automatically")
