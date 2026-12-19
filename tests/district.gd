extends SceneTree

var game: Node3D
var failures := 0

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label, " ",game.player.position)
	if not ok: failures+=1

func _initialize() -> void:
	run.call_deferred()

func travel(world: Vector3, metres: float) -> void:
	var basis: Basis = game.camera.basis
	var forward := Vector3(basis.z.x,0,basis.z.z).normalized()
	var stick := Vector2(world.dot(basis.x),world.dot(forward))
	for i in roundi(metres*12):
		await physics_frame
		game.walk(stick,true,1./60)

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	var k: Transform3D = game.kazan_frame
	var s: Transform3D = game.singer_frame
	check(game.camera.current and game.hero.is_visible_in_tree(),"active camera and hero")
	var start: Vector3 = game.player.position
	await travel(game.camera.basis.x,2.)
	check((game.player.position-start).dot(game.camera.basis.x)>1.95,"screen right")
	game.player.position = s*Vector3(10,.15,4)
	await travel(-s.basis.z,8)
	var p: Vector3 = s.affine_inverse()*game.player.position
	check(p.z>.6 and p.z<1.2,"Singer shop wall")
	game.player.position = k*Vector3(0,.15,40)
	await travel(-k.basis.z,11)
	p=k.affine_inverse()*game.player.position
	check(p.z<29.2 and p.y>.98,"climb through central column gap")
	await travel(-k.basis.z,6)
	p=k.affine_inverse()*game.player.position
	check(p.z>25.4 and p.z<26,"portico entrance wall")
	await travel(k.basis.z,15)
	p=k.affine_inverse()*game.player.position
	check(p.z>39.8 and p.y<.2,"descend to square")
	game.player.position = k*Vector3(2.06,.15,40)
	await travel(-k.basis.z,12)
	p=k.affine_inverse()*game.player.position
	check(p.z>32 and p.z<33,"column blocks player")
	game.player.position = Vector3(90,.15,20)
	await travel(Vector3.RIGHT,25)
	check(game.player.position.x<106 and game.player.position.x>91,"canal edge")
	game.player.position = Vector3(100,.15,-130)
	await travel(Vector3.RIGHT,48)
	check(game.player.position.x>147,"cross bridge")
	game.player.position=start
	for target: Vector3 in [Vector3(108,0,-133), Vector3(69,0,-143), Vector3(66,0,-112), k*Vector3(0,0,39), k*Vector3(0,0,29)]:
		var offset: Vector3 = target-game.player.position
		offset.y=0
		await travel(offset.normalized(),offset.length())
		print("route ",target,game.player.position)
	check(game.player.position.distance_to(k*Vector3(0,1.005,29))<.4,"walk from Singer to landing")
	# Approach along the passage axis, rotate across it, then exit.
	game.player.position=Vector3(140,.03,-14.4)
	check(game.vault_weight(Vector3(1,0,.22))>.99,"along vault")
	check(game.vault_weight(Vector3.FORWARD)<.01,"sideways near vault")
	game.player.position=start
	check(game.vault_weight(Vector3.RIGHT)<.01,"open street")
	game.follow=start
	for preset in [0,2,3,4,1]:
		game.choose_view(preset)
		for frame in 60:
			game._physics_process(1./60)
		check(absf(game.width-game.VIEWS[preset].y)<.05,"smooth zoom %d"%preset)
		check(game.camera.is_position_in_frustum(start+Vector3.UP*1.8) and game.camera.is_position_in_frustum(start),"full silhouette")
		if preset==game.ROOFTOP:
			check(game.camera.position.y>30,"camera above roofs")
	var skeleton: Skeleton3D=game.actor.skeleton
	var knee := skeleton.find_bone("calf_l")
	var idle_knee := skeleton.get_bone_pose_rotation(knee)
	await travel(game.camera.basis.x,1.8)
	var flexion := 0.
	for frame in 36:
		game.actor.move_pose(5.,0.,1./60)
		flexion=maxf(flexion,idle_knee.angle_to(skeleton.get_bone_pose_rotation(knee)))
	check(flexion>.35,"sprint clip changes skeleton pose")
	check(game.gait>4. and game.actor.blend>1.8 and game.actor.skeleton.get_bone_count()>=60,"run pose")
	for i in 35:
		await physics_frame
		game.walk(Vector2.ZERO,false,1./60)
	check(game.gait<.01 and is_zero_approx(game.actor.blend),"return to rest")
	game.open_view("#facade")
	for i in 60:
		game._physics_process(1./60)
	var eye: Vector3 = s.affine_inverse()*game.camera.position
	check(eye.z>.8 and game.boom<5.,"camera outside Singer wall")
	check(game.camera.is_position_in_frustum(game.player.position) and game.camera.is_position_in_frustum(game.player.position+Vector3.UP*1.8),"wall framing")
	game.open_view("#canal/5")
	check(game.preset==game.ROOFTOP and game.camera.position.y>30 and game.hud.show_ring,"route five with marker")
	game.hud.camera_requested.emit()
	game._physics_process(1./60)
	check(game.preset==0 and not game.hud.show_ring,"cycle back without marker")
	game.open_view("#entry/1")
	check(game.preset==0 and game.camera.is_position_in_frustum(game.player.position),"compare entrance height")
	# The canopy shares its MultiMesh with adjacent trees. Only the single
	# instance on the line of sight may fade, then it must fully recover.
	game.open_view("#canal/2")
	for i in 4:
		game._physics_process(1./60)
	var selected: Array=game.foreground.props.filter(func(prop): return prop.overlay!=null)
	check(selected.size()==1,"only the foreground tree fades")
	if selected.size()==1:
		var tree=selected[0]
		check(tree.batch.multimesh.instance_count>1 and tree.amount>0. and tree.amount<1.,"smooth per-instance transition")
		for i in 14:
			game._physics_process(1./60)
		check(is_equal_approx(tree.amount,1.),"hold translucent tree")
		game.open_view("#garden/2")
		for i in 28:
			game._physics_process(1./60)
		check(tree.overlay==null and is_zero_approx(tree.amount),"restore opaque tree")
		check(game.foreground.props.all(func(prop): return prop.overlay==null),"clear garden")
	game.open_view("#column/2")
	for i in 24:
		game._physics_process(1./60)
	var columns: Array=game.foreground.props.filter(func(prop): return prop.model.pillar and prop.overlay!=null)
	check(columns.size()==1,"only the blocking column fades")
	if columns.size()==1:
		check(is_equal_approx(columns[0].overlay.material_override.get_shader_parameter("opacity"),.2),"see pavement through shaft")
	game.open_view("#portico/2")
	for i in 30:
		game._physics_process(1./60)
	check(game.foreground.props.all(func(prop): return prop.overlay==null),"restore column in gap")
	# At touching distance the camera may already be inside the shaft.
	var column_eye: Vector3 = game.kazan_frame*Vector3(2.06,5,31.25)
	var column_target: Vector3 = game.kazan_frame*Vector3(2.06,1.005,27)
	game.foreground.update(column_eye,column_target,1./60)
	check(game.foreground.props.any(func(prop): return prop.model.pillar and prop.overlay!=null),"camera inside column")
	quit(1 if failures else 0)
