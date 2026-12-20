extends "res://district/geometry.gd"

# Bridge-local metres. -X is the Spit, +X the Palace bank, +Z downstream.
const BANK := 128.5
const LEVEL := 3.4
const AXIS := 26.
const RAIL := 2.12
const END := 157.
const LOW := 18.
const HIGH := 45.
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
	var stone := material.duplicate() as ShaderMaterial
	stone.set_shader_parameter("finish",2)
	stone.set_shader_parameter("detail",preload("res://assets/materials/detail/granite_tile.png"))
	begin(self)
	piece(0,LEVEL-.105,AXIS,BANK*2.,.21,4.52,"c59b72")
	finish().material_override = wood
	begin(self)
	for side: int in [-1,1]:
		piece(side*(BANK+300.),LEVEL-2.2,0.,600.,4.4,1760.,"bba090")
		piece(side*(BANK+.2),.36,0.,.77,.72,1760.,"745d5b")
		for dir: int in [-1,1]:
			var edge := AXIS+dir*(RAIL+425.)
			piece(side*(BANK+.32),LEVEL+.35,edge,.64,.70,850.,"a88477")
			piece(side*(BANK+.32),LEVEL+.77,edge,.79,.14,850.,"cfb19a")
	finish().material_override = stone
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
		hut(side)
	finish().material_override = material
	backdrop(material)
	waterfront()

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
	var outer := side*END
	barricade(Vector3(outer,LEVEL,LOW),Vector3(outer,LEVEL,HIGH))
	for z: float in [LOW,HIGH]:
		barricade(Vector3(side*BANK,LEVEL,z),Vector3(outer,LEVEL,z))
	# Cut timber and iron straps behind the construction fence.
	for pile in 4:
		var x := side*(BANK+5.+pile*6.8)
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

# Reuse the district's distant linden and twin lamps. The alleys are
# outside the landing fences and never obstruct the playable footway.
func waterfront() -> void:
	var props := preload("res://district/lamps.gd").new()
	add_child(props)
	var street := ShaderMaterial.new()
	street.shader = preload("res://district/street.gdshader")
	street.set_shader_parameter("foliage",preload("res://district/foliage.png"))
	props.begin(props)
	props.brush.set_uv(Vector2.ZERO)
	props.linden(false)
	var tree := props.finish()
	var trees := MultiMesh.new()
	trees.transform_format = MultiMesh.TRANSFORM_3D
	trees.mesh = tree.mesh
	tree.free()
	var positions: Array[Transform3D] = []
	for side: int in [-1,1]:
		for i in range(-24,42):
			var z := i*8.
			if side>0 and z<47.: continue
			if side<0 and z<56. and z>-90.: continue
			var x := 162.+sin(i*.79)*1.8 if side<0 else 241.+cos(i*.38)*6.
			var size := 1.16+.21*cos(i*8.351)
			positions.append(Transform3D(Basis(Vector3.UP,i*2.35).scaled(Vector3.ONE*size),Vector3(x*side,LEVEL,z)))
		for i in 12:
			positions.append(Transform3D(Basis(Vector3.UP,i*1.35),Vector3(side*170,LEVEL,18.+i*8.)))
	trees.instance_count = positions.size()
	for i in positions.size():
		trees.set_instance_transform(i,positions[i])
	var row := MultiMeshInstance3D.new()
	row.multimesh = trees
	row.material_override = street
	add_child(row)
	props.begin(props)
	props.lamp(true)
	var lanterns := props.finish()
	for side: int in [-1,1]:
		var source := MeshInstance3D.new()
		source.mesh = lanterns.mesh
		add_child(source)
		repeat_mesh(source,street,31,Vector3(side*(BANK+.34),LEVEL+.84,-224.),Vector3.BACK*16.)
	lanterns.free()

