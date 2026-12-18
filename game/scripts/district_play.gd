extends "res://scripts/main.gd"

const District = preload("res://district/main.gd")
var district := District.new()
var walls := StaticBody3D.new()
var footing := StaticBody3D.new()
var kazan_frame := Transform3D.IDENTITY
var singer_frame := Transform3D.IDENTITY
var camera_heading := 26.0
var zoom := 24.0
var follow: Vector3

func _ready() -> void:
	district.playable = true
	add_child(district)
	district.sun.directional_shadow_max_distance = 56
	install_collision()
	spawn_player()
	player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	player.position = Vector3(110,.146,-144)
	# Reproducible starting positions for links and browser QA.
	if OS.has_feature("web"):
		var location := JavaScriptBridge.get_interface("location")
		if location:
			match str(location.hash):
				"#arch":
					player.position=Vector3(140,.03,-14.4)
					camera_heading=-103
					zoom=17
				"#steps":
					player.position=kazan_frame*Vector3(0,1.005,33)
					camera_heading=163
				"#square":
					player.position=kazan_frame*Vector3(-11,.146,41)
					camera_heading=132
					zoom=36
				"#canal":
					player.position=Vector3(90,.146,20)
					camera_heading=-47
				"#facade":
					player.position=singer_frame*Vector3(10,.146,3.8)
					camera_heading=163
	# A round footprint slides along angled facades without catching on seams.
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = .32
	(player.get_child(0) as CollisionShape3D).shape = capsule
	camera.environment = district.camera.environment
	camera.fov = 49
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.near = .14
	camera.far = 260
	yaw = camera_heading
	width = zoom
	pitch = 48
	add_child(camera)
	camera.make_current()
	camera.rotation_degrees = Vector3(-pitch,yaw,0)
	follow = player.position
	camera.position = camera_target()
	hud.district_mode = true
	hud.destination = Vector2(kazan_frame.origin.x,kazan_frame.origin.z)
	hud.touch = force_touch or DisplayServer.is_touchscreen_available()
	add_child(hud)
	sync_focus()
	print("District playable")

func install_collision() -> void:
	walls.collision_layer = 2
	footing.collision_layer = 4
	add_child(walls)
	add_child(footing)
	var surface := CollisionShape3D.new()
	surface.shape = district.surface_mesh.create_trimesh_shape()
	footing.add_child(surface)
	var file := FileAccess.open("res://district/barriers.bin",FileAccess.READ)
	for tr: Transform3D in district.street_solids:
		block(tr.orthonormalized(),Vector3.ZERO,tr.basis.get_scale())
	var faces := PackedVector3Array()
	while file.get_position()<file.get_length():
		var kind := file.get_32()
		var a := Vector3(file.get_float(),-.5,file.get_float())
		var b := Vector3(file.get_float(),-.5,file.get_float())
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
	file = FileAccess.open("res://district/landmarks.bin",FileAccess.READ)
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

func camera_target() -> Vector3:
	var distance := width/(2*tan(deg_to_rad(camera.fov*.5)))
	return player.position + Vector3.UP*.94 + camera.basis.z*distance + camera.basis.y*.86

func sync_focus() -> void:
	var centre := player.position + Vector3.UP*.93
	RenderingServer.global_shader_parameter_set("walker_focus",Vector4(centre.x,centre.y,centre.z,1))
	hud.pos = Vector2(centre.x,centre.z)
	hud.map_yaw = yaw

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("walker_focus",Vector4.ZERO)

func walk(v: Vector2,run: bool,dt: float) -> void:
	var old := player.position
	super.walk(v,run,dt)
	var p := player.position
	var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.6,p-Vector3.UP*2,4)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or absf(hit.position.y-old.y)>.245:
		player.position=old
	else:
		player.position.y=hit.position.y

func _physics_process(dt: float) -> void:
	var v := Vector2(key(KEY_D,KEY_RIGHT)-key(KEY_A,KEY_LEFT),key(KEY_S,KEY_DOWN)-key(KEY_W,KEY_UP))
	camera_heading += (float(Input.is_key_pressed(KEY_Q))-float(Input.is_key_pressed(KEY_E)))*dt*86.
	yaw = lerpf(yaw,camera_heading,1.-exp(-12.*dt))
	width = clampf(width+dt*18*(key(KEY_MINUS,KEY_KP_SUBTRACT)-key(KEY_EQUAL,KEY_KP_ADD)),15,43)
	# Rise progressively when the planned camera boom crosses a wall.
	# Sample the horizontal plan at head height, independent of current pitch.
	var aim := player.position+Vector3.UP*1.48
	var arm := Basis(Vector3.UP,deg_to_rad(yaw)).z*width*.73
	var probe := PhysicsRayQueryParameters3D.create(aim,aim+arm,2)
	var hit := get_world_3d().direct_space_state.intersect_ray(probe)
	var target_pitch := 48.
	if not hit.is_empty():
		target_pitch+=21.*(1.-smoothstep(2.,arm.length(),aim.distance_to(hit.position)))
	pitch=lerpf(pitch,target_pitch,1.-exp(-5.*dt))
	camera.rotation_degrees = Vector3(-pitch,yaw,0)
	walk(v+hud.stick,Input.is_key_pressed(KEY_SHIFT) or hud.running,dt)
	# Smooth translation only. Orbit around the player even on rapid turns.
	follow=follow.lerp(player.position,1.-exp(-9.*dt))
	camera.position=camera_target()+follow-player.position
	sync_focus()

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: width-=2
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: width+=2
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		camera_heading -= e.relative.x*.24
	if e is InputEventScreenDrag and e.position.x>get_viewport().get_visible_rect().size.x*.5 and e.index!=hud.sprint:
		camera_heading -= e.relative.x*.21
