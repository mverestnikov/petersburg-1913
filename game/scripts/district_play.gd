extends "res://scripts/main.gd"

const District = preload("res://district/main.gd")
const Neva = preload("res://scripts/neva.gd")
var district: District
var parking: Node3D
@export var neva := false
@export var island := false

func data_path(file_name: String) -> String:
	return "res://district/"+district.prefix+file_name
var promenade := preload("res://scripts/promenade.gd").new()
var walls := StaticBody3D.new()
var footing := StaticBody3D.new()
var kazan_frame := Transform3D.IDENTITY
var singer_frame := Transform3D.IDENTITY
var camera_heading := 26.0
# Tilt from horizontal and horizontal span at 16:9 in metres.
const VIEWS := [Vector2(17,11),Vector2(27,14),Vector2(38,18),Vector2(6,4.9),Vector2(73,40)]
const ROOFTOP := 4
const SHOULDER := 3
var preset := 1
var zoom := 14.0
var gait := 0.
var actor := preload("res://scripts/citizen.gd").new()
var foreground := preload("res://scripts/foreground.gd").new()
var follow: Vector3

# The same centre lines used for the passage clearance tests also identify
# places where an aligned camera can travel beneath a vault.
var passages: Array[Vector4] = []
var underpass := 0.
var free_fov := 33.
var boom := 14.

func read_passages() -> void:
	var file := FileAccess.open(data_path("probes.bin"),FileAccess.READ)
	while file.get_position()<file.get_length():
		file.get_32() # OSM id
		var count := file.get_32()
		file.get_float() # clear width
		var prev := Vector2.ZERO
		for i in count:
			var p := Vector2(file.get_float(),file.get_float())
			if i>0 and p.distance_squared_to(prev)>.001:
				passages.append(Vector4(prev.x,prev.y,p.x,p.y))
			prev=p

func vault_weight(arm: Vector3) -> float:
	var p := Vector2(player.position.x,player.position.z)
	var axis := Vector2(arm.x,arm.z).normalized()
	var weight := 0.
	for line in passages:
		var a := Vector2(line.x,line.y)
		var b := Vector2(line.z,line.w)
		if p.distance_squared_to(a) > pow(a.distance_to(b)+4.,2): continue
		var distance := p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
		var aligned := absf(axis.dot((b-a).normalized()))
		weight=maxf(weight,(1.-smoothstep(.85,3.8,distance))*smoothstep(.9,.985,aligned))
	return weight

func spawn_visual() -> void:
	hero = actor
	player.add_child(actor)

func _ready() -> void:
	if OS.has_feature("web"):
		var route := str(JavaScriptBridge.get_interface("location").hash).get_slice("/",0)
		island = route=="#vo"
		neva = route in ["#neva","#route"]
	elif "--neva" in OS.get_cmdline_user_args() or "--route" in OS.get_cmdline_user_args():
		neva = true
	district = Neva.new() if neva else District.new()
	if island: district.prefix="vo_"
	district.playable = true
	add_child(district)
	foreground.setup(district.fade_batches)
	district.sun.directional_shadow_max_distance = 39
	district.sun.shadow_opacity = .72
	district.sun.shadow_bias = .035
	district.camera.environment.ambient_light_energy = .59
	install_collision()
	add_child(promenade)
	if island:
		promenade.populate_island()
		hud.island=true
	else:
		promenade.populate(singer_frame)
	if neva:
		(district as Neva).populate(promenade)
		hud.neva = true
		hud.path = (district as Neva).points
	read_passages()
	spawn_player()
	player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	# A round footprint slides along angled facades without catching on seams.
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = .32
	(player.get_child(0) as CollisionShape3D).shape = capsule
	camera.environment = district.camera.environment
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	get_viewport().size_changed.connect(frame_view)
	frame_view()
	camera.near = .14
	camera.far = VISIBILITY.FAR
	add_child(camera)
	camera.make_current()
	hud.district_mode = true
	hud.camera_requested.connect(func(): choose_view((preset+1)%VIEWS.size()))
	hud.destination = Vector2(kazan_frame.origin.x,kazan_frame.origin.z)
	hud.touch = force_touch or DisplayServer.is_touchscreen_available()
	add_child(hud)
	if neva:
		var guide := (district as Neva).guide
		hud.canvas.add_child(guide)
		guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		parking = preload("res://scripts/car_parking.gd").new()
		add_child(parking)
		parking.start(player,camera,(district as Neva).deck)
		player.collision_mask |= 8
		hud.car_requested.connect(func(): parking.action=true)
	var window := JavaScriptBridge.get_interface("window") if OS.has_feature("web") else null
	if window:
		hash_change=JavaScriptBridge.create_callback(on_hash_change)
		window.addEventListener("hashchange",hash_change)
		open_view(str(window.location.hash))
	else:
		var walk_start := "#neva" if "--neva" in OS.get_cmdline_user_args() else "#route"
		open_view(walk_start if neva else ("#vo" if island else ""))
	print("District playable")

