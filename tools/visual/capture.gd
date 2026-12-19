extends SceneTree
func _initialize() -> void:
	call_deferred("shoot")
func shoot() -> void:
	var game: Node = load("res://scenes/prototype.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	game._physics_process(0.0)
	root.size = Vector2i(1440,900)
	var camera: Camera3D = game.camera
	for view: Array in [
		["play",camera.position,game.player.position,44],
		["arch",Vector3(6,4,2),Vector3(0,5,14),64],
		["courtyard",Vector3(5,5,35),Vector3(13,6,48),58],
		["west",Vector3(-45,6,2),Vector3(-52,6,14),65],
		["park",Vector3(-27,4,-10),Vector3(-19,1,-24),53],
		["avenue",Vector3(42,5.2,-4),Vector3(23,2,5.5),46],
		["shop",Vector3(12,3,3),Vector3(18,3.7,14),55],
		["tram",Vector3(37,3.5,-5),Vector3(26,1.9,1.86),43],
		["square",Vector3(47,6.1,4),Vector3(24,2.4,-9),49],
		["dome",Vector3(10,9,-7),Vector3(0,32,-65),82],
		["garden",Vector3(27,4,-14),Vector3(33,8,-36),56],
		["oblique",Vector3(50,13,9),Vector3(0,28,-62),68],
		["hero",Vector3(35.85,1.45,-.58),Vector3(34,.95,-3.9),49]]:
		game.hud.visible = view[0]=="play"
		if not game.hud.visible:
			for part: Node3D in game.hidden_parts: part.show()
			camera.projection = Camera3D.PROJECTION_PERSPECTIVE
			camera.fov = view[3]
			camera.position = view[1]
			camera.look_at(view[2])
		for i in 2: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("/tmp/"+OS.get_cmdline_user_args()[0]+"-"+view[0]+".jpg",.95)
	quit()