# Tool sheds beyond the landward gate give the playable landings a back.
func hut(side: int) -> void:
	var x := side*(END+5.25)
	var z := LOW+5.
	piece(x,LEVEL+1.55,z,5.1,3.10,9.3,"946342")
	for i in 16:
		piece(x-side*2.57,LEVEL+.16+i*.18,z,.12,.166,9.35,"a16c4a" if i%3==0 else "ac7852")
	for dir: int in [-1,1]:
		piece(x+side*dir*1.41,LEVEL+3.46,z,3.12,.17,10.05,"475963",0,side*dir*.29)
		piece(x-side*2.64,LEVEL+1.54,z+dir*4.56,.18,3.08,.24,TAR)
		piece(x-side*2.66,LEVEL+1.73,z+dir*2.73,.11,1.53,1.76,"e0c493")
		piece(x-side*2.74,LEVEL+1.73,z+dir*2.73,.07,1.28,1.55,"394755")
		piece(x-side*2.8,LEVEL+1.73,z+dir*2.73,.04,1.3,.07,"e0c493")
		piece(x-side*2.8,LEVEL+1.92,z+dir*2.73,.04,.07,1.64,"e0c493")
	piece(x-side*2.69,LEVEL+1.22,z,.23,2.44,1.43,TAR)
	piece(x-side*2.82,LEVEL+1.15,z,.05,2.3,1.16,OAK)
	piece(x-side*2.94,LEVEL+2.55,z,1.32,.11,1.91,IRON,0,-side*.21)
	piece(x+.9,LEVEL+4.05,z+2.,.32,2.18,.32,IRON,1)
	piece(x+.9,LEVEL+5.14,z+2.,.48,.16,.48,TAR,1)

# Lower, simpler street walls behind the clearings for the landmarks.
func backdrop(material: Material) -> void:
	var palette := ["c89671","d8bea0","d9b670","90a897","dca67e","c9ada2"]
	begin(self)
	for side: int in [-1,1]:
		for i in range(-18,19):
			var z := i*36.
			var x := 223.+absf(z)*.21
			if z > -265. and z < 64.: x = 485.
			if side>0 and z<395.: x = 490.
			var h := 13.+posmod(i*7+side,9)
			piece(side*x,LEVEL+h*.5,z,34.,h,35.9,palette[posmod(i*side,6)])
			piece(side*x,LEVEL+h+.6,z,35.,1.4,36.,"625d5b")
			piece(side*x,LEVEL+h+2.,z-8.,3.,3.,2.5,"985d48")
			for floor_id in 4:
				for j in 9:
					var a := Vector3(side*(x-17.02),LEVEL+h*(floor_id+.20)*.246,z+j*4.-16.)
					var up := Vector3.UP*h*.138
					var along := Vector3.BACK*side*1.76
					brush.set_color(Color("454556"))
					brush.set_normal(Vector3.LEFT*side)
					for v: Vector3 in [a,a+up,a+along,a+along,a+up,a+along+up]:
						brush.add_vertex(v)
	finish().material_override = material

func install_collision(walls: StaticBody3D,footing: StaticBody3D,outlines: Array) -> void:
	solid(footing,Vector3(0,LEVEL-.12,AXIS),Vector3(2.*BANK,.24,4.52))
	for side: int in [-1,1]:
		var x := (END+BANK)*.5*side
		var mid := (HIGH+LOW)*.5
		solid(footing,Vector3(x,LEVEL-.12,mid),Vector3(END-BANK,.24,HIGH-LOW))
		solid(walls,Vector3(side*END,LEVEL+.57,mid),Vector3(.18,1.14,HIGH-LOW))
		outlines[0].append_array([Vector2(side*END,LOW),Vector2(side*END,HIGH)])
		for z: float in [LOW,HIGH]:
			solid(walls,Vector3(x,LEVEL+.57,z),Vector3(END-BANK,1.14,.18))
			outlines[0].append_array([Vector2(side*BANK,z),Vector2(side*END,z)])
		for dir: int in [-1,1]:
			var edge := AXIS+dir*RAIL
			var limit := LOW if dir<0 else HIGH
			solid(walls,Vector3(side*(BANK+.32),LEVEL+.42,(edge+limit)*.5),Vector3(.70,.84,absf(edge-limit)))
			outlines[1].append_array([Vector2(side*BANK,edge),Vector2(side*BANK,edge+dir*180.)])
		var rail := AXIS+side*RAIL
		solid(walls,Vector3(0,LEVEL+.55,rail),Vector3(2.*BANK,1.1,.18))
		outlines[0].append_array([Vector2(-BANK,rail),Vector2(BANK,rail)])
		outlines[2].append_array([Vector2(-BANK,side*10),Vector2(BANK,side*10)])
		for pier: float in [side*30.,side*78.]:
			outlines[2].append_array([Vector2(pier,-13),Vector2(pier,13)])