var hash_change: JavaScriptObject

func on_hash_change(_args: Array) -> void:
	var location := JavaScriptBridge.get_interface("location")
	var fragment := str(location.hash)
	var route := fragment.get_slice("/",0)
	if (route=="#vo")!=island or (route in ["#neva","#route"])!=neva:
		location.reload()
	else:
		open_view(fragment)

# Index also selects the matching pigment and edge response in the shaders.
const STUDIES := {
	"gouache": {"index":0., "altitude":29., "island":-91., "nevsky":-39.,
		"sun":"ffe1be", "energy":.83, "shadow":.76, "sky":"bdcdeb", "fog":"d3c7c1", "density":.00133},
	"print": {"index":1., "altitude":37., "island":-78., "nevsky":-57.,
		"sun":"fff3d4", "energy":.92, "shadow":.86, "sky":"b6d5eb", "fog":"c2cfdb", "density":.00113},
	"evening": {"index":2., "altitude":18., "island":-122., "nevsky":-25.,
		"sun":"ffbe91", "energy":.97, "shadow":.75, "sky":"d1bfd6", "fog":"f2b29a", "density":.00188},
}

# The last URL segment selects a study without changing the route or camera.
func set_light(study: String) -> void:
	var look: Dictionary = STUDIES.get(study,STUDIES.gouache)
	RenderingServer.global_shader_parameter_set("city_look",look.index)
	var key := district.sun
	key.rotation_degrees = Vector3(-look.altitude,look.island if island else look.nevsky,0.)
	key.light_color = Color(look.sun)
	key.light_energy = look.energy
	key.shadow_opacity = look.shadow
	camera.environment.ambient_light_color = Color(look.sky)
	camera.environment.fog_light_color = Color(look.fog)
	camera.environment.fog_density = look.density
	if neva:
		key.rotation_degrees.y = -31. if study!="evening" else 71.
		camera.environment.fog_density *= 1.28

