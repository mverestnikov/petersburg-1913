extends "res://scripts/citizen.gd"

enum Style { BOWLER, LADY, ARTISAN, ELDER, BLOUSE }
var style: Style
var elapsed := 0.

func _ready() -> void:
	outfit=style+1
	super()
	if seated:
		var seat := preload("res://district/lamps.gd").new()
		add_child(seat)
		seat.begin(seat)
		seat.bench(true)
		seat.finish()

func animate(speed: float, turn: float, dt: float) -> void:
	elapsed+=dt
	var camera := get_viewport().get_camera_3d()
	if camera:
		var distance := global_position.distance_squared_to(camera.global_position)
		# Keep nearby shadows moving. Farther away only the route needs
		# updating while the figure is outside the camera frustum.
		if distance>1600 and not camera.is_position_in_frustum(global_position+Vector3.UP):
			elapsed=minf(elapsed,.2)
			return
		var interval := .2 if distance>2500 else (.066 if distance>400 else .0)
		if elapsed<interval: return
	move_pose(speed,turn,elapsed)
	elapsed=0.
