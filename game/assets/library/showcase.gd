extends Node3D

const PATHS: Array[String] = preload("catalog.gd").PATHS
var camera := Camera3D.new()
var pivot := Node3D.new()
var caption := Label.new()
var index: int = 0
var base_size: float

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#687582")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cddafa")
	env.ambient_light_energy = 0.65
	camera.environment = env
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(camera)
	add_child(pivot)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, -40, 0)
	key.light_color = Color("#ffe4c5")
	key.light_energy = 1.65
	add_child(key)
	add_child(caption)
	caption.position = Vector2(32, 24)
	caption.add_theme_font_size_override("font_size", 22)
	if "--capture" in OS.get_cmdline_user_args():
		for i: int in PATHS.size():
			if "--last" in OS.get_cmdline_user_args() and i != PATHS.size() - 1:
				continue
			display(i)
			await RenderingServer.frame_post_draw
			var image: Image = get_viewport().get_texture().get_image()
			image.resize(800, 450, Image.INTERPOLATE_LANCZOS)
			var id: String = PATHS[i].get_base_dir().get_file()
			if image.save_jpg("res://../docs/asset-library/" + id + ".jpg", 0.94) != OK:
				get_tree().quit(1)
				return
			print("CAPTURE ", id)
		get_tree().quit()
	else:
		display(0)

func display(i: int) -> void:
	index = wrapi(i, 0, PATHS.size())
	for child: Node in pivot.get_children():
		child.free()
	var path: String = PATHS[index]
	var id: String = path.get_base_dir().get_file()
	caption.text = "%02d / %02d    %s" % [index + 1, PATHS.size(), id]
	var item: Node3D
	if path.ends_with(".tres"):
		var tile := MeshInstance3D.new()
		tile.mesh = BoxMesh.new()
		tile.scale.z = 0.05
		var mat: ORMMaterial3D = load(path)
		assert(mat.albedo_texture and mat.normal_texture and mat.orm_texture)
		tile.material_override = mat
		item = tile
	else:
		var scene: PackedScene = load(path)
		item = scene.instantiate()
	pivot.rotation = Vector3.ZERO
	pivot.add_child(item)
	var bounds := AABB()
	var first: bool = true
	var nodes: Array[Node] = item.find_children("*", "MeshInstance3D", true, false)
	if item is MeshInstance3D:
		nodes.append(item)
	for node: MeshInstance3D in nodes:
		var box: AABB = node.global_transform * node.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	assert(not first)
	item.position -= bounds.get_center()
	base_size = maxf(bounds.size.x, bounds.size.y * 1.78) * 1.25 + bounds.size.z * 0.45
	camera.size = base_size
	camera.position = Vector3(0, 0, base_size * 2)
	pivot.rotation_degrees = Vector3(22, -15, 0) if id == "kazan_cathedral_02" else Vector3(9, -15, 0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_right"):
		display(index + 1)
	elif event.is_action_pressed("ui_left"):
		display(index - 1)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		pivot.rotate_y(event.relative.x * 0.01)
		pivot.rotate_x(event.relative.y * 0.01)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.size = maxf(base_size * 0.06, camera.size * 0.8)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.size = minf(base_size * 3, camera.size * 1.25)
