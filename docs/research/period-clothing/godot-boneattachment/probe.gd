extends SceneTree

func _init():
    var ps := load("res://female-long-skirt-rigged.glb") as PackedScene
    if ps == null:
        printerr("LOAD_FAILED")
        quit(2)
        return
    var actor := ps.instantiate()
    get_root().add_child(actor)
    var skeleton: Skeleton3D = actor.find_child("Skeleton3D", true, false)
    var player: AnimationPlayer = actor.find_child("AnimationPlayer", true, false)
    if skeleton == null:
        printerr("SKELETON_NOT_FOUND")
        quit(3)
        return
    var names := []
    for i in skeleton.get_bone_count():
        names.append(skeleton.get_bone_name(i))
    print("BONES foot_l=", names.has("foot_l"), " foot_r=", names.has("foot_r"), " count=", names.size())
    var created := 0
    for bone in ["foot_l", "foot_r"]:
        var idx := skeleton.find_bone(bone)
        if idx < 0: continue
        var attachment := BoneAttachment3D.new()
        attachment.name = "BootAttachment_" + bone
        attachment.bone_name = bone
        skeleton.add_child(attachment)
        var boot := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(0.22, 0.34, 0.11)
        boot.mesh = mesh
        boot.position = Vector3(0.0, -0.04, -0.04)
        attachment.add_child(boot)
        created += 1
        print("ATTACH ", bone, " index=", idx, " local_offset=", boot.position)
    await process_frame
    var anim := player.get_animation("Walk") if player else null
    if anim == null:
        printerr("WALK_NOT_FOUND")
        quit(4)
        return
    if player:
        player.play("Walk")
        player.seek(0.0, true)
    await process_frame
    var rest_pos := []
    for n in ["BootAttachment_foot_l", "BootAttachment_foot_r"]:
        rest_pos.append(actor.find_child(n, true, false).global_position)
    if player: player.seek(0.5833333, true)
    await process_frame
    for i in 2:
        var node = actor.find_child(["BootAttachment_foot_l", "BootAttachment_foot_r"][i], true, false)
        print("SAMPLE phase=0.583333 bone=", ["foot_l", "foot_r"][i], " rest=", rest_pos[i], " walk=", node.global_position, " delta=", node.global_position-rest_pos[i])
    print("RESULT attachments=", created, " walk_length=", anim.length)
    quit(0 if created == 2 else 5)
