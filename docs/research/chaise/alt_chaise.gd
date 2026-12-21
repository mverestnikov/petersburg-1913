extends Node3D
## Standalone two-wheel test. Coordinates are in metres, +X is forward.

const RADIUS := 0.43
const SPEED := 0.95
const PHASES := 24
const TOLERANCE := 0.005

var rig := Node3D.new()
var wheels: Array[Node3D] = []
var traveled := 0.0


func _ready() -> void:
	add_child(rig)
	var horse := (load("res://horse.glb") as PackedScene).instantiate() as Node3D
	horse.scale = Vector3.ONE * (1.60 / 4.82)
	horse.rotation.y = PI / 2.0
	horse.position.y = 0.004
	rig.add_child(horse)
	var player := horse.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var skeleton := horse.find_child("Skeleton3D", true, false) as Skeleton3D
	if not player or not player.has_animation("Walk") or not skeleton:
		push_error("Missing horse skeleton or Walk")
		get_tree().quit(1)
		return
	player.get_animation("Walk").loop_mode = Animation.LOOP_LINEAR
	player.play("Walk")
	make_chaise()
	make_stage()
	if not check_walk(player, skeleton) or not check_wheels():
		get_tree().quit(1)
		return
	set_distance(0.0)
	player.seek(0.0, true)
	if DisplayServer.get_name() == "headless":
		get_tree().quit()


func material(color: String) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = Color(color)
	return result


func part(parent: Node3D, mesh: Mesh, pos: Vector3, finish: Material) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.position = pos
	obj.material_override = finish
	parent.add_child(obj)
	return obj


func box(parent: Node3D, pos: Vector3, size: Vector3, finish: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return part(parent, mesh, pos, finish)


func make_chaise() -> void:
	var wood := material("764024")
	var iron := material("302725")
	var leather := material("482726")
	var body := Node3D.new()
	body.position.x = -1.55
	rig.add_child(body)
	box(body, Vector3(0, 0.58, 0), Vector3(1.05, 0.12, 1.0), wood)
	box(body, Vector3(-0.09, 0.73, 0), Vector3(0.54, 0.18, 0.78), wood)
	box(body, Vector3(-0.09, 0.87, 0), Vector3(0.62, 0.10, 0.84), leather)
	box(body, Vector3(-0.38, 1.10, 0), Vector3(0.12, 0.48, 0.84), leather)
	box(body, Vector3(0, RADIUS, 0), Vector3(0.09, 0.18, 1.10), iron)
	for side: int in [-1, 1]:
		var hub := Node3D.new()
		hub.name = "LeftWheel" if side < 0 else "RightWheel"
		hub.position = Vector3(0, RADIUS, side * 0.56)
		body.add_child(hub)
		wheels.append(hub)
		var torus := TorusMesh.new()
		torus.inner_radius = RADIUS - 0.06
		torus.outer_radius = RADIUS
		part(hub, torus, Vector3.ZERO, iron).rotation.x = PI / 2.0
		var axle := CylinderMesh.new()
		axle.top_radius = 0.07
		axle.bottom_radius = 0.07
		axle.height = 0.14
		part(hub, axle, Vector3.ZERO, iron).rotation.x = PI / 2.0
		for i: int in 8:
			var angle := i * TAU / 8.0
			var center := Vector3(cos(angle), sin(angle), 0) * 0.20
			box(hub, center, Vector3(0.40, 0.025, 0.025), wood).rotation.z = angle
		var start := Vector3(-1.06, 0.58, side * 0.26)
		var end := Vector3(0.44, 0.84, side * 0.26)
		var size := Vector3(start.distance_to(end), 0.04, 0.04)
		var beam := box(rig, (start + end) / 2.0, size, wood)
		beam.rotation.z = atan2(end.y - start.y, end.x - start.x)


func make_stage() -> void:
	box(self, Vector3(0, -0.02, 0), Vector3(14, 0.04, 12), material("bba886"))
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -30, 0)
	light.shadow_enabled = true
	add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.8
	camera.position = Vector3(2, 2.7, 8)
	add_child(camera)
	camera.look_at(Vector3(-0.4, 0.8, 0))


func _process(delta: float) -> void:
	traveled = wrapf(traveled + SPEED * delta, -1.0, 1.0)
	set_distance(traveled)


func set_distance(distance: float) -> void:
	rig.position.x = distance
	for wheel in wheels:
		wheel.rotation.z = -distance / RADIUS


func check_walk(player: AnimationPlayer, skeleton: Skeleton3D) -> bool:
	var leg := skeleton.find_bone("FrontLowerLeg.L")
	var head := skeleton.find_bone("Head")
	if leg < 0 or head < 0:
		push_error("Missing FrontLowerLeg.L or Head")
		return false
	player.seek(0.0, true)
	var facing := skeleton.global_basis * skeleton.get_bone_global_pose(head).origin
	if facing.x <= absf(facing.z):
		push_error("Horse is facing away from the direction of travel")
		return false
	var start := skeleton.get_bone_global_pose(leg).origin
	player.seek(player.current_animation_length * 0.25, true)
	var end := skeleton.get_bone_global_pose(leg).origin
	var movement := (skeleton.global_basis * (end - start)).length()
	if movement < 0.001:
		push_error("Walk did not move the leg")
		return false
	print("Walk leg displacement (m): ", movement)
	return true


func surface_min_y(wheel: Node3D) -> float:
	var lowest := INF
	for child in wheel.find_children("*", "MeshInstance3D", true, false):
		var obj := child as MeshInstance3D
		for index in obj.mesh.get_surface_count():
			var arrays := obj.mesh.surface_get_arrays(index)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for vertex in vertices:
				lowest = minf(lowest, (obj.global_transform * vertex).y)
	return lowest


func check_wheels() -> bool:
	var worst := 0.0
	if wheels.size() != 2:
		push_error("Expected two independent wheels")
		return false
	for i: int in PHASES:
		var angle := TAU * i / PHASES
		set_distance(angle * RADIUS)
		for wheel in wheels:
			if not wheel.global_basis.z.is_equal_approx(Vector3.BACK):
				push_error("Tilted wheel at phase %d" % i)
				return false
			var expected := Vector3(cos(angle), -sin(angle), 0)
			if not wheel.global_basis.x.is_equal_approx(expected):
				push_error("Wrong wheel rotation at phase %d" % i)
				return false
			var error := absf(surface_min_y(wheel))
			if not is_finite(error) or error > TOLERANCE:
				push_error("Wheel %s at phase %d, floor error %f m" % [wheel.name, i, error])
				return false
			worst = maxf(worst, error)
	print("PASS chaise wheels=2 phases=", PHASES, " max_abs_y_m=", worst)
	return true
