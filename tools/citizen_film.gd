# godot --path game --fixed-fps 24 --resolution 800x450 --script ../tools/citizen_film.gd -- /tmp/film canal/4
extends SceneTree

func _initialize() -> void:
	await process_frame
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var args := OS.get_cmdline_user_args()
	game.open_view("#"+args[1])
	if args[1]=="canal/4":
		game.camera_heading=-12.
		game.yaw=-12.
		game.hero.rotation.y=deg_to_rad(-12.)+PI
	for i in 6: await process_frame
	for i in 144:
		if args[1]=="canal/4":
			game.hud.stick=Vector2.UP if i>=8 and i<85 else (Vector2.LEFT if i>=99 and i<128 else Vector2.ZERO)
			game.hud.running=i>=41 and i<77
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(args[0]+"/%03d.jpg"%i,.96)
		if i%12==0: print(i," ",game.player.position," ",game.gait)
	quit()
