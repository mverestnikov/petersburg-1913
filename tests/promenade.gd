extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game: Node3D = load("res://scenes/main.tscn").instantiate()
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
	for r in game.promenade.routes:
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
	quit(failures)
