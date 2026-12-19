extends SceneTree

var failures: int = 0

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene: PackedScene = load("res://scenes/prototype.tscn")
	for mode: bool in [true,false]:
		var game: Node3D = scene.instantiate()
		game.perspective = mode
		game.quality = game.Quality.FULL if mode else game.Quality.ECONOMY
		if not mode:
			game.pitch = 35
			game.width = 32
		root.add_child(game)
		game.set_physics_process(false)
		await physics_frame
		var camera: Camera3D = game.camera
		var label: String = "perspective" if mode else "ortho"
		var initial: Vector3 = game.player.position
		var screen: Vector2 = camera.get_viewport().get_visible_rect().size
		var focus: Vector2 = camera.unproject_position(initial)/screen
		var target_y: float = .71 if mode else .5
		check(focus.distance_to(Vector2(.5,target_y))<.01,label+" framing")
		var before: Vector3 = game.camera_target()
		game.width += 8
		game._physics_process(.016)
		check(game.camera_target().distance_to(before)>4 if mode else camera.size==40,label+" zoom")
		game.player.position = Vector3(0,0,18)
		camera.position = game.camera_target()
		game.update_occlusion()
		var blockers: Array[Node3D] = game.hidden_parts.duplicate()
		check(not blockers.is_empty() and not blockers[0].visible,label+" arch hidden")
		game.player.position = initial
		camera.position = game.camera_target()
		game.update_occlusion()
		check(not blockers.is_empty() and blockers[0].visible,label+" restored")
		var sun: DirectionalLight3D = game.find_children("*","DirectionalLight3D",true,false)[0]
		check(sun.shadow_enabled==mode,label+" shadows")
		game.queue_free()
		await process_frame
	quit(failures)
