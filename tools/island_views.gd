# Run with --resolution 960x540 --fixed-fps 30 --script ../tools/island_views.gd -- /tmp/vo [studies]
extends SceneTree

func _initialize() -> void:
	await process_frame
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.island=true
	root.add_child(game)
	await physics_frame
	await physics_frame
	var args := OS.get_cmdline_user_args()
	if args.size()>1 and args[1]=="studies":
		game.set_physics_process(false)
		for stop: String in ["shops","gate","corner"]:
			for style: String in ["gouache","print","evening"]:
				game.open_view("#vo/4/"+stop+"/"+style)
				await process_frame
				await RenderingServer.frame_post_draw
				var path := args[0].path_join(stop+"-"+style+".jpg")
				if root.get_texture().get_image().save_jpg(path,.96)!=OK:
					push_error("Cannot save "+path)
					quit(1)
					return
		quit()
		return
	for i in [4,2,5,0]:
		game.open_view("#vo/"+str(i))
		var name := "avenue"
		if i==2 or i==5:
			var west: bool = i==2
			name = "12-13" if west else "10-11"
			game.player.position=Vector3(-52.3,.146,46.8) if west else Vector3(53.3,.146,-49.3)
			game.follow=game.player.position
			game.camera_heading=121 if west else -59
			game.yaw=game.camera_heading
		if i==0:
			name="overview"
			game.set_physics_process(false)
			game.hud.canvas.visible=false
			game.camera.position=Vector3(53,184,158)
			game.camera.fov=55
			game.camera.look_at(Vector3.ZERO)
		for j in 4: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0]+"/"+name+".jpg",.96)
	quit()
