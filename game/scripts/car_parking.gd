extends Node3D

const Car = preload("res://scripts/model_t.gd")
const Deck = preload("res://scripts/neva_deck.gd")
const CAP := 8
# Road coordinates and body bearing. Slot zero is the Bolshoy start.
const LOTS := [
	Vector3(-2660.9,-322.56,30.603), Vector3(-1023,-878,75),
	Vector3(-805,-648,-52.55), Vector3(42,-134,0),
]
var fleet: Array[Car] = []
var active: Car
var last_used: Car
var nearby: Car
var deck: Node3D
var player: CharacterBody3D
var camera: Camera3D
var hull := BoxShape3D.new()
var timer := 0.
var action := false
var boarded_at: Vector3
var drove := false
var stop_reported := false
var brake_was_pressed := false

func start(actor: CharacterBody3D, eye: Camera3D, bridge: Node3D) -> void:
	player=actor
	camera=eye
	deck=bridge
	hull.size=Vector3(Car.LENGTH,1.95,Car.WIDTH)
	for i in LOTS.size():
		spawn_at(i)

func lot_pose(index: int) -> Transform3D:
	var lot: Vector3 = LOTS[index]
	return Transform3D(Basis(Vector3.UP,deg_to_rad(lot.z)),Vector3(lot.x,.03,lot.y))

func spawn_at(index: int) -> Car:
	var car := Car.new()
	var pose := lot_pose(index)
	car.transform = pose
	car.slot = index
	add_child(car)
	fleet.append(car)
	return car

func ground(point: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(point+Vector3.UP*.65,point-Vector3.UP*.38,4)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return NAN if hit.is_empty() else hit.position.y

func support(pose: Transform3D) -> float:
	var lo := INF
	var hi := -INF
	for x: float in [-Car.LENGTH*.5,Car.LENGTH*.5]:
		for z: float in [-Car.WIDTH*.5,Car.WIDTH*.5]:
			var point := pose*Vector3(x,0,z)
			var p := deck.to_local(point)
			# Keep the entire body clear of the deck and its narrow ramps.
			if absf(p.x)<Deck.BANK+3. and absf(p.z-Deck.AXIS)<Deck.RAIL+.8:
				return NAN
			var floor_y := ground(point)
			if is_nan(floor_y):
				return NAN
			lo=minf(lo,floor_y)
			hi=maxf(hi,floor_y)
	var middle := ground(pose.origin)
	if is_nan(middle) or hi-lo>.25 or absf(middle-pose.origin.y)>.18:
		return NAN
	return maxf(hi,middle)

func car_space(pose: Transform3D, shape: Shape3D, exclude: Array = []) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.transform=pose.translated(Vector3.UP*1.02)
	query.collision_mask=Car.MASK
	var excluded: Array[RID] = []
	excluded.assign(exclude)
	query.exclude=excluded
	return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func on_screen(position: Vector3) -> bool:
	for x: float in [-2.,0.,2.]:
		for z: float in [-2.,0.,2.]:
			for y: float in [.1,1.,2.]:
				if camera.is_position_in_frustum(position+Vector3(x,y,z)):
					return true
	return false

func refresh() -> void:
	for i in LOTS.size():
		var pose := lot_pose(i)
		# Check the fleet as well as physics. A just-spawned collider may
		# not be visible to a second query until the next physics step.
		if player.position.distance_to(pose.origin)<12. or on_screen(pose.origin) or fleet.any(
			func(car: Car) -> bool: return car.position.distance_to(pose.origin)<Car.LENGTH
		) or not car_space(pose,hull):
			continue
		# Reclaim only an unattended, displaced car well outside the view.
		if fleet.size()>=CAP:
			var reclaim: Car
			for car in fleet:
				if car!=active and car!=last_used and car.slot<0 and car.position.distance_to(player.position)>35. and not on_screen(car.position) and not at_parking(car.position):
					reclaim=car
					break
			if reclaim==null:
				continue
			fleet.erase(reclaim)
			reclaim.free()
		spawn_at(i)

func at_parking(point: Vector3) -> bool:
	for i in LOTS.size():
		if point.distance_to(lot_pose(i).origin)<Car.LENGTH:
			return true
	return false

func closest() -> Car:
	var closest_car: Car
	var best := 2.7
	for car in fleet:
		var distance := player.position.distance_to(car.position)
		if distance<best:
			closest_car=car
			best=distance
	return closest_car

func interact() -> void:
	if not active:
		active=closest()
		if active:
			last_used=active
			boarded_at=active.position
			drove=false
			player.collision_mask=0
			player.hide()
			player.position=active.position
			print("Model T boarded")
		return
	print("Model T exit requested speed=%.3f" % active.speed)
	if absf(active.speed)>.25:
		print("Model T exit blocked: speed=%.3f" % active.speed)
		return
	# Try both doors and the front/back if a door is against the kerb.
	for offset: Vector3 in [Vector3(0,0,1.33),Vector3(0,0,-1.33),Vector3(2.36,0,0),Vector3(-2.36,0,0)]:
		var point := active.global_transform*offset
		point.y=ground(point)
		if is_nan(point.y):
			continue
		var collider := player.get_child(0) as CollisionShape3D
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape=collider.shape
		query.transform=Transform3D(Basis.IDENTITY,point+collider.position)
		query.collision_mask=Car.MASK
		if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
			continue
		player.position=point
		player.velocity=Vector3.ZERO
		player.collision_mask=Car.MASK
		player.show()
		active=null
		print("Model T exited")
		return
	print("Model T exit blocked: no free door point; speed=%.3f" % active.speed)

func tick(drive: Vector2, brake: bool, dt: float) -> void:
	if action:
		action=false
		interact()
	if active:
		var was_moving := not is_zero_approx(active.speed)
		active.advance(drive,brake,dt,self)
		if drove and was_moving and is_zero_approx(active.speed) and brake:
			print("Model T braked to rest")
		if brake and not brake_was_pressed:
			print("Model T brake applied speed=%.3f" % active.speed)
			stop_reported=false
		brake_was_pressed=brake
		if absf(active.speed)<=.25 and not stop_reported:
			print("Model T stopped speed=%.3f" % active.speed)
			stop_reported=true
		elif absf(active.speed)>.25:
			stop_reported=false
		if not drove and active.position.distance_to(boarded_at)>1.:
			drove=true
			print("Model T driven one metre")
		if active.slot>=0 and active.position.distance_to(lot_pose(active.slot).origin)>4.:
			active.slot=-1
		player.position=active.position
	nearby=closest() if not active else null
	timer+=dt
	if timer>.6:
		timer=0.
		refresh()
