extends SceneTree

func _initialize() -> void:
	await process_frame
	for outfit in 6:
		if not check_stride(outfit):
			quit(1)
			return
	quit()

func check_stride(outfit: int) -> bool:
	var actor := preload("res://scripts/citizen.gd").new()
	actor.outfit=outfit
	root.add_child(actor)
	var skeleton: Skeleton3D = actor.skeleton
	var mesh: MeshInstance3D = skeleton.get_node("Tailored")
	var arrays := mesh.mesh.surface_get_arrays(0)
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var soles: Array[int] = []
	for v in positions.size():
		if positions[v].y<.06: soles.append(v)
	var ids: Array[int] = []
	for i in mesh.skin.get_bind_count():
		ids.append(skeleton.find_bone(mesh.skin.get_bind_name(i)))
		assert(ids[-1]>=0)
	actor.tree.set("parameters/blend_position",1.)
	var height := Vector2(10.,-10.)
	var peaks := Vector2.ZERO
	var interval := actor.library.get_animation("Walk").length/143.
	var last := Vector2.ZERO
	var planted := Vector2i.ZERO
	var flex := Vector2.ZERO
	var chest_offset := 0.
	for frame in 144:
		actor.tree.advance(interval if frame else 0.)
		var hips := (skeleton.get_bone_global_pose(skeleton.find_bone("thigh_l")).origin +
			skeleton.get_bone_global_pose(skeleton.find_bone("thigh_r")).origin) * .5
		var chest := skeleton.get_bone_global_pose(skeleton.find_bone("spine_03")).origin
		chest_offset += (chest.z-hips.z)/144.
		var transforms: Array[Transform3D]=[]
		for i in ids.size():
			transforms.append(skeleton.global_transform*skeleton.get_bone_global_pose(ids[i])*mesh.skin.get_bind_pose(i))
		var low := Vector2(10.,10.)
		for v in soles:
			var p := Vector3.ZERO
			for i in range(v*4,v*4+4):
				p += (transforms[bones[i]]*positions[v])*weights[i]
			var side := 0 if positions[v].x>0 else 1
			low[side]=minf(low[side],p.y)
		var floor_y := minf(low.x,low.y)
		height.x=minf(height.x,floor_y)
		height.y=maxf(height.y,floor_y)
		for side in 2:
			var leg := "_l" if side==0 else "_r"
			var chain: Array[Vector3]=[]
			for name in ["thigh","calf","foot","ball","ball_leaf"]:
				chain.append(skeleton.get_bone_global_pose(skeleton.find_bone(name+leg)).origin)
			peaks[side]=maxf(peaks[side],low[side])
			if low[side]<.006 and frame and chain[2].z<last[side]: planted[side]+=1
			last[side]=chain[2].z
			flex[side]=maxf(flex[side],chain[1].z-(chain[0].z+chain[2].z)*.5)
			if chain[4].z<=chain[2].z or chain[1].z<(chain[0].z+chain[2].z)*.5-.02:
				printerr("Reverse toe or knee ",frame,leg)
				return false
	print("Mean forward chest offset from hip sockets (m): ",chest_offset)
	if absf(chest_offset)>.035:
		return false
	print("Sole bounds ",height," swing ",peaks," planted rearward frames ",planted," knee excursion ",flex)
	# Stop from a full stride. Test each heel and forefoot independently:
	# the lowest vertex alone allows a tiptoe stance to pass.
	actor.blend=1.
	for i in 12:
		actor.move_pose(0.,0.,1./60)
	var worst := 0.
	for frame in 24:
		actor.move_pose(0.,0.,actor.library.get_animation("Idle").length/24.)
		# Compare the side profile against the ankle midpoint in model space.
		var ankles := midpoint(skeleton,"foot")
		var shoulders := midpoint(skeleton,"upperarm") - ankles
		var head := skeleton.get_bone_global_pose(skeleton.find_bone("Head")).origin - ankles
		var hands := midpoint(skeleton,"hand") - ankles
		if absf(shoulders.z)>.04 or absf(head.z)>.1 or hands.z>.14 or hands.y>1.04:
			printerr("Idle balance ", outfit, " ", shoulders, " ",head," ",hands)
			actor.free()
			return false
		var transforms: Array[Transform3D]=[]
		for i in ids.size():
			transforms.append(skeleton.global_transform*skeleton.get_bone_global_pose(ids[i])*mesh.skin.get_bind_pose(i))
		var low := [10.,10.,10.,10.]
		for v in soles:
			if positions[v].z>=-.09 and positions[v].z<=0: continue
			var p := Vector3.ZERO
			for i in range(v*4,v*4+4):
				p += (transforms[bones[i]]*positions[v])*weights[i]
			var region := (2 if positions[v].x>0 else 0)+(1 if positions[v].z>0 else 0)
			low[region]=minf(low[region],p.y)
		for y in low:
			worst=maxf(worst,absf(y))
	print("Stopped heel and forefoot max error ",worst)
	actor.free()
	if worst>.005: return false
	var tolerance := .005
	return height.x > -tolerance and height.y < tolerance and peaks.x<.12 and peaks.y<.12 and peaks.x>.035 and peaks.y>.035 and planted.x>50 and planted.y>50 and flex.x>.1 and flex.y>.1

func midpoint(rig: Skeleton3D, joint: String) -> Vector3:
	var left := rig.get_bone_global_pose(rig.find_bone(joint+"_l")).origin
	var right := rig.get_bone_global_pose(rig.find_bone(joint+"_r")).origin
	return (left+right)*.5
