extends SceneTree

var failures: int = 0

func check(ok: bool,what: String) -> void:
	print("PASS " if ok else "FAIL ",what)
	if not ok:
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene: PackedScene = load("res://scenes/prototype.tscn")
	var game: Node3D = scene.instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	var dt: float = 1.0/Engine.physics_ticks_per_second
	var p: Vector3 = game.player.position
	var cam: Vector3 = game.camera.position
	var t: Vector3 = game.tram.position
	var w: Vector3 = game.walkers[0].position
	game.traffic(.5)
	check(is_equal_approx(game.tram.position.x-t.x,2) and game.tram.position.z==t.z,"tram")
	check(game.walkers[0].position!=w,"pedestrian")
	for i in 30:
		game.walk(Vector2.RIGHT,false,dt)
		await physics_frame
	var delta: Vector3 = game.player.position-p
	check(absf(delta.length()-.9)<.02,"walk")
	check(delta.normalized().dot(game.camera.basis.x)>.999,"screen right")
	check(game.camera.position.distance_to(cam)>.4,"follow")
	p = game.player.position
	for i in 30:
		game.walk(Vector2.UP,true,dt)
		await physics_frame
	delta = game.player.position-p
	check(absf(delta.length()-2.5)<.02 and delta.dot(game.camera.basis.y)>0,"run up")
	for x: float in [5,0]:
		game.player.position = Vector3(x,0,13)
		for i in 45:
			game.walk(Vector2(-sin(deg_to_rad(game.yaw)),cos(deg_to_rad(game.yaw))),true,dt)
			await physics_frame
		check(game.player.position.z<14 if x else game.player.position.z>16,"wall" if x else "arch")
	game._physics_process(dt)
	check(not game.hidden_parts.is_empty(),"occlusion")
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.pressed = true
	event.position = Vector2(203,game.hud.canvas.size.y-144)
	game.hud._input(event)
	check(game.hud.touch and game.hud.stick.x>.5,"touch stick")
	event.pressed = false
	game.hud._input(event)
	check(game.hud.stick==Vector2.ZERO,"touch release")
	quit(failures)
