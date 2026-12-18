extends Node3D

var camera := Camera3D.new()
var span: float
var street_eye: Vector3
var street_target: Vector3
var dragging := false

func _ready() -> void:
	var file := FileAccess.open("res://district.bin", FileAccess.READ)
	var width := file.get_float()
	var depth := file.get_float()
	span = maxf(width, depth)
	street_eye = Vector3(file.get_float(),1.8,file.get_float())
	street_target = Vector3(file.get_float(),2.3,file.get_float())
	street_target.y += street_target.distance_to(street_eye)*0.09
	var lamps := preload("res://lamps.gd").new()
	add_child(lamps)
	for i in range(file.get_32()):
		lamps.lamp(file.get_float(), file.get_float())
	var data := file.get_buffer(file.get_length() - file.get_position())
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(preload("res://facade.tres"))
	for offset in range(0, data.size(), 36):
		var code := data.decode_u32(offset + 32)
		mesh.set_color(Color.hex(((code & 0xffffff) << 8) | (code >> 24)))
		mesh.set_uv(Vector2(data.decode_float(offset+24), data.decode_float(offset+28)))
		mesh.set_normal(Vector3(data.decode_float(offset+12), data.decode_float(offset+16), data.decode_float(offset+20)))
		mesh.add_vertex(Vector3(data.decode_float(offset), data.decode_float(offset+4), data.decode_float(offset+8)))
	var district := MeshInstance3D.new()
	district.mesh = mesh.commit()
	add_child(district)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-27,-39,0)
	sun.light_color = Color("ffe0b6")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = span * 1.4
	sun.shadow_bias = 0.04
	sun.light_energy = 0.78
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("649acc")
	sky.sky_horizon_color = Color("ffeaca")
	sky.ground_bottom_color = Color("324653")
	sky.sky_curve = 0.17
	sky.ground_horizon_color = sky.sky_horizon_color
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c6dbff")
	env.ambient_light_energy = 0.45
	env.fog_enabled = true
	env.fog_density = 0.00032
	env.fog_sky_affect = 0.08
	env.fog_light_color = Color("ecdcca")
	camera.environment = env
	camera.far = span * 4
	add_child(camera)
	view(1)
	var label := Label.new()
	label.text = "  1  3  5   С высоты     2  4  6   Улица     WASD  Полёт     Q/E  Высота     Мышь  Обзор      © OpenStreetMap contributors · ODbL  "
	label.add_theme_stylebox_override("normal", panel())
	label.position = Vector2(16,16)
	add_child(label)
	print("City ready")

func panel() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("192a36da")
	style.set_content_margin_all(8)
	return style

func view(index: int) -> void:
	var scale_map: float = span/500.
	camera.fov = 75.0 if index <= 2 else 59.0
	match index:
		1:
			camera.position = Vector3(95,346,290)*scale_map
			camera.look_at(Vector3(0,0,span*.13))
		2:
			camera.position = street_eye
			camera.look_at(street_target)
		3:
			camera.position = Vector3(115,100,162)*scale_map
			camera.look_at(Vector3(79,7,-73)*scale_map)
		4:
			camera.position = Vector3(98,1.85,-10)*scale_map
			camera.look_at(Vector3(109,6,56)*scale_map)
		5:
			camera.position = Vector3(-123,78,-91)*scale_map
			camera.look_at(Vector3(60,4,-138)*scale_map)
		6:
			camera.position = Vector3(80,1.75,-153)*scale_map
			camera.look_at(Vector3(20,8,-178)*scale_map)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode >= KEY_1 and event.keycode <= KEY_6:
			view(event.keycode - KEY_0)
	if event is InputEventMouseButton:
		dragging = event.pressed
	if event is InputEventMouseMotion and dragging:
		camera.rotation.y -= event.relative.x * 0.004
		camera.rotation.x = clampf(camera.rotation.x-event.relative.y*0.004,-1.55,1.55)

func axis(a: Key,b: Key) -> float:
	return float(Input.is_physical_key_pressed(a))-float(Input.is_physical_key_pressed(b))

func _process(delta: float) -> void:
	var motion := camera.basis * Vector3(axis(KEY_D,KEY_A),0,axis(KEY_S,KEY_W))
	motion.y += axis(KEY_E,KEY_Q)
	camera.position += motion * delta * clampf(camera.position.y,7,90)
	camera.position.y = maxf(1.6,camera.position.y)
