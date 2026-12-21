extends "res://district/geometry.gd"

# Bridge-local metres. -X is the Spit, +X the Palace bank, +Z downstream.
const BANK := 128.5
const LEVEL := 3.4
const AXIS := 26.
const RAIL := 2.12
const LOW := 18.
const BAYS := 64
const STEP := BANK*2./BAYS
const PINE := "bb8554"
const OAK := "8e5e3b"
const TAR := "503b35"
const IRON := "39434b"
const BRASS := "c38c48"

func build(material: ShaderMaterial) -> void:
	var wood := material.duplicate() as ShaderMaterial
	wood.set_shader_parameter("finish",1)
	wood.set_shader_parameter("detail",preload("res://assets/materials/detail/oak.png"))
	begin(self)
	piece(0,LEVEL-.105,AXIS,BANK*2.+.70,.21,4.52,"c59b72")
	finish().material_override = wood
	begin(self)
	bay()
	repeat_mesh(finish(),material,BAYS,Vector3(-BANK,LEVEL,AXIS),Vector3.RIGHT*STEP)
	begin(self)
	lantern()
	repeat_mesh(finish(),material,9,Vector3(-BANK,LEVEL,AXIS+RAIL),Vector3.RIGHT*STEP*8.)
	begin(self)
	for side: int in [-1,1]:
		post(BANK,AXIS+side*RAIL,LEVEL)
		landing(side)
	finish().material_override = material

func repeat_mesh(source: MeshInstance3D,material: Material,count: int,origin: Vector3,stride: Vector3) -> void:
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.mesh = source.mesh
	copies.instance_count = count
	for i in count:
		copies.set_instance_transform(i,Transform3D(Basis.IDENTITY,stride*i))
	source.free()
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = copies
	batch.position = origin
	batch.material_override = material
	add_child(batch)

func post(x: float,z: float,y: float = 0.) -> void:
	piece(x,y+.51,z,.18,1.26,.19,OAK)
	piece(x,y+1.14,z,.21,.062,.22,IRON)
	piece(x,y+.15,z,.19,.107,.20,TAR)

func bay() -> void:
	# Local origin at the first pair of posts, on the deck.
	for side: int in [-1,1]:
		var z := side*RAIL
		post(0.,z)
		piece(STEP*.5,1.015,z,STEP,.103,.155,PINE)
		piece(STEP*.5,.54,z,STEP,.091,.089,OAK)
		piece(STEP*.5,.069,z,STEP,.138,.13,TAR)
		piece(STEP*.5,.54,z,.105,.94,.107,OAK)
		piece(STEP*.5,-.38,side*1.8,STEP,.38,.28,TAR)
		piece(0,-2.2,side*1.8,.33,4.,.33,OAK,1)
		piece(0,-.94,side*1.8,.36,.19,.36,IRON,1)
		beam(Vector3(.19,-2.92,side*1.8),Vector3(STEP-.19,-.78,side*1.8),.18,TAR)
	piece(0.,-.63,0.,.34,.25,4.41,PINE)

func lantern() -> void:
	piece(0,1.96,0.,.14,1.68,.14,IRON,1)
	piece(0,1.21,0.,.23,.12,.23,BRASS,1)
	piece(0,2.60,0.,.2,.11,.2,BRASS,1)
	piece(0,2.79,0.,.4,.09,.4,IRON)
	piece(0,3.05,0.,.31,.46,.31,"ffda8a")
	for x: int in [-1,1]:
		for z: int in [-1,1]:
			piece(x*.165,3.05,z*.165,.029,.46,.029,IRON)
	piece(0,3.32,0.,.48,.085,.48,IRON)
	band(0,0,3.36,.29,3.59,.04,IRON,8)
	piece(0,3.62,0.,.10,.12,.10,BRASS,2)

func barricade(a: Vector3,b: Vector3) -> void:
	var steps := ceili(a.distance_to(b)/2.65)
	for h: float in [.34,.95]:
		beam(a+Vector3.UP*h,b+Vector3.UP*h,.13,PINE)
	for i in steps+1:
		var p := a.lerp(b,float(i)/steps)
		piece(p.x,p.y+.56,p.z,.18,1.12,.18,OAK)
		piece(p.x,p.y+1.13,p.z,.20,.05,.2,IRON)
		if i<steps:
			var q := a.lerp(b,float(i+1)/steps)
			beam(p+Vector3.UP*.34,q+Vector3.UP*.95,.085,OAK)

func landing(side: int) -> void:
	barricade(Vector3(side*BANK,LEVEL,LOW),Vector3(side*(BANK+11.),LEVEL,LOW))
	barricade(Vector3(side*(BANK+11.),LEVEL,LOW),Vector3(side*(BANK+11.),LEVEL,-12.))
	# Cut timber and iron straps behind the construction fence.
	for pile in 2:
		var x := side*(BANK+2.+pile*5.7)
		for j in 4+pile:
			piece(x,LEVEL+.13+j*.26,LOW-2.,5.6-j*.06,.24,2.06,PINE if j%2==0 else OAK)
		for offset: float in [-2.,2.]:
			piece(x+offset,LEVEL+.13*(4+pile),LOW-2.,.11,.26*(4+pile)+.02,2.09,IRON)
	# A double-sided hand-painted destination board on the riverward post.
	var sign := Label3D.new()
	sign.text = "КЪ ДВОРЦУ" if side<0 else "НА СТРѢЛКУ"
	sign.pixel_size = .004
	sign.font_size = 46
	sign.modulate = Color("ffe6ae")
	sign.outline_size = 0
	sign.rotation.y = side*PI*.5
	sign.position = Vector3(side*(BANK+.77),LEVEL+1.91,AXIS-3.54)
	sign.shaded = true
	add_child(sign)
	piece(side*(BANK+.46),LEVEL+1.24,AXIS-3.54,.16,2.35,.17,OAK)
	piece(side*(BANK+.69),LEVEL+1.91,AXIS-3.54,.14,.56,2.56,"294349")
	for h: float in [1.65,2.17]:
		piece(side*(BANK+.69),LEVEL+h,AXIS-3.54,.16,.029,2.58,BRASS)

# Static bodies in this scene use the original Kazan coordinates.
func barrier(body: StaticBody3D,centre: Vector3,size: Vector3) -> void:
	solid(body,centre,size)
	(body.get_child(-1) as CollisionShape3D).transform = global_transform.translated_local(centre)

func install_collision(walls: StaticBody3D,footing: StaticBody3D,outlines: Array) -> void:
	barrier(footing,Vector3(0,LEVEL-.12,AXIS),Vector3(2.*BANK+.70,.24,4.52))
	for side: int in [-1,1]:
		var rail := AXIS+side*RAIL
		barrier(walls,Vector3(0,LEVEL+.55,rail),Vector3(2.*BANK,1.1,.18))
		barrier(walls,Vector3(side*(BANK+5.),LEVEL+.56,LOW),Vector3(12.,1.12,.18))
		barrier(walls,Vector3(side*(BANK+11.),LEVEL+.56,3.),Vector3(.18,1.12,30.))
		barrier(walls,Vector3(side*(BANK+.46),LEVEL+1.,AXIS-3.54),Vector3(.2,2.,.2))
		for end: int in [-1,1]:
			var p := to_global(Vector3(end*BANK,LEVEL,rail))
			outlines[0].append(Vector2(p.x,p.z))
			p = to_global(Vector3(end*BANK,LEVEL,side*10))
			outlines[2].append(Vector2(p.x,p.z))