# Stable, shareable camera links. Routes are independent of input and physics.
func open_view(fragment: String) -> void:
	if parking and parking.active:
		parking.active.speed=0.
		parking.active=null
		player.collision_mask=2|8
		player.show()
	var route := fragment.trim_prefix("#").get_slice("/",0)
	var view := fragment.get_slice("/",1).to_int()
	match route:
		"neva","route":
			var stop := fragment.get_slice("/",2)
			var motor := route=="route" and stop=="motor"
			var area := district as Neva
			var start: Vector4
			if motor:
				var trip := area.island_walk
				var exits := PackedVector2Array([trip.motor[trip.motor_stops.west],trip.motor[trip.motor_stops.park]])
				var stops := trip.motor_stops
				var back := {
					stops.park: "Автомобиль · Казанская пл.",
					stops.nevsky: "Направо · Дворцовый проезд",
					stops.east: "Дворцовая наб. · выйти",
					stops.west: "Автомобиль · Стрелка",
					stops.quay: "Направо · 1-я и Кадетская",
					stops.lines: "Налево · Большой проспект",
				}
				var return_exits := PackedVector2Array([trip.motor[stops.east],trip.motor[0]])
				area.guide.configure(trip.motor,trip.motor_labels,exits,back,return_exits)
				var door: Vector3 = parking.lot_pose(0)*Vector3(0,0,1.64)
				start=Vector4(door.x,.03,door.z,69.)
			else:
				start=area.viewpoint(stop,route=="route")
			hud.path = area.guide.route
			hud.from_bolshoy = motor or hud.path == area.island_walk.points
			player.position = Vector3(start.x,start.y,start.z)
			camera_heading = start.w
			if view == 0: view = SHOULDER+1
		"vo":
			player.position=Vector3(-27.6,.146,32.)
			camera_heading=-59
			if fragment.get_slice("/",2)=="shops":
				player.position=Vector3(-81,.146,79.7)
				camera_heading=-104
			elif fragment.get_slice("/",2)=="gate":
				player.position=Vector3(-82.5,.03,87)
				camera_heading=-149
			elif fragment.get_slice("/",2)=="corner":
				player.position=Vector3(-76.55,.03,37.2)
				camera_heading=100
		"start","":
			player.position=Vector3(110,.146,-144)
			camera_heading=26
		"entry":
			var corner := Vector3(24.5,.146,-4.65)
			player.position=singer_frame*(corner+Basis(Vector3.UP,PI/4)*Vector3(-.65,0,5.84))
			camera_heading=rad_to_deg(PI/4-.228)
		"quay":
			player.position=Vector3(98,.146,-10)
			camera_heading=-142
		"garden":
			player.position=Vector3(36,.162,-109)
			camera_heading=-145
		"yard":
			player.position=Vector3(156,.146,-11)
			camera_heading=77
		"column":
			player.position=kazan_frame*Vector3(2.06,1.005,29)
			camera_heading=163
		"portico":
			player.position=kazan_frame*Vector3(0,1.005,29)
			camera_heading=163
		"arch":
			player.position=Vector3(140,.03,-14.4)
			camera_heading=-103
		"steps":
			player.position=kazan_frame*Vector3(0,1.005,33)
			camera_heading=163
		"square":
			player.position=kazan_frame*Vector3(-11,.146,41)
			camera_heading=132
		"canal":
			player.position=Vector3(90,.146,20)
			camera_heading=-47
		"facade":
			player.position=singer_frame*Vector3(10,.146,3.8)
			camera_heading=163
		_:
			if camera.position.is_zero_approx(): open_view("#start")
			return
	set_light(fragment.get_slice("/",3))
	choose_view(view-1 if view>=1 and view<=VIEWS.size() else 1)
	player.velocity=Vector3.ZERO
	hero.rotation=Vector3.ZERO
	gait=0.
	actor.move_pose(0.,0.,1./60)
	yaw = camera_heading
	if preset==SHOULDER or neva: hero.rotation.y=deg_to_rad(yaw)+PI
	width = zoom
	boom = width*.95
	if route=="route" and fragment.get_slice("/",2)=="kazan" and preset==SHOULDER:
		boom = 1.75
	camera.fov=view_fov()
	underpass = 0. if preset==ROOFTOP else vault_weight(Basis(Vector3.UP,deg_to_rad(yaw)).z)
	pitch = lerpf(VIEWS[preset].x,10.,underpass)
	camera.rotation_degrees = Vector3(-pitch,yaw,0)
	follow = player.position
	camera.position = camera_target()
	sync_focus()

