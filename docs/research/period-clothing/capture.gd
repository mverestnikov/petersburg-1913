extends SceneTree

const PANEL: Vector2i = Vector2i(316, 576)
const VIEWS: Array[String] = ["front-start", "front-mid", "side-mid", "hem-mid"]


func _init() -> void:
	await process_frame
	root.size = PANEL
	var scene: PackedScene = load("res://female-long-skirt-rigged.glb") as PackedScene
	if scene == null:
		printerr("Import the GLB with godot --headless --editor --import first.")
		quit(2)
		return
	var actor: Node = scene.instantiate()
	root.add_child(actor)
	var player: AnimationPlayer = actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skirt: MeshInstance3D = actor.find_child("LongSkirt_Rigged", true, false) as MeshInstance3D
	if not player or not player.has_animation("Walk") or not skirt or not skirt.get_active_material(0):
		printerr("Missing Walk, skirt mesh or material")
		quit(3)
		return
	print("SKIRT_MATERIAL ", skirt.get_active_material(0).resource_name)
	var world: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#9da6b0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.42
	world.environment = env
	root.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -25, 0)
	sun.light_energy = 0.38
	root.add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(camera)
	camera.current = true
	player.speed_scale = 0.0
	player.play("Walk")
	var output: Image = Image.create(PANEL.x * VIEWS.size(), PANEL.y, false, Image.FORMAT_RGB8)
	for i: int in VIEWS.size():
		var view: String = VIEWS[i]
		var closeup: bool = view == "hem-mid"
		var center: Vector3 = Vector3(0, 0.32 if closeup else 0.91, 0)
		var axis: Vector3 = Vector3.RIGHT if view == "side-mid" else Vector3.BACK
		camera.size = 0.95 if closeup else 2.15
		camera.look_at_from_position(center + axis * 5.0, center)
		player.seek(0.0 if i == 0 else player.current_animation_length / 2.0, true)
		await process_frame
		await RenderingServer.frame_post_draw
		var frame: Image = root.get_texture().get_image()
		if not frame or frame.get_size() != PANEL or not visible_model(frame):
			printerr("Failed capture for ", view)
			quit(4)
			return
		frame.convert(Image.FORMAT_RGB8)
		output.blit_rect(frame, Rect2i(Vector2i.ZERO, PANEL), Vector2i(i * PANEL.x, 0))
	if output.save_png("res://walk.png") != OK:
		printerr("Failed to save walk.png")
		quit(5)
		return
	print("CAPTURE_RESULT ", VIEWS)
	quit()


func visible_model(frame: Image) -> bool:
	var background: Color = frame.get_pixel(0, 0)
	var count: int = 0
	for y: int in range(0, PANEL.y, 4):
		for x: int in range(0, PANEL.x, 4):
			var diff: Color = frame.get_pixel(x, y) - background
			if absf(diff.r) + absf(diff.g) + absf(diff.b) > 0.12:
				count += 1
	return count > 900
