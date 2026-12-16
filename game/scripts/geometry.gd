extends Node3D

var brush: SurfaceTool
var target: Node3D
var cube: BoxMesh = BoxMesh.new()
var tube: CylinderMesh = CylinderMesh.new()
var ball: SphereMesh = SphereMesh.new()
var paint: ShaderMaterial = ShaderMaterial.new()

# Legacy pieces are defined by a fixed palette. Send a per-face material
# index in UV.x before indexing so neighbouring surfaces never share a seam.
enum Finish { STONE, PLASTER, GRANITE, BRICK, WOOD, METAL, GRASS, CANVAS, GLASS, LIT, WATER }
const TILES: Dictionary = {
	"limestone":"lime", "plaster":"plaster", "granite":"granite_tile",
	"brick":"brick_wall_005", "wood":"oak", "metal":"patina",
	"turf":"grass", "canvas":"wool"
}
var finishes: Dictionary[String,int] = {}

func _init() -> void:
	tube.radial_segments = 12
	tube.rings = 0
	ball.radial_segments = 12
	ball.rings = 6
	paint.shader = preload("res://assets/materials/city.gdshader")
	for slot: String in TILES:
		paint.set_shader_parameter(slot,load("res://assets/materials/detail/"+TILES[slot]+".png"))
	var palette: Dictionary = {
		Finish.PLASTER:"bd856b 98a699 d1ab71 b77462 697575",
		Finish.GRANITE:"92867d 887e79 9d8b81 847575 855b4b ac8974 968578 59535a 827768 ad9c84",
		Finish.WOOD:"693c30 55332c 674732 654137 473531 503c32 805a39 473730 9a7646",
		Finish.METAL:"22303b 3b676a 354847 324a46 44605a 4c665c 334440 405651 673534 ba9457 385052 456b67 be9147 cd9f57",
		Finish.GRASS:"46583f 516440 4c6143 637244 536744",
		Finish.CANVAS:"633342 c9ae85 382822 372729 48322a 261e1b 834e35 73432e 4e3129",
		Finish.GLASS:"344456 436072 3e515d 354954 93b9b8",
		Finish.LIT:"ffbe62 e6ad65",
		Finish.WATER:"284457 486876 577683"
	}
	for id: int in palette:
		for tint: String in palette[id].split(" "):
			finishes[tint] = id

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
	brush.index()
	mesh.mesh = brush.commit()
	target.add_child(mesh)
	return mesh

func piece(x: float,y: float,z: float,w: float,h: float,d: float,color: String,kind: int = 0,angle: float = 0,axis: Vector3 = Vector3.FORWARD,finish_id: int = -1) -> void:
	var src: PrimitiveMesh = cube if kind == 0 else (tube if kind == 1 else ball)
	var data: Array = src.surface_get_arrays(0)
	var pts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var scale3: Vector3 = Vector3(w,h if kind == 0 else h*.5,d)
	var rot: Basis = Basis(axis,angle)
	brush.set_color(Color(color))
	brush.set_uv(Vector2(finish_id if finish_id>=0 else finishes.get(color,Finish.STONE),0))
	for i in indices:
		brush.set_normal(rot*(norms[i]/scale3).normalized())
		brush.add_vertex(Vector3(x,y,z)+rot*(pts[i]*scale3))

# Open band between two circular profiles. Adjacent bands share a rim.
func band(x: float,z: float,y: float,r: float,top: float,r2: float,color: String,steps: int = 32,fluted: bool = false) -> void:
	brush.set_color(Color(color))
	brush.set_uv(Vector2(finishes.get(color,Finish.STONE),0))
	for i in steps:
		var a: float = i*TAU/steps
		var b: float = (i+1)*TAU/steps
		for corner: int in [0,2,1,1,2,3]:
			var angle: float = a if corner%2==0 else b
			var radius: float = r if corner<2 else r2
			if fluted and (i+corner%2)%2==1:
				radius *= .94
			var normal_angle: float = angle+(.32 if i%2==0 else -.32) if fluted else angle
			var normal: Vector3 = Vector3(sin(normal_angle), (r-r2)/(top-y), cos(normal_angle))
			brush.set_normal(normal.normalized())
			brush.add_vertex(Vector3(x+radius*sin(angle),y if corner<2 else top,z+radius*cos(angle)))

func beam(a: Vector3,b: Vector3,width: float,color: String) -> void:
	var direction: Vector3 = b-a
	var center: Vector3 = (a+b)*.5
	var axis: Vector3 = Vector3.UP.cross(direction).normalized()
	if axis.is_zero_approx():
		axis = Vector3.RIGHT
	piece(center.x,center.y,center.z,width,direction.length(),width,color,0,Vector3.UP.angle_to(direction),axis)
