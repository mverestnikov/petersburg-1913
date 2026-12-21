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
                    if not have: lo=p; hi=p; have=true
                    else: lo=lo.min(p); hi=hi.max(p)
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
    print("PIXEL_BBOX ",path," x=",minx,"..",maxx," y=",miny,"..",maxy," height=",h)
    if h < minimum_height: printerr("PIXEL_BBOX_TOO_SMALL ",path," height=",h); quit(6)

func _init():
    var actor=(load("res://female-long-skirt-rigged.glb") as PackedScene).instantiate(); get_root().add_child(actor)
    var sk:Skeleton3D=actor.find_child("Skeleton3D",true,false); var ap:AnimationPlayer=actor.find_child("AnimationPlayer",true,false)
    for bone in ["foot_l","foot_r"]:
        var a=BoneAttachment3D.new(); a.bone_name=bone; sk.add_child(a)
        var m=MeshInstance3D.new(); var s=SphereMesh.new(); s.radius=.12;s.height=.16;m.mesh=s;m.scale=Vector3(1,1.35,.7);m.position=Vector3(0,-.16,.02);a.add_child(m)
    for bone in ["calf_l","calf_r"]:
        var a=BoneAttachment3D.new(); a.bone_name=bone; sk.add_child(a)
        var m=MeshInstance3D.new(); var c=CylinderMesh.new();c.top_radius=.085;c.bottom_radius=.105;c.height=.34;m.mesh=c;m.position=Vector3(0,0,-.17);a.add_child(m)
    var env=WorldEnvironment.new(); env.environment=Environment.new(); env.environment.background_mode=Environment.BG_COLOR; env.environment.background_color=Color("#d9dde2"); env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color=Color("#ffffff"); env.environment.ambient_light_energy=0.8; get_root().add_child(env)
    var light=DirectionalLight3D.new(); light.rotation_degrees=Vector3(-35,-25,0);light.light_energy=.65;get_root().add_child(light)
    var bounds=mesh_world_bounds(actor); var center=bounds.position+bounds.size*.5; var h=bounds.size.z; var distance=max(bounds.size.x,bounds.size.y)*4.0+2.0
    print("WORLD_AABB ",bounds," center=",center," height=",h)
    var cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=h*1.25;get_root().add_child(cam);cam.current=true
    if ap: ap.play("Walk")
    cam.position=Vector3(center.x,center.y-distance,center.z);cam.look_at_from_position(cam.position,center)
    if ap: ap.seek(0.0,true)
    await save_and_check(cam,"res://captures/front-rest.png",Color("#d9dde2"),250)
    if ap: ap.seek(.5833333,true)
    await save_and_check(cam,"res://captures/front-walk.png",Color("#d9dde2"),250)
    cam.position=Vector3(center.x+distance,center.y,center.z);cam.look_at_from_position(cam.position,center)
    await save_and_check(cam,"res://captures/side-walk.png",Color("#d9dde2"),250)
    cam.size=.85;var foot_target=Vector3(center.x,center.y,0.28);cam.position=Vector3(center.x,center.y-distance,foot_target.z);cam.look_at_from_position(cam.position,foot_target)
    await save_and_check(cam,"res://captures/footwear-front.png",Color("#d9dde2"),120)
    print("CAPTURE_RESULT front-rest front-walk side-walk footwear-front")
    quit()
