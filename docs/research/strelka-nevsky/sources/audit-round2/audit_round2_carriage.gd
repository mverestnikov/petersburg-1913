extends Node3D

## Reproducible inspection scene for the audit-round2 horse and carriage.
## It deliberately lives outside the main scene and does not alter gameplay.
const HORSE = "res://horse.glb"
const CARRIAGE = "res://carriage.glb"
var horse: Node3D
var carriage: Node3D
var rig: Node3D
var elapsed := 0.0
var traveled := 0.0
const SPEED := 0.8
const WHEEL_RADIUS := 0.30

func _ready() -> void:
	# Copy the two GLBs beside this script before launching the scene from an
	# isolated Godot project; the repository keeps the source files unchanged.
	rig = Node3D.new()
	rig.name = "MovingRig"
	add_child(rig)
	horse = load(HORSE).instantiate()
	carriage = load(CARRIAGE).instantiate()
	# The imported horse already faces +X. Keep the nose ahead of the tail and
	# put the carriage behind it, so the rig's +X motion is physically coherent.
	horse.position = Vector3(1.35, 0, 0)
	carriage.position = Vector3(-1.35, 0.30, 0)
	rig.add_child(horse)
	rig.add_child(carriage)
	make_harness()
	make_wheels()
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(16, 8)
	floor.mesh = plane
	add_child(floor)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -30, 0)
	light.light_energy = 1.0
	add_child(light)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 2.6, 8.0)
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.8, 0))
	var player := horse.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if player:
		player.play("Walk")

func make_harness() -> void:
	for z in [-0.17, 0.17]:
		var a := Vector3(-0.49, 0.47, z)
		var b := Vector3(0.34, 0.82, z)
		var m := (a + b) * 0.5 + Vector3(0, 0.07, 0)
		for pair in [[a, a.lerp(m, 0.5)], [a.lerp(m, 0.5), m], [m, m.lerp(b, 0.5)], [m.lerp(b, 0.5), b]]:
			var beam := MeshInstance3D.new()
			var box := BoxMesh.new()
			var p0: Vector3 = pair[0]
			var p1: Vector3 = pair[1]
			box.size = Vector3((p1 - p0).length(), 0.05, 0.05)
			beam.mesh = box
			var metal := StandardMaterial3D.new()
			metal.albedo_color = Color(0.65, 0.68, 0.72)
			beam.material_override = metal
			beam.position = (p0 + p1) * 0.5
			beam.rotation.y = -(p1 - p0).angle_to(Vector3.RIGHT)
			rig.add_child(beam)

func make_wheels() -> void:
	# The downloaded GLB already contains the real wheel geometry. It is a
	# single static mesh, so do not overlay fake cylinders or claim wheel-bone
	# animation that the source does not provide.
	pass

func _process(delta: float) -> void:
	elapsed += delta
	traveled += SPEED * delta
	rig.position.x = traveled
