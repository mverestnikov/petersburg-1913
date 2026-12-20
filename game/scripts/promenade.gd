extends Node3D

const Person = preload("res://scripts/pedestrian.gd")
const Style = Person.Style

class Route:
	var a: Vector3
	var b: Vector3
	var speed: float
	var pause: float
	var facing: float
	var model: Person
	var distance: float
	var signum: float = 1.
	var wait: float = 0.

var routes: Array[Route] = []

# Sidewalk centre lines from the Bolshoy OSM extract, X east and Z south.
func populate_island() -> void:
	add(Style.BOWLER,Vector3(-37.3,.146,4.1),Vector3(-13.7,.146,-9.8),1.31,.45,2)
	add(Style.LADY,Vector3(14,.146,-26.1),Vector3(-13.7,.146,-9.8),1.08,.24,2.4)
	add(Style.ARTISAN,Vector3(-52.3,.146,46.8),Vector3(-30,.146,33.4),1.39,.31,3)
	add(Style.BLOUSE,Vector3(11,.146,8.8),Vector3(-22,.146,28.6),1.12,.73,3)
	add(Style.ELDER,Vector3(41.8,.146,-9.7),Vector3(16,.146,5.8),.9,.45,2.7)

func populate(shop: Transform3D) -> void:
	# A stationary route places a seated figure with a bench.
	add(Style.ELDER,Vector3(38,.162,-106),Vector3(38,.162,-106),0,0,0,-2.5)
	add(Style.BLOUSE,Vector3(43.6,0,-113),Vector3(50,0,-105),1.08,.38,3)
	add(Style.LADY,shop*Vector3(3,0,1.8),shop*Vector3(14,0,1.8),.97,.83,6,PI-.228)
	add(Style.BOWLER,shop*Vector3(23,0,3),shop*Vector3(6,0,3),1.36,.21,1.7)
	add(Style.ARTISAN,Vector3(106,0,-147),Vector3(114,0,-145),1.43,.22,2.4)
	add(Style.BLOUSE,Vector3(112,0,-142),Vector3(105,0,-144),1.16,.19,4)
	add(Style.BOWLER,Vector3(98,0,-14),Vector3(94,0,6),1.24,.31,2.6)
	add(Style.LADY,Vector3(92.6,0,6),Vector3(96.6,0,-14),1.02,.52,3.8)
	add(Style.ARTISAN,Vector3(132,0,-16.13),Vector3(154,0,-11.29),1.39,.38,1.4)
	add(Style.ELDER,Vector3(42,0,-43),Vector3(53,0,-40),.87,.57,4.7)

func add(style: Person.Style,a: Vector3,b: Vector3,speed: float,start: float,pause: float,facing: float=INF) -> void:
	var r := Route.new()
	r.a=a
	r.b=b
	r.speed=speed
	r.distance=a.distance_to(b)*start
	r.pause=pause
	r.facing=facing
	r.model=Person.new()
	r.model.style=style
	r.model.seated=a==b
	r.model.position=a.lerp(b,start)
	r.model.rotation.y=facing if a==b else atan2(b.x-a.x,b.z-a.z)
	add_child(r.model)
	if not r.model.seated:
		r.model.blend=1.
		r.model.move_pose(speed,0.,0.)
		r.model.tree.advance(start*r.model.library.get_animation("Walk").length)
	routes.append(r)

func _physics_process(dt: float) -> void:
	var space := get_world_3d().direct_space_state
	for r in routes:
		if r.model.seated:
			r.model.animate(0.,0.,dt)
			continue
		var length: float = r.a.distance_to(r.b)
		var heading: Vector3 = (r.b-r.a).normalized()*r.signum
		var angle: float = atan2(heading.x,heading.z)
		var speed := 0.
		if r.wait>0.:
			r.wait-=dt
			if r.distance==length and is_finite(r.facing) and r.wait>.8:
				angle=r.facing
		elif absf(angle_difference(r.model.rotation.y,angle))<.2:
			var next: float = clampf(r.distance+dt*r.speed*r.signum,0.,length)
			speed=absf(next-r.distance)/dt
			r.distance=next
			if next==length or next==0.:
				r.signum*=-1.
				r.wait=r.pause if next==length else r.pause*.53
		r.model.rotation.y=rotate_toward(r.model.rotation.y,angle,dt*3.4)
		var point: Vector3 = r.a.lerp(r.b,r.distance/length)
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP,point-Vector3.UP,4))
		if hit and hit.position.y>=-.01:
			r.model.position=hit.position
		r.model.animate(speed,angle_difference(r.model.rotation.y,angle),dt)
