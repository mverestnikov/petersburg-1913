extends "district.gd"

const Deck = preload("res://scripts/neva_deck.gd")

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.neva = true
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	check(game.hud.neva and game.promenade.routes.size()==4, "Neva scene and pedestrians")
	var found_rails := false
	for mesh: MultiMeshInstance3D in game.district.deck.find_children("*","MultiMeshInstance3D",true,false):
		if mesh.multimesh.instance_count!=Deck.BAYS: continue
		# The dummy renderer doesn't retain MultiMesh instance transforms.
		# Check the actual first bay mesh and its parent transform instead.
		var bounds := mesh.global_transform*mesh.multimesh.mesh.get_aabb()
		found_rails = bounds.has_point(Vector3(-Deck.BANK+.1,Deck.LEVEL+1.,Deck.AXIS-Deck.RAIL))
		found_rails = found_rails and bounds.has_point(Vector3(-Deck.BANK+.1,Deck.LEVEL+1.,Deck.AXIS+Deck.RAIL))
	check(found_rails, "Visible rails align with both sides of the entrance")
	for view in range(1,6):
		game.open_view("#neva/%d/works" % view)
		check(game.preset==view-1 and game.camera.is_position_in_frustum(game.player.position+Vector3.UP),"Camera %d on the works" % view)
	for side: int in [-1,1]:
		game.open_view("#neva/4" if side<0 else "#neva/4/palace")
		var level := true
		# Use the actual forward stick and character controller, including
		# the joins. Batch physics calls in a static world for headless CI.
		for section in 55:
			await physics_frame
			for i in 60:
				game.walk(Vector2.UP,true,1./60)
				level = level and absf(game.player.position.y-Deck.LEVEL)<.002
		var point: Vector3 = game.player.position
		check(level and -side*point.x > Deck.BANK+7. and absf(point.z-Deck.AXIS)<.02, "Complete crossing from bank %d" % side)
		await travel(Vector3.LEFT*side,22.)
		check(absf(game.player.position.x)<Deck.END and absf(game.player.position.x)>Deck.END-.55,"Landing barrier")
		game.open_view("#neva/4/mid")
		await travel(Vector3.BACK*side,3.)
		var offset: float = side*(game.player.position.z-Deck.AXIS)
		check(offset>Deck.RAIL-.5 and offset<Deck.RAIL-.3,"Cannot leave the deck through rail")
		await travel(Vector3.RIGHT,2.)
		check(game.player.position.x>1.95,"Can move along rail")
		game.player.position = Vector3(side*(Deck.BANK+4.),Deck.LEVEL,Deck.AXIS+5.)
		await travel(Vector3.LEFT*side,6.)
		check(side*game.player.position.x>Deck.BANK+.8,"Quay parapet")
	quit(failures)
