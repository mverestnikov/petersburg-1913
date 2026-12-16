extends Node3D

var brush: SurfaceTool
var target: Node3D
var cube: BoxMesh = BoxMesh.new()
var tube: CylinderMesh = CylinderMesh.new()
var ball: SphereMesh = SphereMesh.new()
var paint: StandardMaterial3D = StandardMaterial3D.new()

func _init() -> void:
	tube.radial_segments = 12
	tube.rings = 0
	ball.radial_segments = 12
	ball.rings = 6
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = .68

func group(parent: Node3D,p: Vector3 = Vector3.ZERO,block: bool = false) -> Node3D:
	var node: Node3D = StaticBody3D.new() if block else Node3D.new()
	if node is StaticBody3D:
		node.collision_layer = 2
	parent.add_child(node)
	node.position = p
	return node

func solid(parent: Node3D,p: Vector3,s: Vector3) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = s
	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = shape
	parent.add_child(col)
	col.position = p

func begin(node: Node3D) -> void:
	target = node
	brush = SurfaceTool.new()
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	brush.set_material(paint)

func finish() -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = brush.commit()
	target.add_child(mesh)
	return mesh

func piece(x: float,y: float,z: float,w: float,h: float,d: float,color: String,kind: int = 0,angle: float = 0,axis: Vector3 = Vector3.FORWARD) -> void:
	var src: PrimitiveMesh = cube if kind == 0 else (tube if kind == 1 else ball)
	var data: Array = src.surface_get_arrays(0)
	var pts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var scale3: Vector3 = Vector3(w,h if kind == 0 else h*.5,d)
	var rot: Basis = Basis(axis,angle)
	brush.set_color(Color(color))
	for i in indices:
		brush.set_normal(rot*(norms[i]/scale3).normalized())
		brush.add_vertex(Vector3(x,y,z)+rot*(pts[i]*scale3))
