extends "res://scripts/city.gd"

const VISIBILITY = preload("res://district/visibility.gd")

@export_group("Camera")
@export var perspective: bool = true
@export_range(10,75) var pitch: float = 14
@export_range(35,80) var horizontal_fov: float = 77
@export var yaw: float = 98
@export var width: float = 22
@export_group("")
@export var force_touch: bool = false
var player: CharacterBody3D = CharacterBody3D.new()
var camera: Camera3D = Camera3D.new()
var hud: CanvasLayer = preload("res://scripts/hud.gd").new()
var hero: Node3D
var phase: float = 0
var hidden_parts: Array[Node3D] = []

func spawn_player() -> void:
	add_child(player)
	player.collision_mask = 2
	player.position = Vector3(34,0,-3.9)
	solid(player,Vector3(0,.9,0),Vector3(.58,1.8,.58))
	spawn_visual()

func spawn_visual() -> void:
	hero = person(player,"ad4232")
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = .61
	torus.outer_radius = .68
	ring.mesh = torus
	var halo: StandardMaterial3D = StandardMaterial3D.new()
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.albedo_color = Color("ffe6ac")
	ring.material_override = halo
	player.add_child(ring)
	ring.position.y = .08

func _ready() -> void:
	spawn_player()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE if perspective else Camera3D.PROJECTION_ORTHOGONAL
	camera.fov = horizontal_fov
	camera.near = .25
	camera.far = VISIBILITY.FAR
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.rotation_degrees = Vector3(-pitch,yaw,0)
	add_child(camera)
	camera.position = camera_target()
	camera.size = width
	build()
	if not perspective:
		# Orthographic rays start 95 m behind the focus plane.
		get_viewport().world_3d.environment.fog_density = .00085
	add_child(hud)
	hud.map_yaw = yaw
	hud.touch = force_touch

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		hud.touch = force_touch
		if e.keycode == KEY_E:
			hud.act()
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			width -= 3
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			width += 3

func key(a: Key,b: Key) -> float:
	return float(Input.is_physical_key_pressed(a) or Input.is_key_pressed(b))

func direction(v: Vector2) -> Vector3:
	var d: Vector3 = camera.basis.z
	d.y = 0
	return camera.basis.x*v.x + d.normalized()*v.y

func camera_target() -> Vector3:
	# Keep the same horizontal span at the focus plane in either projection.
	if not perspective:
		return player.position + camera.basis.z*95
	var distance: float = width/(2*tan(deg_to_rad(horizontal_fov*.5)))
	var aspect: float = camera.get_viewport().get_visible_rect().size.aspect()
	# Leave more space ahead, including on wide touch screens.
	return player.position + camera.basis.z*distance + camera.basis.y*(width*.21/aspect)

func walk(v: Vector2,run: bool,dt: float) -> void:
	player.velocity = direction(v.limit_length())*(5.0 if run else 1.8)
	player.move_and_slide()
	var speed: float = player.velocity.length()
	if speed > .01:
		hero.rotation.y = lerp_angle(hero.rotation.y,atan2(player.velocity.x,player.velocity.z),1-exp(-14*dt))
		phase += dt*speed*3.6
	stride(hero,sin(phase)*minf(speed,.55))
	camera.position = camera.position.lerp(camera_target(),1-exp(-7*dt))

func _physics_process(dt: float) -> void:
	var v: Vector2 = Vector2(key(KEY_D,KEY_RIGHT)-key(KEY_A,KEY_LEFT),key(KEY_S,KEY_DOWN)-key(KEY_W,KEY_UP))
	walk(v+hud.stick,Input.is_key_pressed(KEY_SHIFT) or hud.running,dt)
	width = clampf(width+dt*26*(key(KEY_MINUS,KEY_KP_SUBTRACT)-key(KEY_EQUAL,KEY_KP_ADD)),16,110)
	camera.size = width
	traffic(dt)
	hud.pos = Vector2(player.position.x,player.position.z)
	update_occlusion()

func update_occlusion() -> void:
	var blockers: Array[Node3D] = []
	var excluded: Array[RID] = []
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for height: float in [.15,.95,1.82]:
		var start: Vector3 = player.position + Vector3.UP*height
		var end: Vector3 = camera.global_position
		if not perspective:
			end = start + camera.basis.z*95
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start,end,2)
		ray.hit_from_inside = true
		while excluded.size()<16:
			ray.exclude = excluded
			var hit: Dictionary = space.intersect_ray(ray)
			if hit.is_empty():
				break
			excluded.append(hit.rid)
			blockers.append(hit.collider)
	for part in hidden_parts:
		if not blockers.has(part):
			part.show()
	for part in blockers:
		if not hidden_parts.has(part):
			part.hide()
	hidden_parts = blockers
