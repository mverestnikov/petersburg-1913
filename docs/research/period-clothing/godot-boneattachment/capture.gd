extends SceneTree

func _init():
    var actor = (load("res://female-long-skirt-rigged.glb") as PackedScene).instantiate()
    get_root().add_child(actor)
    var sk: Skeleton3D = actor.find_child("Skeleton3D", true, false)
    var ap: AnimationPlayer = actor.find_child("AnimationPlayer", true, false)
    for bone in ["foot_l", "foot_r"]:
        var a=BoneAttachment3D.new(); a.bone_name=bone; sk.add_child(a)
        var m=MeshInstance3D.new(); var s=SphereMesh.new(); s.radius=.12; s.height=.16; m.mesh=s; m.scale=Vector3(1,1.35,.7); m.position=Vector3(0,-.16,.02); a.add_child(m)
    for bone in ["calf_l", "calf_r"]:
        var a=BoneAttachment3D.new(); a.bone_name=bone; sk.add_child(a)
        var m=MeshInstance3D.new(); var c=CylinderMesh.new(); c.top_radius=.085; c.bottom_radius=.105; c.height=.34; m.mesh=c; m.position=Vector3(0,0,-.17); a.add_child(m)
    var cam=Camera3D.new(); cam.position=Vector3(2.2,-4.8,1.1); cam.look_at_from_position(cam.position,Vector3(0,0,.8)); get_root().add_child(cam); cam.current=true
    var light=DirectionalLight3D.new(); light.rotation_degrees=Vector3(-35,-25,0); light.light_energy=1.2; get_root().add_child(light)
    for phase in [0.0,0.5833333]:
        if ap: ap.play("Walk"); ap.seek(phase,true)
        await RenderingServer.frame_post_draw
        cam.get_viewport().get_texture().get_image().save_png("res://captures/front-%s.png" % str(phase).replace(".","_"))
    cam.position=Vector3(4.8,-.3,1.1); cam.look_at_from_position(cam.position,Vector3(0,0,.8))
    if ap: ap.seek(0.5833333,true)
    await RenderingServer.frame_post_draw
    cam.get_viewport().get_texture().get_image().save_png("res://captures/side-0_5833333.png")
    print("CAPTURE_RESULT front_rest front_walk side_walk")
    quit()
