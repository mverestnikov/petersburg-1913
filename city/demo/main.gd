extends Node3D

var camera := Camera3D.new()
var span: float
var street_eye: Vector3
var street_target: Vector3
var dragging := false
var sun := DirectionalLight3D.new()

# Local coordinates of the retail block at 12th–13th Lines, in metres.
const SHOP_CENTER := Vector2(-80.,66.)
const SHOP_RADIUS := 60.
var playable := false
var attached_crop := false
var prefix := ""
var wing_solids: Array[Transform3D] = []
var fade_batches: Dictionary[MultiMeshInstance3D, Array] = {}
const VISIBILITY = preload("res://visibility.gd")
var street_solids: Array[Transform3D] = []
var surface_mesh: ArrayMesh
var facade_mesh: MeshInstance3D

func _ready() -> void:
	var file := FileAccess.open("res://"+prefix+"district.bin", FileAccess.READ)
	var width := file.get_float()
	var depth := file.get_float()
	span = maxf(width, depth)
	street_eye = Vector3(file.get_float(),1.8,file.get_float())
	street_target = Vector3(file.get_float(),2.3,file.get_float())
	street_target.y += street_target.distance_to(street_eye)*0.09
	var library := preload("res://modules.gd").new()
	add_child(library)
	var portals := FileAccess.open("res://"+prefix+"portals.bin",FileAccess.READ)
	var cuts := {}
	while portals.get_position()<portals.get_length():
		var id := portals.get_32()
		if not cuts.has(id): cuts[id]=[]
		cuts[id].append(Vector2(portals.get_float(),portals.get_float()))
	for i in file.get_32():
		var x := file.get_float()
		var z := file.get_float()
		var frame := Transform3D(Basis(Vector3.UP,file.get_float()),Vector3(x,0,z))
		var length := file.get_float()
		var height := file.get_float()
		var floors := file.get_32()
		var style := file.get_32()
		var seed_value := file.get_32()
		library.ornamented = prefix=="vo_" and Vector2(x,z).distance_to(SHOP_CENTER)<SHOP_RADIUS
		library.passages=cuts.get(i,[])
		library.compose(frame,length,height,floors,style,seed_value,file.get_32()-1)
	library.flush()
	var lamps := preload("res://lamps.gd").new()
	add_child(lamps)
	# Bound the R8 contact atlas even on long, asymmetric districts.
	lamps.texels = minf(4.,4095./span)
	var contact := lamps.populate(file,Vector2(width,depth))
	street_solids=lamps.solids
	fade_batches=lamps.fade_batches
	var nx := file.get_32()
	var nz := file.get_32()
	var bank := Image.create_from_data(nx,nz,false,Image.FORMAT_RGBA8,file.get_buffer(nx*nz*4))
	var material := preload("res://facade.tres").duplicate() as ShaderMaterial
	material.set_shader_parameter("masonry",preload("res://masonry.png"))
	material.set_shader_parameter("relief",library.relief.texture())
	material.set_shader_parameter("shore",ImageTexture.create_from_image(bank))
	material.set_shader_parameter("extent",Vector2(width,depth))
	var data := file.get_buffer(file.get_length() - file.get_position())
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(material)
	var ground := SurfaceTool.new()
	ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paving := ShaderMaterial.new()
	paving.shader=preload("res://ground.gdshader")
	paving.set_shader_parameter("paving",preload("res://paving.png"))
	paving.set_shader_parameter("bed",preload("res://bed.png"))
	paving.set_shader_parameter("contact",contact)
	paving.set_shader_parameter("contact_scale",Vector2.ONE*lamps.texels/Vector2(contact.get_size()))
	ground.set_material(paving)
	var grille := SurfaceTool.new()
	grille.begin(Mesh.PRIMITIVE_TRIANGLES)
	var iron := ShaderMaterial.new()
	iron.shader = preload("res://iron.gdshader")
	grille.set_material(iron)
	var have_grille := false
	for offset in range(0, data.size(), 36):
		var code := data.decode_u32(offset + 32)
		var batch := grille if code >> 24 == 10 else mesh
		var kind := code >> 24
		if kind==1 or kind==7 or (kind>=11 and kind<=16):
			batch=ground
		have_grille = have_grille or batch == grille
		batch.set_color(Color.hex(((code & 0xffffff) << 8) | (code >> 24)))
		batch.set_uv(Vector2(data.decode_float(offset+24), data.decode_float(offset+28)))
		var normal := Vector3(data.decode_float(offset+12), data.decode_float(offset+16), data.decode_float(offset+20))
		var point := Vector3(data.decode_float(offset), data.decode_float(offset+4), data.decode_float(offset+8))
		if batch==mesh:
			var uv := Vector2.ZERO
			if kind==0 and absf(normal.y)<.01:
				uv=library.relief.uv(point,normal,offset%108==0)
			mesh.set_uv2(uv)
		batch.set_normal(normal)
		batch.add_vertex(point)
	var pavement := MeshInstance3D.new()
	surface_mesh=ground.commit()
	pavement.mesh=surface_mesh
	pavement.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pavement)
	facade_mesh = MeshInstance3D.new()
	facade_mesh.mesh = mesh.commit()
	if have_grille:
		grille.commit(facade_mesh.mesh)
	add_child(facade_mesh)
	if attached_crop:
		camera.free()
		sun.free()
		set_process(false)
		set_process_input(false)
		return
	backdrop(Vector2(width,depth)*.5)
	install_camera()
	if prefix.is_empty() or prefix=="route_":
		var landmarks := preload("res://landmarks.gd").new()
		add_child(landmarks)
		landmarks.populate(prefix)
		fade_batches.merge(landmarks.column_batches)
		wing_solids=landmarks.wing_solids
	if playable:
		set_process(false)
		set_process_input(false)
		return
	view(14 if street_eye.is_equal_approx(Vector3(140,1.8,-108)) else 1)
	var label := Label.new()
	label.text = "  Z/X/B  Зингер   C/V/N  Собор   M  Балконы  0–9 P K T     WASD   Полёт     Q/E   Высота     Мышь   Обзор      © OpenStreetMap contributors · ODbL  "
	label.add_theme_stylebox_override("normal", panel())
	label.position = Vector2(16,666)
	add_child(label)
	print("City ready")

