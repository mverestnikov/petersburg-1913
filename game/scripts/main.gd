extends "res://scripts/city.gd"

@export var pitch: float = 60
@export var yaw: float = 39
@export var width: float = 44
@export var force_touch: bool = false
var player: CharacterBody3D = CharacterBody3D.new()
var camera: Camera3D = Camera3D.new()
var hud: CanvasLayer = preload("res://scripts/hud.gd").new()
var hero: Node3D
var phase: float = 0
var hidden_parts: Array[Node3D] = []

func _ready() -> void:
	add_child(player)
	player.collision_mask = 2
	player.position = Vector3(34,0,-3.9)
	solid(player,Vector3(0,.9,0),Vector3(.58,1.8,.58))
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
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.rotation_degrees = Vector3(-pitch,yaw,0)
	add_child(camera)
	camera.position = player.position + camera.basis.z*95
	camera.size = width
	build()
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

func walk(v: Vector2,run: bool,dt: float) -> void:
	player.velocity = direction(v.limit_length())*(5.0 if run else 1.8)
	player.move_and_slide()
	var speed: float = player.velocity.length()
	if speed > .01:
		hero.rotation.y = lerp_angle(hero.rotation.y,atan2(player.velocity.x,player.velocity.z),1-exp(-14*dt))
		phase += dt*speed*3.6
	stride(hero,sin(phase)*minf(speed,.55))
	camera.position = camera.position.lerp(player.position+camera.basis.z*95,1-exp(-7*dt))

func _physics_process(dt: float) -> void:
	var v: Vector2 = Vector2(key(KEY_D,KEY_RIGHT)-key(KEY_A,KEY_LEFT),key(KEY_S,KEY_DOWN)-key(KEY_W,KEY_UP))
	walk(v+hud.stick,Input.is_key_pressed(KEY_SHIFT) or hud.running,dt)
	width = clampf(width+dt*26*(key(KEY_MINUS,KEY_KP_SUBTRACT)-key(KEY_EQUAL,KEY_KP_ADD)),23,110)
	camera.size = width
	traffic(dt)
	hud.pos = Vector2(player.position.x,player.position.z)
	for part in hidden_parts:
		part.show()
	hidden_parts.clear()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(player.position+Vector3.UP*.7,player.position+camera.basis.z*95,2)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for i in 6:
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			break
		hidden_parts.append(hit.collider)
		hit.collider.hide()
		query.exclude = query.exclude + [hit.rid]
