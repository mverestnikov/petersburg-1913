extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game: Node3D = load("res://scenes/main.tscn").instantiate()
	game.island = "vo" in OS.get_cmdline_user_args()
	game.neva = "route" in OS.get_cmdline_user_args()
	root.add_child(game)
	await physics_frame
	await physics_frame
	var space := game.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius=.34
	shape.height=1.8
	query.shape=shape
	query.collision_mask=2
	var failures: int = 0
	var styles := {}
	var libraries := {0:game.actor.library}
	for r in game.promenade.routes:
		styles[r.model.style]=true
		var actor = r.model
		var player = actor.tree.get_node(actor.tree.anim_player)
		var group := 2 if actor.outfit in [2,5] else 0
		if not libraries.has(group):
			libraries[group]=actor.library
		if not actor.tree.active or player.get_animation_library("")!=libraries[group]:
			push_error("Expected shared animation library")
			failures+=1
		if actor.skeleton.find_bone("pelvis")<0 or actor.skeleton.find_bone("foot_l")<0:
			push_error("Missing locomotion bones")
			failures+=1
		var bad: Array[Vector3] = []
		for i in 121:
			var p: Vector3 = r.a.lerp(r.b,i/120.)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP,4))
			query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP)
			if not hit or hit.position.y<-.01 or space.intersect_shape(query,1):
				bad.append(p)
		if bad:
			print("FAIL ",r.a," ",bad.front()," to ",bad.back()," ",bad.size())
			failures+=1
		else:
			print("PASS ",r.a)
	if libraries.size()!=2 or libraries[0]==libraries[2]:
		push_error("Expected separate libraries for the two bind poses")
		failures+=1
	for frame in 36:
		await physics_frame
	for r in game.promenade.routes:
		if r.model.seated: continue
		var distance_per_second: float = r.model.cadence*r.model.walk_speed
		if absf(distance_per_second-r.speed)>.01 or r.model.blend<.999:
			push_error("Stride mismatch on route from %s" % r.a)
			failures+=1
	if styles.size()!=5 or game.promenade.routes.size()!=(20 if game.neva else (5 if game.island else 10)):
		failures+=1
	quit(failures)
