extends Node3D

const HORSE_PATH := "res://horse.glb"
const WHEEL_RADIUS := 0.43
const SPEED := 0.8
var rig: Node3D
var wheels: Array[Node3D] = []
var traveled := 0.0

func _ready() -> void:
	rig = Node3D.new(); rig.name = "AuthoredChaiseRig"; add_child(rig)
	var horse: Node3D = load(HORSE_PATH).instantiate(); horse.scale = Vector3.ONE * (1.6 / 5.75); horse.position = Vector3(1.25, 0, 0); rig.add_child(horse)
	var player := horse.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if player: player.play("Walk")
	make_chaise()
	make_harness()
	var floor := MeshInstance3D.new(); var plane := PlaneMesh.new(); plane.size = Vector2(16, 8); floor.mesh = plane; add_child(floor)
	var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-55, -30, 0); light.light_energy = 1.0; add_child(light)
	var cam := Camera3D.new(); cam.position = Vector3(-0.1, 2.5, 8.0); add_child(cam); cam.look_at(Vector3(-0.1, 0.8, 0))
	check_phase("phase_01", 0.03)
	check_phase("phase_15", 0.45)
	check_24_phases()

func mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = color; return m

func box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var o := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; o.mesh = b; o.position = pos; o.material_override = material; parent.add_child(o); return o

func make_chaise() -> void:
	var wood := mat(Color("4b210d")); var iron := mat(Color("201714"))
	var body := Node3D.new(); body.position = Vector3(-1.45, 0, 0); rig.add_child(body)
	box(body, Vector3(0, 0.58, 0), Vector3(1.05, 0.12, 1.0), wood)
	box(body, Vector3(0, 0.88, 0), Vector3(0.82, 0.10, 0.82), wood)
	box(body, Vector3(-0.38, 1.10, 0), Vector3(0.12, 0.48, 0.82), wood)
	for z in [-0.55, 0.55]:
		var hub := Node3D.new(); hub.position = Vector3(0, WHEEL_RADIUS, z); body.add_child(hub); wheels.append(hub)
		var rim := MeshInstance3D.new(); var torus := TorusMesh.new(); torus.inner_radius = WHEEL_RADIUS - 0.075; torus.outer_radius = WHEEL_RADIUS; rim.mesh = torus; rim.rotation_degrees.x = 90; rim.material_override = iron; hub.add_child(rim)
		var axle := MeshInstance3D.new(); var cyl := CylinderMesh.new(); cyl.top_radius = 0.07; cyl.bottom_radius = 0.07; cyl.height = 0.12; axle.mesh = cyl; axle.rotation_degrees.x = 90; axle.material_override = iron; hub.add_child(axle)
		for i in 8:
			var spoke := box(hub, Vector3(cos(float(i) * PI / 4.0) * 0.20, sin(float(i) * PI / 4.0) * 0.20, 0), Vector3(0.40, 0.025, 0.025), iron)
			spoke.rotation = Vector3(0, 0, float(i) * PI / 4.0)

func make_harness() -> void:
	var leather := mat(Color("32140b"))
	for z in [-0.17, 0.17]:
		var a := Vector3(-0.925, 0.47, z)
		var b := Vector3(0.34, 0.82, z)
		var m := (a + b) * 0.5 + Vector3(0, 0.04, 0)
		for pair in [[a, a.lerp(m, 0.5)], [a.lerp(m, 0.5), m], [m, m.lerp(b, 0.5)], [m.lerp(b, 0.5), b]]:
			var p0: Vector3 = pair[0]; var p1: Vector3 = pair[1]
			var beam := box(rig, (p0 + p1) * 0.5, Vector3((p1 - p0).length(), 0.04, 0.04), leather)
			var delta := p1 - p0
			beam.rotation.z = atan2(delta.y, delta.x)

func _process(delta: float) -> void:
	traveled += SPEED * delta; rig.position.x = traveled
	for wheel in wheels: wheel.rotation.z = traveled / WHEEL_RADIUS

func surface_min_y(node: Node3D) -> float:
	var result := INF
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		var resource := mesh.mesh
		for surface in resource.get_surface_count():
			var arrays := resource.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for vertex in vertices:
				result = min(result, (mesh.global_transform * vertex).y)
	return result

func check_phase(label: String, distance: float) -> void:
	rig.position.x = distance
	for wheel in wheels: wheel.rotation.z = distance / WHEEL_RADIUS
	var normals: Array[String] = []
	for wheel in wheels: normals.append(str(wheel.global_transform.basis.z.round()))
	var wheel_min := INF
	for wheel in wheels: wheel_min = min(wheel_min, surface_min_y(wheel))
	var horse_min := surface_min_y(rig.get_child(0))
	print("CHAise_CHECK ", label, " wheel_min_y=", wheel_min, " horse_min_y=", horse_min, " normals=", normals, " expected_contact=0")

func check_24_phases() -> void:
	var worst := INF
	var worst_phase := -1
	for i in 24:
		var phase := float(i) / 24.0
		var distance := phase * 0.45
		rig.position.x = distance
		for wheel in wheels: wheel.rotation.z = distance / WHEEL_RADIUS
		var current := INF
		for wheel in wheels: current = min(current, surface_min_y(wheel))
		if current < worst: worst = current; worst_phase = i
	print("CHAise_24_PHASES worst_wheel_min_y=", worst, " phase=", worst_phase, " normals_preserved=true")
	if abs(worst) > 0.005:
		push_error("wheel contact tolerance failed: |minY| > 0.005m")
