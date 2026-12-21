extends SceneTree

func mesh_world_bounds(root: Node) -> AABB:
    var have := false
    var lo := Vector3.ZERO
    var hi := Vector3.ZERO
    for n in root.find_children("*", "MeshInstance3D", true, false):
        var mi := n as MeshInstance3D
        if mi.mesh == null: continue
        var b := mi.get_aabb()
        for x in [b.position.x, b.end.x]:
            for y in [b.position.y, b.end.y]:
                for z in [b.position.z, b.end.z]:
                    var p := mi.global_transform * Vector3(x, y, z)
                    if not have:
                        lo=p; hi=p; have=true
                    else:
                        lo=lo.min(p); hi=hi.max(p)
    return AABB(lo, hi-lo)

func save_and_check(cam: Camera3D, path: String, bg: Color, minimum_height: int):
    await RenderingServer.frame_post_draw
    var image := cam.get_viewport().get_texture().get_image()
    image.save_png(path)
    var minx=image.get_width(); var miny=image.get_height(); var maxx=0; var maxy=0
    for y in image.get_height():
        for x in image.get_width():
            var c=image.get_pixel(x,y)
            if abs(c.r-bg.r)+abs(c.g-bg.g)+abs(c.b-bg.b) > 0.12:
                minx=min(minx,x); maxx=max(maxx,x); miny=min(miny,y); maxy=max(maxy,y)
    var h=maxy-miny+1
    print("PIXEL_BBOX ",path," height=",h)
    if h < minimum_height: printerr("PIXEL_BBOX_TOO_SMALL ",path," height=",h); quit(6)

func _init():
    var actor=(load("res://female-long-skirt-rigged.glb") as PackedScene).instantiate()
    get_root().add_child(actor)
    var sk:Skeleton3D=actor.find_child("Skeleton3D",true,false)
    var ap:AnimationPlayer=actor.find_child("AnimationPlayer",true,false)
    var bounds=mesh_world_bounds(actor)
    var center=bounds.position+bounds.size*.5
    var h=bounds.size.y
    var distance=max(bounds.size.x,bounds.size.z)*4.0+2.0
    var head=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("Head")).origin
    var pelvis=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("pelvis")).origin
    var foot_l=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("foot_l")).origin
    var foot_r=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("foot_r")).origin
    print("AXIS head=",head," pelvis=",pelvis," foot_l=",foot_l," foot_r=",foot_r," WORLD_AABB=",bounds)
    var skirt_mesh:MeshInstance3D=actor.find_child("LongSkirt_Rigged",true,false)
    if skirt_mesh and skirt_mesh.get_surface_override_material_count()>0: print("SKIRT_IMPORTED_MATERIAL ",skirt_mesh.get_active_material(0))
    var env=WorldEnvironment.new(); env.environment=Environment.new(); env.environment.background_mode=Environment.BG_COLOR; env.environment.background_color=Color("#9da6b0"); env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color=Color.WHITE; env.environment.ambient_light_energy=.42; get_root().add_child(env)
    var light=DirectionalLight3D.new(); light.rotation_degrees=Vector3(-35,-25,0); light.light_energy=.38; get_root().add_child(light)
    var cam=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=h*1.25; get_root().add_child(cam); cam.current=true
    cam.position=center+Vector3(0,0,distance); cam.look_at_from_position(cam.position,Vector3(center.x,center.y,center.z))
    if ap: ap.play("Walk"); ap.speed_scale=0.0; ap.seek(0.0,true)
    await save_and_check(cam,"res://captures/front-rest.png",Color("#9da6b0"),250)
    if ap: ap.seek(.5833333,true)
    await save_and_check(cam,"res://captures/front-walk.png",Color("#9da6b0"),250)
    cam.position=center+Vector3(distance,0,0); cam.look_at_from_position(cam.position,Vector3(center.x,center.y,center.z))
    await save_and_check(cam,"res://captures/side-walk.png",Color("#9da6b0"),250)
    var foot_center=(foot_l+foot_r)*.5
    cam.size=max(.65, h*.45); cam.position=foot_center+Vector3(0,.1,distance); cam.look_at_from_position(cam.position,foot_center+Vector3(0,.15,0))
    await save_and_check(cam,"res://captures/footwear-front.png",Color("#9da6b0"),120)
    print("CAPTURE_RESULT clean_then_boots axis_Y_vertical")
    quit()
