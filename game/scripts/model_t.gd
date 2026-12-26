extends CharacterBody3D

const Model = preload("res://assets/transport/modelt.glb")
const LENGTH := 3.56
const WIDTH := 1.50
const RADIUS := .386
const MASK := 2 | 8
var slot := -1
var speed := 0.
var roll := 0.
var steering := 0.
var wheels: Array[Node3D] = []
var hull := BoxShape3D.new()

func _ready() -> void:
	collision_layer = 8
	collision_mask = MASK
	motion_mode = MOTION_MODE_FLOATING
	hull.size = Vector3(LENGTH,1.95,WIDTH)
	var collider := CollisionShape3D.new()
	collider.shape = hull
	collider.position.y = 1.02
	add_child(collider)
	var model := Model.instantiate() as Node3D
	add_child(model)
	for name in ["wheel_FL","wheel_FR","wheel_RL","wheel_RR"]:
		wheels.append(model.find_child(name,true,false) as Node3D)

func advance(drive: Vector2, brake: bool, dt: float, parking: Node3D) -> void:
	drive=drive.clamp(Vector2(-1,-1),Vector2.ONE)
	var target := (8. if drive.y>=0 else 2.6)*drive.y
	var braking := brake or speed*drive.y<0.
	speed = move_toward(speed,0. if braking else target,dt*(8. if braking else 3.2))
	# A short press at cruising speed should trim the heading, while a
	# sustained turn still reaches full lock. Centre promptly on release.
	var rate := .85 if drive.x!=0. and steering*drive.x>=0. else 3.
	steering = move_toward(steering,drive.x*.48,dt*rate)
	var next := global_transform.rotated_local(Vector3.UP,-steering*speed*dt/2.54)
	var motion := next.basis.x*speed*dt
	var destination := next.translated(motion)
	var floor_y: float = parking.support(destination)
	if is_nan(floor_y) or not parking.car_space(next,hull,[get_rid()]):
		speed=0.
		return
	var previous := global_position
	global_basis=next.basis
	if move_and_collide(motion):
		speed=0.
	global_position.y=floor_y if global_position.distance_squared_to(previous)>.000001 and speed!=0. else previous.y
	roll = fposmod(roll-(global_position-previous).dot(global_basis.x)/RADIUS,TAU)
	for i in wheels.size():
		var steer := Basis(Vector3.UP,-steering) if i<2 else Basis.IDENTITY
		wheels[i].basis=steer*Basis(Vector3.BACK,roll)
