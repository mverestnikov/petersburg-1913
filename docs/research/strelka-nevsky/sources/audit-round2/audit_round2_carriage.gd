extends Node3D

## Reproducible inspection scene for the audit-round2 horse and carriage.
## It deliberately lives outside the main scene and does not alter gameplay.
const HORSE = "res://horse.glb"
const CARRIAGE = "res://carriage.glb"
var horse: Node3D
var carriage: Node3D
var wheels: Array[MeshInstance3D] = []
var elapsed := 0.0

func _ready() -> void:
	# Copy the two GLBs beside this script before launching the scene from an
	# isolated Godot project; the repository keeps the source files unchanged.
	horse = load(HORSE).instantiate()
	carriage = load(CARRIAGE).instantiate()
	horse.position = Vector3(-1.8, 0, 0)
	carriage.position = Vector3(1.4, 0.04, 0)
	add_child(horse)
	add_child(carriage)
	make_harness()
	make_wheels()
	var player := horse.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if player:
		player.play("Walk")

func make_harness() -> void:
	for z in [-0.55, 0.55]:
		var beam := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(2.8, 0.06, 0.06)
		beam.mesh = box
		beam.position = Vector3(-0.2, 0.9, z)
		add_child(beam)

func make_wheels() -> void:
	for x in [0.9, 1.8]:
		for z in [-0.7, 0.7]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.48
			cylinder.bottom_radius = 0.48
			cylinder.height = 0.12
			wheel.mesh = cylinder
			wheel.position = Vector3(x, 0.5, z)
			wheel.rotation_degrees.x = 90
			add_child(wheel)
			wheels.append(wheel)

func _process(delta: float) -> void:
	elapsed += delta
	for wheel in wheels:
		wheel.rotation.x += delta * 2.0
	horse.position.x = -1.8 + sin(elapsed * 0.55) * 0.35
	carriage.position.x = 1.4 + sin(elapsed * 0.55) * 0.35