func install_collision() -> void:
	walls.collision_layer = 2
	footing.collision_layer = 4
	add_child(walls)
	add_child(footing)
	if neva:
		(district as Neva).deck.install_collision(walls,footing,hud.outlines)
	var surface := CollisionShape3D.new()
	surface.shape = district.surface_mesh.create_trimesh_shape()
	footing.add_child(surface)
	for tr: Transform3D in district.street_solids:
		block(tr.orthonormalized(),Vector3.ZERO,tr.basis.get_scale())
	if neva:
		var extension := (district as Neva).island_walk
		for crop: District in [extension.island,extension.link]:
			var ground := CollisionShape3D.new()
			ground.shape = crop.surface_mesh.create_trimesh_shape()
			ground.position = crop.position
			footing.add_child(ground)
			for tr: Transform3D in crop.street_solids:
				block(tr.orthonormalized().translated(crop.position),Vector3.ZERO,tr.basis.get_scale())
			install_barriers("res://district/walk_"+crop.prefix+"barriers.bin",crop.position)
	install_barriers("res://district/walk_route_barriers.bin" if neva else data_path("barriers.bin"))
	if island: return
	var file := FileAccess.open(data_path("landmarks.bin"),FileAccess.READ)
	while file.get_position()<file.get_length():
		var kind := file.get_32()
		var origin := Vector3(file.get_float(),0,file.get_float())
		if kind==1:
			kazan_frame = Transform3D(Basis(Vector3.UP,PI-.295),origin)
			portico()
		else:
			singer_frame = Transform3D(Basis(Vector3.UP,-.228),origin)
			block(singer_frame,Vector3(12.25,1,-26.75),Vector3(24.5,4,54.7))
			block(singer_frame,Vector3(26.9,1,-29.12),Vector3(5.1,4,49))
			var cylinder := CylinderShape3D.new()
			cylinder.height=4
			cylinder.radius=4.97
			var corner := CollisionShape3D.new()
			corner.shape=cylinder
			corner.position=singer_frame*Vector3(24.5,1,-4.65)
			walls.add_child(corner)

func install_barriers(path: String, shift: Vector3 = Vector3.ZERO) -> void:
	var file := FileAccess.open(path,FileAccess.READ)
	var faces := PackedVector3Array()
	while file.get_position()<file.get_length():
		var kind := file.get_32()
		var a := Vector3(file.get_float(),-.5,file.get_float())+shift
		var b := Vector3(file.get_float(),-.5,file.get_float())+shift
		var up := Vector3.UP*5
		if kind>2:
			var layer := 0 if kind==3 else 2
			hud.outlines[layer].append(Vector2(a.x,a.z))
			hud.outlines[layer].append(Vector2(b.x,b.z))
			continue
		faces.append_array(PackedVector3Array([a,b,a+up,b,b+up,a+up]))
		if kind<2:
			hud.outlines[kind].append(Vector2(a.x,a.z))
			hud.outlines[kind].append(Vector2(b.x,b.z))
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var barrier := CollisionShape3D.new()
	barrier.shape = shape
	walls.add_child(barrier)

func block(frame: Transform3D, centre: Vector3, size: Vector3, floor_body: bool=false) -> void:
	var body := footing if floor_body else walls
	solid(body,centre,size)
	(body.get_child(-1) as CollisionShape3D).transform = frame.translated_local(centre)

func portico() -> void:
	block(kazan_frame,Vector3.ZERO,Vector3(39,7,50.9))
	block(kazan_frame,Vector3(0,0,-2),Vector3(83,7,30))
	for i in 8:
		block(kazan_frame,Vector3(0,.06+i*.125,29),Vector3(42-i*.4,.14,16-i*.8),true)
	for i in 10:
		block(kazan_frame,Vector3((i-4.5)*4.12,1,31.25),Vector3(1.76,5,1.76))
	for tr: Transform3D in district.wing_solids:
		block(kazan_frame*tr.orthonormalized(),Vector3.ZERO,tr.basis.get_scale())

func frame_view() -> void:
	var size := get_viewport().get_visible_rect().size
	free_fov = lerpf(47.,33.,smoothstep(.6,1.65,size.x/size.y))
	camera.fov=view_fov()

