import bpy, os, colorsys
src='/tmp/winter-palace-mint.glb'; root=os.path.abspath(os.path.join(os.path.dirname(__file__),'..')); out=os.path.join(root,'game/assets/audit/landmarks_brush/winter_palace_1913_redwall_production.glb')
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src)
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH'); me=obj.data; base=me.materials[0]; tex=next(n.image for n in base.node_tree.nodes if n.type=='TEX_IMAGE' and n.image)
orig=base.copy(); orig.name='Mint_original_CC0_untouched'; red=base.copy(); red.name='Redwall_all_facades_hue_corrected'
redtex=tex.copy(); redtex.name='diffuse_redwall_production_duplicate'; pix=list(redtex.pixels)
for i in range(0,len(pix),4):
    r,g,b,a=pix[i:i+4]
    if g>r*1.04 and g>b*1.02 and g>.12:
        _,s,v=colorsys.rgb_to_hsv(r,g,b); pix[i:i+3]=colorsys.hsv_to_rgb(.015,s*.86,v)
redtex.pixels=pix; redtex.pack()
for n in red.node_tree.nodes:
    if n.type=='TEX_IMAGE' and n.image==tex: n.image=redtex
me.materials.clear(); me.materials.append(orig); me.materials.append(red)
zs=[(obj.matrix_world@v.co).z for v in me.vertices]; lo,hi=min(zs),max(zs); low=lo+(hi-lo)*.08; high=lo+(hi-lo)*.65; selected=0
for p in me.polygons:
    c=obj.matrix_world@p.center; n=obj.matrix_world.to_3x3()@p.normal
    exterior=(abs(n.y)>.92 or abs(n.x)>.92)
    if low<c.z<high and exterior: p.material_index=1; selected+=1
    else: p.material_index=0
for o in bpy.context.scene.objects: o.select_set(o.type=='MESH')
bpy.context.view_layer.objects.active=obj; bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=True)
print(out,'selected_faces',selected,'total_faces',len(me.polygons))
