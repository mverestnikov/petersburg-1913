import bpy, os, colorsys
src='/tmp/winter-palace-mint.glb'; root=os.path.abspath(os.path.join(os.path.dirname(__file__),'..')); out=os.path.join(root,'game/assets/audit/landmarks_brush')
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src)
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH'); me=obj.data; base=me.materials[0]
tex=next(n.image for n in base.node_tree.nodes if n.type=='TEX_IMAGE' and n.image)
orig=base.copy(); orig.name='Mint_original_CC0_untouched'
red=base.copy(); red.name='Redwall_sector_hue_corrected'
redtex=tex.copy(); redtex.name='diffuse_redwall_duplicate'; pix=list(redtex.pixels); w,h=redtex.size
for i in range(0,len(pix),4):
    r,g,b,a=pix[i:i+4]
    if g>r*1.04 and g>b*1.02 and g>.12:
        _,s,v=colorsys.rgb_to_hsv(r,g,b); pix[i:i+3]=colorsys.hsv_to_rgb(.015,s*.86,v)
redtex.pixels=pix; redtex.pack()
for n in red.node_tree.nodes:
    if n.type=='TEX_IMAGE' and n.image==tex: n.image=redtex
me.materials.clear(); me.materials.append(orig); me.materials.append(red)
zs=[(obj.matrix_world@v.co).z for v in me.vertices]; lo,hi=min(zs),max(zs); low=lo+(hi-lo)*.08; high=lo+(hi-lo)*.65; chosen=[]
for p in me.polygons:
    c=obj.matrix_world@p.center; n=obj.matrix_world.to_3x3()@p.normal
    if low<c.z<high and abs(n.z)<.18 and abs(n.y)>.92 and -6<c.x<0: p.material_index=1; chosen.append(p.index)
    else: p.material_index=0
print('selected_faces',len(chosen),'texture',w,h)
for o in bpy.context.scene.objects: o.select_set(o.type=='MESH')
bpy.context.view_layer.objects.active=obj
bpy.ops.export_scene.gltf(filepath=os.path.join(out,'winter_palace_1913_redwall_sector.glb'), export_format='GLB', use_selection=True)
delta=red.copy(); delta.name='DELTA_selected_redwall_face_set'; delta.use_nodes=True; delta.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(1.0,.75,.02,1)
me.materials[1]=delta
bpy.ops.export_scene.gltf(filepath=os.path.join(out,'winter_palace_1913_redwall_sector_delta.glb'), export_format='GLB', use_selection=True)