func view_fov() -> float:
	return free_fov+16. if preset==SHOULDER else free_fov

func camera_target() -> Vector3:
	if preset==SHOULDER:
		var side := lerpf(.68,.28,smoothstep(33.,47.,free_fov))
		return player.position + Vector3.UP*1.41 + camera.basis.z*boom + camera.basis.x*side
	var distance := lerpf(boom,clampf(width*.38,3.9,5.6),underpass)
	return player.position + Vector3.UP*.94 + camera.basis.z*distance + camera.basis.y*distance*lerpf(.075,.029,maxf(underpass,1.-smoothstep(3.5,6.,boom)))

func sync_focus() -> void:
	var centre := player.position + Vector3.UP*.93
	actor.occluded.set_shader_parameter("feet",player.global_position)
	hud.pos = Vector2(centre.x,centre.z)
	hud.map_yaw = yaw
	if neva:
		(district as Neva).guide.update_walk(hud.pos,yaw,parking.active!=null)
		var deck := (district as Neva).deck
		var local := deck.to_local(centre)
		var crossing := absf(local.x)<deck.BANK+2. and absf(local.z-deck.AXIS)<deck.RAIL+.5
		actor.occluded.set_shader_parameter("min_height",1.20 if crossing else .03)
	hud.show_ring = preset==ROOFTOP and not camera.is_position_behind(centre)
	if hud.show_ring:
		hud.ring_center = camera.unproject_position(centre)

func _exit_tree() -> void:
	if hash_change:
		JavaScriptBridge.get_interface("window").removeEventListener("hashchange",hash_change)

func walk(v: Vector2,run: bool,dt: float,accelerate := false) -> void:
	var old := player.position
	var desired := direction(v.limit_length())*(5. if run else 1.8)
	player.velocity = player.velocity.move_toward(desired,dt*19.) if accelerate else desired
	player.move_and_slide()
	var p := player.position
	var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.6,p-Vector3.UP*2,4)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or absf(hit.position.y-old.y)>.245:
		player.position=old
	else:
		player.position.y=hit.position.y

	var motion := player.position-old
	motion.y=0
	var speed := motion.length()/dt
	var turn := 0.
	if speed>.01:
		turn=angle_difference(hero.rotation.y,atan2(motion.x,motion.z))
		hero.rotation.y += turn*(1.-exp(-13.*dt))
	gait=lerpf(gait,speed,1.-exp(-14.*dt))
	actor.move_pose(speed,turn,dt)

