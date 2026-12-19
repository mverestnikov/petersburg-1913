extends SceneTree

const Plan = preload("res://scripts/plan.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game: Node3D = load("res://scenes/prototype.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	var player: CharacterBody3D = game.player
	var end_x: float = Plan.HALF_PORTICO+Plan.RADIUS
	for x: float in [0,end_x,-end_x,2.37]:
		var north: float = Plan.PORTICO_Z+12 if absf(x)<4 else Plan.END_Z+7.5
		player.position = Vector3(x,0,north)
		player.move_and_collide(Vector3(0,0,-18))
		var clear: bool = player.position.z<Plan.END_Z-6
		if x==0:
			clear = player.position.z<Plan.PORTICO_Z-3 and player.position.z>Plan.CENTRE_Z+25
		elif absf(x)<4:
			# The path offset by half a bay must stop at a column.
			clear = absf(player.position.z-Plan.PORTICO_Z)<2
		print("PASS " if clear else "FAIL ","portico x=",x," z=",player.position.z)
		if not clear:
			quit(1)
			return
	quit(0)