func install_camera() -> void:
	lighting()
	var outline := MeshInstance3D.new()
	var screen := QuadMesh.new()
	screen.size=Vector2(2.,2.)
	var ink := ShaderMaterial.new()
	ink.shader=preload("res://contour.gdshader")
	ink.render_priority=-120
	screen.material=ink
	outline.mesh=screen
	outline.position.z=-1.
	outline.extra_cull_margin=maxf(span*2.,16.)
	outline.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(outline)
	add_child(camera)

func panel() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("23243da0")
	style.set_content_margin_all(6)
	style.set_corner_radius_all(4)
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

		7:
			camera.position = Vector3(107,8,2)*scale_map
			camera.look_at(Vector3(81,6,131)*scale_map)
		8:
			camera.position = Vector3(112,6,-133)*scale_map
			camera.look_at(Vector3(80,10,-164)*scale_map)

		9:
			camera.position = Vector3(102,1.77,-146)*scale_map
			camera.look_at(Vector3(96,3.35,-154)*scale_map)
		0:
			camera.position = Vector3(105,33,-142)*scale_map
			camera.look_at(Vector3(93,22,-161)*scale_map)

		11:
			camera.position = Vector3(30,1.81,-119)*scale_map
			camera.look_at(Vector3(61,3.8,-90)*scale_map)
		12:
			camera.position = Vector3(143,1.82,-138)*scale_map
			camera.look_at(Vector3(153,2.26,-141)*scale_map)
		13:
			camera.position = Vector3(31,1.78,-161)*scale_map
			camera.look_at(Vector3(20,2.23,-167)*scale_map)

		14:
			camera.position = Vector3(136,1.8,-113)
			camera.look_at(Vector3(105,16,-161))
		15:
			camera.position = Vector3(67,1.8,-121)
			camera.look_at(Vector3(40,20,-10))
		16:
			camera.position = Vector3(150,38,-97)
			camera.look_at(Vector3(102,16,-166))
		17:
			camera.position = Vector3(123,63,-128)
			camera.look_at(Vector3(35,12,-16))

		18:
			camera.position = Vector3(123,1.72,-136)
			camera.look_at(Vector3(110,5,-151))
		19:
			camera.position = Vector3(65,2,-79)
			camera.look_at(Vector3(42,11,-29))

		20:
			camera.position = Vector3(92,2.1,19)
			camera.look_at(Vector3(123,9,37))

		21:
			camera.position = Vector3(122,1.76,-19.35)
			camera.look_at(Vector3(134.12,3.54,-15.71))
		22:
			camera.position = Vector3(161.4,1.76,-9.4)
			camera.look_at(Vector3(151.3,3.12,-11.9))
		23:
			camera.position = Vector3(136.7,1.76,-15.12)
			camera.look_at(Vector3(152.4,1.93,-11.6))
		24:
			camera.position = Vector3(138,29,-136)
			camera.look_at(Vector3(111,26.8,-156))

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode in [KEY_P,KEY_K,KEY_T,KEY_Z,KEY_C,KEY_X,KEY_V,KEY_B,KEY_N,KEY_M,KEY_F,KEY_G,KEY_H,KEY_J]:
			view(11+[KEY_P,KEY_K,KEY_T,KEY_Z,KEY_C,KEY_X,KEY_V,KEY_B,KEY_N,KEY_M,KEY_F,KEY_G,KEY_H,KEY_J].find(event.keycode))
		if event.keycode >= KEY_0 and event.keycode <= KEY_9:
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
	# Keep street haze while preserving roof contrast on high flyovers.
	var height: float = camera.position.y
	camera.environment.fog_density = 0.00107 / (1.0 + maxf(0.0,height-20.0)/52.0)
	sun.directional_shadow_max_distance = maxf(88.,height*2.15)

func lighting() -> void:
	sun.rotation_degrees = Vector3(-27,-39,0)
	sun.light_color = Color("ffe0b6")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = span * .85
	sun.shadow_bias = 0.06
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.light_energy = 0.81
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://sky.gdshader")
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c6dbff")
	env.ambient_light_energy = 0.45
	env.fog_enabled = true
	env.fog_density = 0.00107
	env.fog_sky_affect = 0.0
	env.fog_light_color = Color("d4c7c9")
	camera.environment = env
	camera.near = 0.30
	camera.far = maxf(VISIBILITY.FAR,span * 4)

func backdrop(edge: Vector2) -> void:
	var file := FileAccess.open("res://"+prefix+"horizon.bin",FileAccess.READ)
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in file.get_32():
		var vertex := Vector3(file.get_float(),file.get_float(),file.get_float())
		shell.set_uv(Vector2(file.get_float(),file.get_float()))
		shell.set_color(Color.hex((file.get_32()<<8)|255))
		shell.add_vertex(vertex)
	for index in file.get_buffer(file.get_length()-file.get_position()).to_int32_array():
		shell.add_index(index)
	var distant := MeshInstance3D.new()
	distant.mesh=shell.commit()
	distant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var haze := ShaderMaterial.new()
	haze.shader=preload("res://horizon.gdshader")
	haze.set_shader_parameter("edge",edge)
	distant.material_override=haze
	add_child(distant)
