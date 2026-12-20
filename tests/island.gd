extends "district.gd"

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.island=true
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	check(game.district.span>267. and game.district.span<269.,"Bolshoy bounds")
	check(game.kazan_frame==Transform3D.IDENTITY and game.singer_frame==Transform3D.IDENTITY,"No Nevsky landmarks")
	var origin: Vector3=game.player.position
	await travel(Vector3(.86,0,-.51).normalized(),6.)
	check(game.player.position.distance_to(origin)>5.9,"Spawn on accessible walk")
	for center in [Vector3(-70.45,.03,41.1),Vector3(70.1,.03,-41.9)]:
		var direction := Vector3(.86,0,-.51).normalized()
		game.player.position=center-direction*12.
		await travel(direction,24.)
		check(game.player.position.distance_to(center+direction*12.)<.3,"Cross junction")
	game.open_view("#vo/4/corner")
	var corner: Vector3 = game.player.position
	var across := Vector3(-.90, 0, -.44).normalized()
	await travel(across, 1.5)
	check(game.player.position.distance_to(corner+across*1.5)<.2 and absf(game.player.position.y-.146)<.002,"Step up onto corner flags")
	await travel(-across, 1.5)
	check(game.player.position.distance_to(corner)<.2 and absf(game.player.position.y-.03)<.002,"Step down across the gutter")
	game.open_view("#vo/4/shops")
	var walk: Vector3 = game.player.position
	await travel(-game.camera.basis.z.slide(Vector3.UP).normalized(),1.7)
	check(game.player.position.distance_to(walk)>1.6,"Shops approach is clear")
	for tile: String in ["paving","openings","masonry","bed","posters","foliage"]:
		var atlas := load("res://district/"+tile+".png") as Texture2D
		check(atlas.get_image().has_mipmaps(),tile+" retains mipmaps")
	quit(failures)
