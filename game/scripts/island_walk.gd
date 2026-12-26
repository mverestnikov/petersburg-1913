extends Node3D

const District = preload("res://district/main.gd")
var island := District.new()
var record: Dictionary
var points := PackedVector2Array()
var motor := PackedVector2Array()
var motor_labels: Dictionary
var motor_stops: Dictionary
var labels: Dictionary
var stops: Dictionary
var surface: ArrayMesh
var road: ArrayMesh
var building_faces: PackedVector3Array

func _ready() -> void:
	record = JSON.parse_string(FileAccess.get_file_as_string("res://district/island_walk.json.bin"))
	for p: Array in record.points:
		points.append(Vector2(p[0],p[1]))
	for p: Array in record.motor:
		motor.append(Vector2(p[0],p[1]))
	for key: String in record.motor_stops:
		var index: int = record.motor_stops[key][0]
		motor_stops[key] = index
		motor_labels[index] = record.motor_stops[key][1]
	for key: String in record.stops:
		var index: int = record.stops[key][0]
		stops[key] = index
		labels[index] = record.stops[key][1]
	island.attached_crop = true
	island.playable = true
	island.prefix = "vo_"
	island.position = Vector3(record.offset[0],0,record.offset[1])
	add_child(island)
	var file := FileAccess.open("res://district/island_walk.bin",FileAccess.READ)
	surface = draw_mesh(read_vertices(file),Color("b3a99c"))
	road = draw_mesh(read_vertices(file),Color("807a75"))
	draw_mesh(read_vertices(file),Color("b3a392"))
	building_faces = read_vertices(file)

func read_vertices(file: FileAccess) -> PackedVector3Array:
	var vertices := PackedVector3Array()
	vertices.resize(file.get_32())
	for i in vertices.size():
		vertices[i] = Vector3(file.get_float(),file.get_float(),file.get_float())
	return vertices

func draw_mesh(vertices: PackedVector3Array, color: Color) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in vertices:
		tool.add_vertex(v)
	tool.generate_normals()
	var mesh := tool.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = .93
	mesh.surface_set_material(0,material)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)
	return mesh

func install_surfaces(walls: StaticBody3D, footing: StaticBody3D) -> void:
	var ground := CollisionShape3D.new()
	ground.shape = surface.create_trimesh_shape()
	footing.add_child(ground)
	var street := CollisionShape3D.new()
	street.shape = road.create_trimesh_shape()
	footing.add_child(street)
	var original := CollisionShape3D.new()
	original.shape = island.surface_mesh.create_trimesh_shape()
	original.position = island.position
	footing.add_child(original)
	var body := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(building_faces)
	body.shape = shape
	walls.add_child(body)
