extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var output: String = ProjectSettings.globalize_path("res://../docs/render")
	DirAccess.make_dir_recursive_absolute(output)
	var scene: PackedScene = load("res://scenes/prototype.tscn")
	var variants: PackedStringArray = OS.get_cmdline_user_args()
	if variants.is_empty():
		variants = PackedStringArray(["street","lite","ortho","high","cool"])
	for variant_name: String in variants:
		if variant_name not in ["street","lite","ortho","high","cool"]:
			push_error("Unknown render preset")
			quit(1)
			return
		var game: Node3D = scene.instantiate()
		if variant_name=="ortho":
			game.perspective = false
			game.pitch = 35
			game.width = 32
		if variant_name=="high":
			game.pitch = 28
			game.width = 30
		if variant_name=="cool":
			game.cool = true
		if variant_name=="lite":
			game.quality = game.Quality.ECONOMY
		root.add_child(game)
		game.set_physics_process(false)
		await physics_frame
		game._physics_process(0.0)
		for i in 5:
			await RenderingServer.frame_post_draw
		var start: int = Time.get_ticks_usec()
		for i in 20:
			await RenderingServer.frame_post_draw
		var elapsed: float = (Time.get_ticks_usec()-start)/1000000.0
		print(variant_name," FPS ",20/elapsed," ms ",elapsed*50," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var frame: Image = root.get_texture().get_image()
		if frame.save_png(output.path_join(variant_name+".png")) != OK:
			quit(1)
			return
		game.queue_free()
		await process_frame
	quit()