func _physics_process(dt: float) -> void:
	var v := Vector2(key(KEY_D,KEY_RIGHT)-key(KEY_A,KEY_LEFT),key(KEY_S,KEY_DOWN)-key(KEY_W,KEY_UP))
	var driving := false
	if parking:
		parking.tick(Vector2(v.x,-v.y)+hud.car_drive(),Input.is_key_pressed(KEY_SPACE) or hud.car_brake(),dt)
		driving=parking.active!=null
		if driving!=hud.car_mode:
			hud.car_touches.clear()
			hud.stick=Vector2.ZERO
			hud.running=false
			hud.pad=-1
			hud.sprint=-1
		hud.car_mode=driving
		hud.can_board=parking.nearby!=null
		if driving:
			var forward: Vector3 = parking.active.global_basis.x
			camera_heading=rad_to_deg(atan2(-forward.x,-forward.z))
	camera_heading += (float(Input.is_key_pressed(KEY_Q))-float(Input.is_key_pressed(KEY_E)))*dt*86.
	yaw = rad_to_deg(lerp_angle(deg_to_rad(yaw),deg_to_rad(camera_heading),1.-exp(-12.*dt))) if driving else lerpf(yaw,camera_heading,1.-exp(-12.*dt))
	var limits := Vector2(7,29)
	if preset==SHOULDER: limits=Vector2(3.6,8.)
	if preset==ROOFTOP: limits=Vector2(35.,60.)
	zoom = clampf(zoom+dt*12*(key(KEY_MINUS,KEY_KP_SUBTRACT)-key(KEY_EQUAL,KEY_KP_ADD)),limits.x,limits.y)
	width = lerpf(width,zoom,1.-exp(-10.*dt))
	# Rise progressively when the planned camera boom crosses a wall.
	# Sample the horizontal plan at head height, independent of current pitch.
	var aim := player.position+Vector3.UP*1.48
	var arm := Basis(Vector3.UP,deg_to_rad(yaw)).z*width*.90
	var probe := PhysicsRayQueryParameters3D.create(aim,aim+arm,2)
	var hit := get_world_3d().direct_space_state.intersect_ray(probe)
	var target_pitch: float = VIEWS[preset].x
	if preset<SHOULDER and not hit.is_empty():
		target_pitch+=10.*(1.-smoothstep(2.,arm.length(),aim.distance_to(hit.position)))
	var tunnel := 0. if preset==ROOFTOP else vault_weight(arm)
	var limit := width*.95
	if preset<SHOULDER and not hit.is_empty():
		var length := aim.distance_to(hit.position)
		tunnel*=smoothstep(3.,5.8,length)
		# A broad barrier can put the eye inside a solid block. Require
		# matching hits on both sides so a tree or a column only fades.
		var broad := true
		for side: float in [-1.,1.]:
			var offset := camera.basis.x*side*1.14
			probe.from=aim+offset
			probe.to=probe.from+arm
			var edge := get_world_3d().direct_space_state.intersect_ray(probe)
			if edge.is_empty() or absf(probe.from.distance_to(edge.position)-length)>2.:
				broad=false
				break
		if broad:
			limit=clampf((length-.63)/cos(deg_to_rad(target_pitch)),3.45,limit)
	boom=lerpf(boom,limit,1.-exp(-dt*(15. if boom>limit else 5.)))
	var lens := view_fov()
	camera.fov=lerpf(camera.fov,lerpf(maxf(lens,44.),lens,smoothstep(3.45,6.,boom)),1.-exp(-12.*dt))
	underpass=lerpf(underpass,tunnel,1.-exp(-6.*dt))
	target_pitch=lerpf(target_pitch,10.,tunnel)
	pitch=lerpf(pitch,target_pitch,1.-exp(-5.*dt))
	camera.rotation_degrees = Vector3(-pitch,yaw,0)
	if not driving:
		walk(v+hud.stick,Input.is_key_pressed(KEY_SHIFT) or hud.running,dt,true)
	# Smooth translation only. Orbit around the player even on rapid turns.
	follow=follow.lerp(player.position,1.-exp(-9.*dt))
	camera.position=camera_target()+follow-player.position
	if preset==SHOULDER:
		# Check the actual offset arm, including follow lag at corners.
		probe.from=aim
		probe.to=camera.position
		var obstacle := get_world_3d().direct_space_state.intersect_ray(probe)
		if not obstacle.is_empty():
			var clearance := aim.distance_to(obstacle.position)-.28
			if clearance>1.3:
				camera.position=aim.move_toward(camera.position,clearance)
				boom=minf(boom,clearance)
	foreground.update(camera.global_position,player.global_position,dt)
	sync_focus()

func choose_view(index: int) -> void:
	preset=index
	zoom=VIEWS[index].y

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed:
		if parking and e.keycode==KEY_F and not e.echo:
			parking.action=true
		var number: int = e.keycode-KEY_0
		if number>=1 and number<=VIEWS.size(): choose_view(number-1)
	if e is InputEventMagnifyGesture:
		zoom/=e.factor
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom-=1.4
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom+=1.4
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		camera_heading -= e.relative.x*.24
	if e is InputEventScreenDrag and not hud.car_mode and e.position.x>get_viewport().get_visible_rect().size.x*.5 and e.index!=hud.sprint:
		camera_heading -= e.relative.x*.21
