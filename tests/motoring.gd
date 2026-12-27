extends "neva.gd"

func press_car_button(button: int, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index=7
	touch.position=game.hud.car_button(button).get_center()
	touch.pressed=pressed
	root.push_input(touch,true)
	await process_frame

func bank_cycle(parking: Node3D) -> void:
	var points: PackedVector2Array = game.district.points
	var west := Vector2(-1022.5,-880.1)
	var east := Vector2(-807.1,-647.)
	game.open_view("#route/4/deck")
	var outgoing := PackedVector2Array([points[8],points[7],points[6],west])
	if not await through(outgoing):
		return
	parking.interact()
	var west_car: CharacterBody3D = parking.active
	check(west_car!=null and west_car.slot==1,"Board west bank Model T")
	if not west_car:
		return
	for i in 125:
		parking.tick(Vector2(0,1),false,1./60.)
	for i in 60:
		parking.tick(Vector2.ZERO,true,1./60.)
	check(west_car.slot==-1,"West bank bay vacated by driving")
	parking.interact()
	check(parking.active==null,"Exit before crossing on foot")
	if parking.active:
		return
	var p: Vector3 = game.player.position
	var crossing := PackedVector2Array([Vector2(p.x,p.z),west,points[6],points[7],points[8],
		points[9],points[10],points[11],east])
	if not await through(crossing):
		return
	parking.interact()
	check(parking.active!=null and parking.active.slot==2,"Find and board east bank Model T after crossing")
	if not parking.active:
		return
	var east_car: CharacterBody3D = parking.active
	for i in 125:
		parking.tick(Vector2(0,1),false,1./60.)
	for i in 60:
		parking.tick(Vector2.ZERO,true,1./60.)
	check(east_car.slot==-1,"East bank bay vacated by driving")
	parking.interact()
	check(parking.active==null,"Exit on east bank")
	if parking.active:
		return
	var bay: Vector3 = parking.lot_pose(1).origin
	game.camera.position=game.player.position+Vector3.UP*4.
	game.camera.look_at(game.camera.position+Vector3.RIGHT)
	await physics_frame
	parking.refresh()
	p=game.player.position
	crossing.reverse()
	crossing.insert(0,Vector2(p.x,p.z))
	crossing.resize(crossing.size()-1)
	if await through(crossing):
		var count: int = parking.fleet.filter(func(c): return c.position.distance_to(bay)<.1).size()
		check(count==1 and parking.closest()!=null and parking.fleet.has(west_car),
			"Walk back to exactly one replacement on the west bank")
		var east_bay: Vector3 = parking.lot_pose(2).origin
		game.camera.position=game.player.position+Vector3.UP*4.
		game.camera.look_at(game.camera.position-Vector3.RIGHT)
		await physics_frame
		parking.refresh()
		check(parking.fleet.filter(func(c): return c.position.distance_to(east_bay)<.1).size()==1,
			"East bank bay restored out of view")

func full_fleet(parking: Node3D) -> void:
	var bay: Vector3 = parking.lot_pose(0).origin
	var old: CharacterBody3D = parking.fleet[0]
	old.position += Vector3.LEFT*55.
	old.slot=-1
	parking.active=old
	var retained: CharacterBody3D = parking.spawn_at(0)
	retained.position=bay+Vector3.LEFT*64.
	retained.slot=-1
	parking.last_used=retained
	while parking.fleet.size()<parking.CAP:
		var extra: CharacterBody3D = parking.spawn_at(0)
		extra.position=bay+Vector3.LEFT*(65.+parking.fleet.size()*5.)
		extra.slot=-1
	game.player.position=bay+Vector3.RIGHT*20.
	game.camera.position=game.player.position+Vector3.UP*4.
	game.camera.look_at(game.camera.position+Vector3.RIGHT)
	await physics_frame
	await physics_frame
	parking.refresh()
	parking.refresh()
	check(parking.fleet.size()==parking.CAP and parking.fleet.has(old) and parking.fleet.has(retained)
		and parking.fleet.filter(func(c): return c.position.distance_to(bay)<.1).size()==1,
		"At fleet cap one replacement appears and both player cars survive")
	parking.active=null

func check_carriageways(parking: Node3D) -> void:
	var route: PackedVector2Array = game.hud.path
	var stops: Dictionary = game.district.island_walk.motor_stops
	var guide: Guide = game.district.guide
	var car: CharacterBody3D = parking.fleet[0]
	check(route == game.district.island_walk.motor and route.size()>30,"Motor map includes the island")
	guide.update_walk(Vector2(car.position.x,car.position.z),-59.397)
	check(guide._bearing.dot(Vector2.UP)>.999 and guide._title.contains("Кадетская"),
		"First arrow follows the car lane, not the promenade")
	for key in ["west","park"]:
		var stop: Vector2 = route[stops[key]]
		var incoming := route[stops[key]-1].direction_to(stop)
		guide.update_walk(stop-incoming*13.,0.,true)
		check(guide._title=="Отпустите газ","Braking room before "+key)
		guide.update_walk(stop,0.)
		check(not guide._bearing.is_zero_approx(),"Continue on foot from "+key)
	guide.update_walk(route[0],0.)
	check(guide._direction==1,"Backing up keeps the motor destination")
	guide.update_walk(route[-1],0.)
	guide.update_walk(route[stops.park],0.,true)
	check(guide._direction==-1 and guide._title!="Отпустите газ","Return starts after arriving at Kazan")
	guide.update_walk(route[stops.east],0.,true)
	check(guide._title=="Отпустите газ","Return driver stops at the east landing")
	guide.update_walk(route[stops.quay],0.,true)
	check(guide._title.contains("Большой"),"Return directions on Kadetskaya")
	guide.update_walk(route[0],0.)
	guide.update_walk(route[0].move_toward(route[1],10.),0.,true)
	check(guide._direction==1,"Second trip starts on Bolshoy")
	# Probe the regular route and the other carriageway where both
	# meet the island crop. No vehicles are relocated for these queries.
	var opposite := PackedVector2Array([Vector2(-2519.63,-415.38),Vector2(-2485.21,-435.75)])
	if not clear_lane(parking,car,opposite):
		return
	if not clear_lane(parking,car,route.slice(0,stops.west+1)):
		return
	if not clear_lane(parking,parking.fleet[2],route.slice(stops.east,stops.park+1)):
		return
	check(true,"Clear streets to the bridge and from Palace Passage to Kazan Square")

func clear_lane(parking: Node3D,car: CharacterBody3D,route: PackedVector2Array) -> bool:
	for i in range(1,route.size()):
		var a := route[i-1]
		var b := route[i]
		var basis := Basis(Vector3.UP,-(b-a).angle())
		for j in ceili(a.distance_to(b)*4.):
			var point := a.move_toward(b,j*.25)
			var pose := Transform3D(basis,Vector3(point.x,.03,point.y))
			var level: float = parking.support(pose)
			if not (level>=.025 and level<=.04 and parking.car_space(pose,car.hull,[car.get_rid()])):
				check(false,"Road obstructed at %s height %.3f" % [point,level])
				return false
	return true

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.neva=true
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.open_view("#route/4/motor")
	var parking: Node3D = game.parking
	check_carriageways(parking)
	var car: CharacterBody3D = parking.fleet[0]
	check(car.wheels.size()==4 and car.wheels.all(func(w): return w!=null),"Four separate imported wheel pivots")
	check(parking.fleet.size()==4,"Four parking slots populated")
	for vehicle: CharacterBody3D in parking.fleet:
		check(is_equal_approx(parking.support(vehicle.transform),.03) and
			parking.car_space(vehicle.transform,vehicle.hull,[vehicle.get_rid()]),
			"Parking slot %d clear on carriageway" % vehicle.slot)
	check(parking.deck.to_local(parking.fleet[1].position).x < -Deck.BANK and
		parking.deck.to_local(parking.fleet[2].position).x > Deck.BANK,"Cars on opposite banks")
	game.hud.can_board=true
	await press_car_button(5,true)
	parking.tick(Vector2.ZERO,false,1./60.)
	check(parking.active==car and not game.player.visible,"Touch boards car from entry point")
	if not parking.active:
		quit(1)
		return
	game.hud.car_mode=true
	await press_car_button(2,true)
	var before: Vector3 = car.position
	var spoke: Basis = car.wheels[0].basis
	# Hold only the gas from the actual bay through the crossing and
	# tile boundary until braking distance before the first turn.
	for i in 7010:
		parking.tick(game.hud.car_drive(),game.hud.car_brake(),1./60.)
		if car.position.y>.041 or car.speed==0.:
			check(false,"Straight departure obstructed at %s" % car.position)
			break
	check(car.position.distance_to(before)>920.,"Straight through Bolshoy on the carriageway")
	await press_car_button(2,false)
	check(car.position.distance_to(before)>1.5 and not car.wheels[0].basis.is_equal_approx(spoke)
		and game.hud.car_drive()==Vector2.ZERO,"Touch gas moves car, rolls wheel and releases")
	var heading: Basis = car.basis
	for i in 16:
		parking.tick(Vector2(.37,1),false,1./60.)
	check(not car.basis.is_equal_approx(heading),"Steering turns moving chassis")
	await press_car_button(4,true)
	for i in 65:
		parking.tick(game.hud.car_drive(),game.hud.car_brake(),1./60.)
	await press_car_button(4,false)
	check(is_zero_approx(car.speed),"Brake stops car")
	var forward: Vector3 = car.basis.x
	before=car.position
	for i in 45:
		parking.tick(Vector2(0,-1),false,1./60.)
	check((car.position-before).dot(forward)<-.8,"Reverse moves car backwards")
	await press_car_button(4,true)
	for i in 65:
		parking.tick(game.hud.car_drive(),game.hud.car_brake(),1./60.)
	await press_car_button(4,false)
	await press_car_button(5,true)
	parking.tick(Vector2.ZERO,false,1./60.)
	check(parking.active==null and game.player.visible and game.player.position.distance_to(car.position)>.9,"Exit onto clear ground")
	game.hud.car_mode=false
	var parked_bolshoy: Transform3D = car.global_transform

	for side: float in [-1.,1.]:
		var entrance: Vector3 = parking.deck.to_global(Vector3(side*(Deck.BANK+5.),Deck.LEVEL,Deck.AXIS))
		var facing: Vector3 = parking.deck.global_basis.x*(-side)
		car.global_transform=Transform3D(Basis(Vector3.UP,atan2(-facing.z,facing.x)),entrance)
		for i in 180:
			car.advance(Vector2(0,1),false,1./60.,parking)
		var local: Vector3 = parking.deck.to_local(car.position)
		check(side*local.x>Deck.BANK+3. and is_zero_approx(car.speed),"Vehicle stopped at pedestrian deck %d" % side)
	car.global_transform=parked_bolshoy

	# Move fixtures to simulate two abandoned cars and test each bank's
	# replacement independently of the long drive from the other bank.
	for slot in [1,2]:
		var parked: CharacterBody3D = parking.fleet[slot]
		parked.position += Vector3.UP*30.
		parked.force_update_transform()
		parked.slot=-1
		parking.active=car
		var bay: Vector3 = parking.lot_pose(slot).origin
		game.player.position=bay+Vector3.RIGHT*20.
		game.camera.position=bay+Vector3(20,4,0)
		game.camera.look_at(bay)
		await physics_frame
		await physics_frame
		parking.refresh()
		check(not parking.fleet.any(func(c): return c.position.distance_to(bay)<.1),"Visible bay stays empty")
		game.camera.look_at(bay+Vector3.RIGHT*40.)
		parking.refresh()
		parking.refresh()
		var copies: int = parking.fleet.filter(func(c): return c.position.distance_to(bay)<.1).size()
		check(parking.fleet.size()<=parking.CAP and parking.fleet.has(car)
			and copies==1,"Offscreen bay %d restored exactly once, player car kept" % slot)
	parking.active=null
	game.open_view("#route/4/bolshoy")
	var itinerary: PackedVector2Array = game.district.island_walk.points.duplicate()
	if await through(itinerary):
		itinerary.reverse()
		if await through(itinerary):
			check(true,"Pedestrian route still clear both ways")
	# Fresh world so the replacement and bridge tests above do not influence
	# the normal gameplay cycle.
	game.free()
	game=load("res://scenes/main.tscn").instantiate()
	game.neva=true
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	await bank_cycle(game.parking)
	game.open_view("#route/4/square")
	var square: Vector3 = game.player.position
	if await through(PackedVector2Array([Vector2(square.x,square.z),Vector2(42,-132.5)])):
		game.parking.interact()
		check(game.parking.active!=null and game.parking.active.slot==3,"Board Model T at Kazan Square")
		game.parking.interact()
	await full_fleet(game.parking)
	quit(failures)
