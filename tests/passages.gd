extends SceneTree

func _initialize() -> void:
	run.call_deferred()

# Trace the visible facade meshes independently of the gameplay colliders.
# This catches a window panel or base course spanning a physically open door.
func add_geometry(root_node: Node3D, source: Mesh, transforms: Array[Transform3D]) -> void:
	var shape := source.create_trimesh_shape() as ConcavePolygonShape3D
	if shape==null: return
	shape.backface_collision=true
	var body := StaticBody3D.new()
	body.collision_layer=8
	root_node.add_child(body)
	for tr: Transform3D in transforms:
		var col := CollisionShape3D.new()
		col.shape=shape
		col.transform=tr
		body.add_child(col)

func run() -> void:
	var game: Node3D = load("res://scenes/main.tscn").instantiate()
	game.island = OS.get_cmdline_user_args().has("vo")
	root.add_child(game)
	for node: MeshInstance3D in game.district.find_children("*","MeshInstance3D",true,false):
		if node.mesh is ArrayMesh and node.mesh!=game.district.surface_mesh:
			add_geometry(game,node.mesh,[node.global_transform])
	for batch: MultiMeshInstance3D in game.district.find_children("*","MultiMeshInstance3D",true,false):
		var transforms: Array[Transform3D]=[]
		for i in batch.multimesh.instance_count:
			var tr := batch.global_transform*batch.multimesh.get_instance_transform(i)
			if tr.origin.y<3.: transforms.append(tr)
		if transforms: add_geometry(game,batch.multimesh.mesh,transforms)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	var file := FileAccess.open("res://district/"+game.district.prefix+"probes.bin",FileAccess.READ)
	var space := game.get_world_3d().direct_space_state
	var van := BoxShape3D.new()
	van.size=Vector3(2.,2.55,3.8)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape=van
	query.collision_mask=2
	var district := FileAccess.open("res://district/"+game.district.prefix+"district.bin",FileAccess.READ)
	var half := Vector2(district.get_float(),district.get_float())*.5
	var total := 0
	var missing: Array = [767399935,768547467] if game.island else []
	var roads := 0
	var blocked := 0
	var narrow := 0
	var covered := 0
	while file.get_position()<file.get_length():
		var id := file.get_32()
		missing.erase(id)
		var count := file.get_32()
		var road := file.get_float()>0
		var points := PackedVector3Array()
		for i in count:
			points.append(Vector3(file.get_float(),.16,file.get_float()))
		total+=1
		if road: roads+=1
		var clear := true
		var wide := true
		var visible := true
		for i in range(2*(count-1)):
			if i==count-1: points.reverse()
			var index := i%(count-1)
			var a := points[index]
			var b := points[index+1]
			var length := a.distance_to(b)
			if length<.001: continue
			var n := ceili(length/.24)
			var dir := (b-a).normalized()
			game.player.position=a
			var side := dir.cross(Vector3.UP)
			for offset: float in [-1.,0.,1.]:
				var lift := Vector3.UP*1.35+side*offset*(1. if road else .25)
				var sight := PhysicsRayQueryParameters3D.create(a+lift-dir*.16,b+lift+dir*.16,8)
				var result := space.intersect_ray(sight)
				if not result.is_empty() and visible and absf(result.position.x)<half.x-.01 and absf(result.position.z)<half.y-.01:
					visible=false
					covered+=1
					print("Visual obstruction ",id," ",result.position)
			var started := false
			for j in n+1:
				var p := a.lerp(b,float(j)/n)
				# The edge of the gameplay crop is deliberately closed.
				if absf(p.x)>half.x-.48 or absf(p.z)>half.y-.48: continue
				var ground := PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP,4)
				if space.intersect_ray(ground).is_empty(): clear=false
				if not started:
					game.player.position=p
					started=true
				elif game.player.move_and_collide(dir*length/n):
					clear=false
				if road and absf(p.x)<half.x-2.25 and absf(p.z)<half.y-2.25:
					for lateral: float in [-1.,0.,1.]:
						var q := p+side*lateral+Vector3.UP*.05
						var roof := PhysicsRayQueryParameters3D.create(q,q+Vector3.UP*2.55,8)
						if not space.intersect_ray(roof).is_empty(): wide=false
					query.transform=Transform3D(Basis.looking_at(dir),p+Vector3.UP*1.28)
					if not space.intersect_shape(query,1).is_empty(): wide=false
		if not clear:
			blocked+=1
			print("Blocked ",id)
		if not wide:
			narrow+=1
			print("Vehicle clearance ",id)
	print(total," paths, ",roads," road sections, ",blocked," blocked, ",narrow," narrow, ",covered," visually blocked")
	quit(1 if not missing.is_empty() or blocked>0 or total==0 or narrow>0 or covered>0 else 0)
