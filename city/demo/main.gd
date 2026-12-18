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
	sun.rotation_degrees = Vector3(-42,-36,0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = span * 1.4
	sun.shadow_bias = 0.04
	sun.light_energy = 0.62
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("649acc")
	sky.sky_horizon_color = Color("ffeaca")
	sky.ground_horizon_color = sky.sky_horizon_color
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e2ecff")
	env.ambient_light_energy = 0.43
	env.fog_enabled = true
	env.fog_density = 0.00055
	get_world_3d().environment = env
	camera.far = span * 4
	add_child(camera)
	view(false)
	var label := Label.new()
	label.text = "  1  С высоты     2  Улица     WASD  Полёт     Q/E  Высота     Мышь  Обзор      © OpenStreetMap contributors · ODbL  "
	label.add_theme_stylebox_override("normal", panel())
	label.position = Vector2(16,16)
	add_child(label)
	print("City ready")

func panel() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("192a36da")
	style.set_content_margin_all(8)
	return style

func view(street: bool) -> void:
	camera.position = street_eye if street else Vector3(95,346,290)*span/500
	camera.look_at(street_target if street else Vector3(0,0,span*.13))

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode in [KEY_1,KEY_2]:
			view(event.keycode == KEY_2)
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
