extends "district.gd"

func check_bays() -> void:
	# Long facades are split from right to left. The two window shadows
	# must stay 30 metres apart on a single continuous chart.
	var atlas := preload("res://district/relief.gd").new()
	for x: float in [30., 0.]:
		atlas.start(Transform3D(Basis.IDENTITY, Vector3(x,0.,0.)),30.,16.)
		atlas.place("plain",0.,3.,1.,1.)
	atlas.model("plain", AABB(Vector3(-1.,0.,0.),Vector3(2.,2.,.25)))
	check(atlas.fronts.size()==1,"Shared relief chart for a long wall")
	var stamps: Array[Rect2] = atlas.fronts[0].stamps
	check(stamps.size()==2 and is_equal_approx(stamps[0].position.x-stamps[1].position.x,30.),"Separate shadows on adjacent bays")

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.island=true
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	check_bays()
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
	var frame: Transform3D = game.camera.transform
	var daylight: Color = game.district.sun.light_color
	var colours: Dictionary = {}
	for look: String in ["evening","print","gouache"]:
		game.open_view("#vo/4/shops/"+look)
		colours[game.district.sun.light_color] = true
		check(game.camera.transform.is_equal_approx(frame) and game.player.position.is_equal_approx(walk), look+" keeps framing")
	check(colours.size()==3 and game.district.sun.light_color==daylight,"Three light studies, gouache by default")
	var facade := game.district.facade_mesh.get_active_material(0) as ShaderMaterial
	var relief := facade.get_shader_parameter("relief") as Texture2D
	check(relief!=null and relief.get_width()>64 and relief.get_width()<=2048, "Facade contact atlas")
	for i in 6:
		var skin := load("res://assets/citizens/%d.jpg"%i) as Texture2D
		check(skin.get_image().has_mipmaps(),"Citizen %d retains mipmaps"%i)
	await travel(-game.camera.basis.z.slide(Vector3.UP).normalized(),1.7)
	check(game.player.position.distance_to(walk)>1.6,"Shops approach is clear")
	for tile: String in ["paving","openings","masonry","bed","posters","foliage"]:
		var atlas := load("res://district/"+tile+".png") as Texture2D
		check(atlas.get_image().has_mipmaps(),tile+" retains mipmaps")
	quit(failures)
