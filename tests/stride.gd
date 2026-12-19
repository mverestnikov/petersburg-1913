extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var actor := preload("res://scripts/walker.gd").new()
	root.add_child(actor)
	var failed: bool = false
	for speed: float in [.87,1.36,1.8,5.]:
		actor.reset_pose()
		var max_drift: float = 0.
		var samples: int = 0
		for frame in 240:
			var old: float = actor.cycle
			var ankle: Vector3 = actor.ankles[0].global_position
			actor.position.z+=speed/60.
			actor.advance(speed/60.,0.,1./60.)
			if frame<60 or actor.cycle<old or actor.cycle>(.285 if speed>2. else .53):
				continue
			max_drift=maxf(max_drift,ankle.distance_to(actor.ankles[0].global_position))
			samples+=1
		print("Contact at ",speed," m/s, peak drift (m) ",max_drift," over ",samples," intervals")
		if samples<20 or max_drift>.002:
			failed=true
	quit(1 if failed else 0)
