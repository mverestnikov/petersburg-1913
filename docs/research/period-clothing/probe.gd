extends SceneTree

const JOINTS: Array[String] = ["foot_l", "foot_r", "calf_l", "calf_r"]


func boot_part(toe: bool) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	if toe:
		var sphere: SphereMesh = SphereMesh.new()
		sphere.radius = 0.12
		sphere.height = 0.16
		sphere.radial_segments = 16
		sphere.rings = 8
		part.mesh = sphere
		part.scale = Vector3(1.0, 1.35, 0.7)
		part.position = Vector3(0.0, -0.16, 0.02)
	else:
		var shaft: CylinderMesh = CylinderMesh.new()
		shaft.top_radius = 0.085
		shaft.bottom_radius = 0.105
		shaft.height = 0.34
		shaft.radial_segments = 16
		part.mesh = shaft
		part.position = Vector3(0.0, 0.0, -0.17)
	return part


func _init() -> void:
	await process_frame
	var scene: PackedScene = load("res://female-long-skirt-rigged.glb") as PackedScene
	if scene == null:
		printerr("Import the GLB with godot --headless --editor --import first.")
		quit(2)
		return
	var actor: Node = scene.instantiate()
	root.add_child(actor)
	var skeleton: Skeleton3D = actor.find_child("Skeleton3D", true, false) as Skeleton3D
	var player: AnimationPlayer = actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not skeleton or not player or not player.has_animation("Walk"):
		printerr("Missing skeleton or Walk")
		quit(3)
		return
	var attachments: Array[BoneAttachment3D] = []
	for bone: String in JOINTS:
		var index: int = skeleton.find_bone(bone)
		if index < 0:
			printerr("Missing bone ", bone)
			quit(4)
			return
		var attachment: BoneAttachment3D = BoneAttachment3D.new()
		skeleton.add_child(attachment)
		attachment.bone_idx = index
		attachment.add_child(boot_part(bone.begins_with("foot_")))
		attachments.append(attachment)

	player.speed_scale = 0.0
	player.play("Walk")
	player.seek(0.0, true)
	await process_frame
	var start: Array[Vector3] = []
	for part: BoneAttachment3D in attachments:
		start.append(part.global_position)
	var length: float = player.current_animation_length
	player.seek(length / 2.0, true)
	await process_frame
	for i: int in attachments.size():
		var delta: Vector3 = attachments[i].global_position - start[i]
		print("SAMPLE bone=", JOINTS[i], " delta=", delta)
		if not delta.is_finite() or delta.is_zero_approx():
			printerr("No valid motion on ", JOINTS[i])
			quit(5)
			return
	print("RESULT attachments=", attachments.size(), " walk_length=", length)
	quit()
