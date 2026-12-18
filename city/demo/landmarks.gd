extends "res://geometry.gd"

const STONE := "cdbca4"
const TRIM := "e7d8bd"
const ROOF := "475c62"
const COPPER := "54877b"
const EDGE := "84ab96"
const INK := "293539"
const GOLD := "d9ad62"
const GLASS := "405266"
const GRANITE := "766464"
const PIER := "d1c3ac"
var finish_material := ShaderMaterial.new()

func populate() -> void:
	finish_material.shader = preload("res://landmarks.gdshader")
	var file := FileAccess.open("res://landmarks.bin",FileAccess.READ)
	while file.get_position() < file.get_length():
		var kind := file.get_32()
		finish_material = finish_material.duplicate() as ShaderMaterial
		finish_material.set_shader_parameter("cathedral",kind==1)
		var root := group(self,Vector3(file.get_float(),0,file.get_float()))
		if kind == 1:
			root.rotation.y = PI-.295
			cathedral(root)
		else:
			root.rotation.y = -.228
			singer(root)

func bake() -> void:
	finish().material_override = finish_material

func repeat_mesh(parent: Node3D, model: Mesh, frames: Array[Transform3D]) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = model
	batch.instance_count = frames.size()
	for i in frames.size():
		batch.set_instance_transform(i,frames[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = finish_material
	parent.add_child(node)

func part(parent: Node3D, asset: String) -> Node3D:
	var scene := load("res://kazan_parts/"+asset+".glb") as PackedScene
	var node := scene.instantiate() as Node3D
	parent.add_child(node)
	for mesh: MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = finish_material
	return node

# Local +Z faces the avenue. The drum and northern pediment share one axis.
func cathedral(root: Node3D) -> void:
	part(root,"dome")
	part(root,"pediment")
	begin(root)
	piece(0,69,0,.49,5.75,.49,"ffce57",1)
	piece(0,69.88,0,3.8,.46,.44,"ffce57")
	piece(0,8,0,39,16,50,STONE)
	piece(0,8,-2,83,16,29,"b69e85")
	piece(0,16.3,-2,84,.8,30,TRIM)
	piece(0,17,-2,84,.65,30,ROOF)
	piece(0,20,0,36,9,36,STONE,1)
	for side: int in [-1,1]:
		for i in 5:
			var x := side*(21.+4.4*i)
			piece(x,8,12.6,2.1,10,.4,"514c4c")
			piece(x+side*2.,8,12.9,1.2,15,1.1,TRIM)
		for j in 2:
			piece(side*22,19,-2+j*14,40,.45,15,ROOF,0,(-1 if j else 1)*.23,Vector3.RIGHT)
	for i in 8:
		piece(0,.06+i*.125,29,42-i*.4,.14,16-i*.8,STONE if i%2 else TRIM)
	for i in range(-3,4):
		piece(3*i,4.7,25.25,2.5,8.5,.4,"4b3935")
		piece(3*i,5,25.48,.08,7.8,.1,GOLD)
	# Deep fascia and gilt sunburst under the tympanum.
	for j in 35:
		piece((j-17)*1.09,15.46,32.87,.31,.52,.32,TRIM)
	for j in 21:
		var a := PI*(j+.5)/21
		var ray := Vector3(cos(a),sin(a),0)
		var origin := Vector3(0,17.13,33.08)
		beam(origin+ray*.7,origin+ray*3.47/(sin(a)+.245*absf(cos(a))),.115,"edb04a")
	piece(0,17.59,33.21,1.32,1.32,.37,"ffd35d",2)
	var columns: Array[Transform3D] = []
	for i in 10:
		columns.append(Transform3D(Basis.IDENTITY,Vector3((i-4.5)*4.12,.28,31.25)))
	# Four ranks per wing. Tangential stone courses follow the radial joints.
	for side: int in [-1,1]:
		for i in 12:
			var a := (i+.5)*PI/24
			var turn := -side*a
			var centre := Vector3(side*(20+30*sin(a)),0,60-30*cos(a))
			if i==11:
				var gate := part(root,"pavilion")
				gate.position = centre
				gate.rotation.y = turn
			else:
				for offset: float in [-5.4,-1.8,1.8,5.4]:
					var pos := centre+Basis(Vector3.UP,turn)*Vector3(0,0,offset)
					if offset==5.4:
						columns.append(Transform3D(Basis.IDENTITY,pos))
					else:
						band(pos.x,pos.z,.9,.72,13.4,.56,"b9a58f",10)
						piece(pos.x,1, pos.z,1.7,.65,1.7,STONE)
						piece(pos.x,13.5,pos.z,1.75,1,1.75,TRIM)
				for j in 4:
					var offset := Basis(Vector3.UP,turn)*Vector3((j-1.5)*.8,15.37,7.05)
					piece(centre.x+offset.x,offset.y,centre.z+offset.z,.4,.82,.39,TRIM,0,turn,Vector3.UP)
				for course: Vector3 in [Vector3(14.1,.38,14.4),Vector3(15,1.45,13.9),Vector3(15.85,.22,14.45),Vector3(16.22,.55,14.9),Vector3(16.6,.24,15)]:
					piece(centre.x,course.x,centre.z,5.02,course.y,course.z,ROOF if course.x>16.5 else (STONE if course.x==15 else TRIM),0,turn,Vector3.UP)
			piece(centre.x,.37,centre.z,5.15,.77,15.4,STONE,0,turn,Vector3.UP)
	bake()
	var source := part(root,"capital")
	var column := source.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	repeat_mesh(root,column.mesh,columns)
	source.queue_free()

# One five-metre bay, repeated on Nevsky and the canal with a narrower attic.
func bay(arched: bool) -> Mesh:
	begin(self)
	piece(0,11.4,-.23,4.92,22.8,.46,GRANITE)
	for i in 5:
		var y := 2.45 if i==0 else 6.85+(i-1)*3.95
		var h := 4.45 if i==0 else 3.55
		var w := 3.91 if i<2 else 3.12
		piece(0,y,.04,w+.23,h+.15,.18,INK)
		piece(0,y,.145,w,h,.07,GLASS)
		for s: int in [-1,1]:
			piece(s*w*.235,y,.21,.093,h,.1,INK)
			piece(s*w*.49,y,.22,.11,h,.12,COPPER)
		piece(0,y+.73,.218,w,.1,.105,INK)
		if i>=2:
			piece(0,y-h*.5+.15,.3,w,.38,.16,"966b38")
			for j in 7:
				piece((j-3)*.41,y-h*.5+.15,.4,.28,.21,.07,GOLD)
			for side in [-1,1]:
				piece(side*1.52,y,.31,.095,h,.09,GOLD)
		piece(0,y-h*.5,.23,w+.32,.16,.31,PIER)
	for s: int in [-1,1]:
		piece(s*2.05,13.93,.26,.81,10.05,.63,PIER)
		piece(s*2.19,4.35,.24,.53,8.7,.74,GRANITE)
		for j in 18:
			piece(s*2.04,9.16+j*.55,.6,.81,.046,.09,GRANITE)
		for j in 12:
			piece(s*2.19,.47+j*.68,.66,.55,.09,.13,INK)
		piece(s*1.69,13.87,.63,.11,9.88,.18,TRIM)
		piece(s*2.22,12,.54,.12,12,.16,GRANITE)
		piece(s*2.28,1,.34,.43,2,.8,GRANITE)
		piece(s*2.27,18.55,.34,.5,.75,.86,COPPER)
		piece(s*2.26,18.42,.78,.28,.53,.18,GOLD,2)
	for y: float in [4.76,8.75,18.9,22.5]:
		piece(0,y,.33,4.92,.28,.72,COPPER)
		piece(0,y+.16,.69,4.93,.075,.09,EDGE)
	# Basket-handle arch with a brass keystone and radial glazing bars.
	for i in 14:
		var a := i*PI/14
		var b := (i+1)*PI/14
		var p := Vector3(1.97*cos(a),16.85+1.79*sin(a),.38)
		beam(p,Vector3(1.97*cos(b),16.85+1.79*sin(b),.38),.21,PIER)
		if i%2==1:
			beam(Vector3(0,16.85,.23),p,.055,INK)
	piece(0,18.51,.49,.42,.68,.3,GOLD,2)
	for j in 16:
		var a := j*PI/16
		var b := (j+1)*PI/16
		beam(Vector3(2.07*cos(a),6.85+1.62*sin(a),.56),Vector3(2.07*cos(b),6.85+1.62*sin(b),.56),.36,GRANITE)
		beam(Vector3(1.86*cos(a),6.85+1.54*sin(a),.65),Vector3(1.86*cos(b),6.85+1.54*sin(b),.65),.11,GOLD)
	piece(0,8.47,.72,.56,.73,.32,EDGE,2)
	piece(0,19.01,.51,4.94,.39,1.05,TRIM)
	for i in 3:
		piece((i-1)*1.32,20.72,.1,1.14,2.88,.21,INK)
		piece((i-1)*1.32,20.72,.22,.98,2.66,.08,GLASS)
		piece((i-1)*1.32,21.25,.28,1,.075,.1,COPPER)
	# Plinth, display lighting and a treadle sewing machine in alternating shops.
	piece(0,.52,.34,4.27,.64,.41,"443d38")
	piece(0,1.11,.36,3.8,.15,.46,GOLD)
	piece(0,4.29,.44,3.95,.11,.41,"ffd581")
	for side: int in [-1,1]:
		piece(side*1.85,2.39,.42,.13,3.68,.22,"a37942")
		piece(side*1.72,3.95,.47,.29,.45,.32,"ffdb82",2)
	for j in 5:
		piece((j-2)*.7,3.57,.3,.05,1.34,.1,"93734d")
	if arched:
		piece(0,1.26,.55,2.14,.16,.41,"77462c")
		piece(.52,1.72,.57,.34,.92,.28,INK)
		piece(-.04,2.06,.56,1.43,.26,.26,INK)
		piece(-.69,1.9,.56,.27,.54,.32,INK)
		piece(-.69,1.47,.56,.052,.37,.09,GOLD)
		for j in 12:
			var a := j*PI/6
			var b := (j+1)*PI/6
			beam(Vector3(.89+.34*cos(a),2.02+.34*sin(a),.68),Vector3(.89+.34*cos(b),2.02+.34*sin(b),.68),.065,GOLD)
	else:
		for j in 7:
			piece((j-3)*.42,1.54,.48,.35,.74,.34,["aa7654","a7a48a","7f4a44"][j%3],1)
	piece(0,24,-.91,4.93,3.8,.32,ROOF,0,-.55,Vector3.RIGHT)
	if arched:
		piece(0,23.1,.09,2.48,1.85,.64,COPPER)
		piece(0,23.22,.42,1.99,1.38,.13,GLASS)
		for i in 12:
			var a := i*PI/12
			var b := (i+1)*PI/12
			beam(Vector3(1.27*cos(a),23.48+sin(a),.47),Vector3(1.27*cos(b),23.48+sin(b),.47),.21,EDGE)
		piece(0,23.46,.53,.08,1.82,.12,INK)
		piece(0,8.93,.64,4.16,.21,1.39,PIER)
		for i in 13:
			piece((i-6)*.31,9.53,1.24,.058,1.04,.055,INK)
		piece(0,10.06,1.24,4,.09,.11,INK)
	brush.index()
	return brush.commit()

func singer(root: Node3D) -> void:
	var r := 4.65
	var x := 24.5
	var z := -r
	for style in 2:
		var frames: Array[Transform3D] = []
		for i in 10:
			if i%2==style:
				frames.append(Transform3D(Basis(Vector3.UP,PI/2),Vector3(x+r,0,z-(i+.5)*4.9)))
				if i<5:
					frames.append(Transform3D(Basis.IDENTITY,Vector3((i+.5)*4.9,0,0)))
		repeat_mesh(root,bay(style==0),frames)
	for face in 2:
		var panel := group(root,Vector3(17.15,0,.7) if face==0 else Vector3(29.85,0,-12))
		panel.rotation.y=face*PI/2
		allegory(panel)
	begin(root)
	piece(12.25,11.25,-27,24.5,22.5,53.05,GRANITE)
	piece(26.6,11.25,-29.12,4.2,22.5,48.95,GRANITE)
	piece(14.1,23.8,-27.5,27.7,3.8,51,ROOF)
	for i in 9:
		piece(14,25.75,-4-i*5.6,27.9,.12,.1,"6e7979")
	# The round bay continues up through the cornice into the glazed lantern.
	tube.radial_segments=40
	piece(x,11.3,z,2*r,22.6,2*r,GLASS,1)
	for y: float in [.32,4.78,8.81,12.76,16.7,18.96,22.46]:
		piece(x,y,z,9.72,.41,9.72,COPPER,1)
		piece(x,y+.22,z,9.83,.08,9.83,GOLD,1)
	for i in 9:
		var a := i*PI/16
		piece(x+4.71*sin(a),11.35,z+4.71*cos(a),.31 if i%2==0 else .094,22.57,.3,PIER if i%2==0 else INK,0,a,Vector3.UP)
	# Paired copper scrolls frame the central arch. Work in a diagonal plane.
	var corner := group(root,Vector3(x,0,z))
	corner.rotation.y=PI/4
	bake()
	begin(corner)
	for side: int in [-1,1]:
		piece(side*2.63,14.25,4,.72,11.38,.88,PIER)
		piece(side*2.42,14.35,4.51,.16,11.27,.23,COPPER)
		for i in 12:
			piece(side*2.65,9.36+i*.86,4.45,.76,.072,.15,GRANITE)
		piece(side*2.67,19.81,4.49,.89,2.4,.84,COPPER,2)
		piece(side*2.67,21.14,4.56,.86,.92,.78,EDGE,2)
		for j in 6:
			var p := Vector3(side*2.91,19.42+j*.23,4.4)
			beam(p,p+Vector3(side*(1.9-j*.18),2.13,.14),.21,EDGE)
	for j in 24:
		var a := j*PI/24
		var b := (j+1)*PI/24
		for radius: float in [2.41,2.94,3.32]:
			beam(Vector3(radius*cos(a),19.7+radius*sin(a),4.77),Vector3(radius*cos(b),19.7+radius*sin(b),4.77),.32 if radius>2.6 else .19,COPPER if radius>2.6 else GOLD)
	for y: float in [8.8,12.76,16.7]:
		piece(0,y,4.66,4.88,.56,.63,"a2773c")
		for i in 11:
			piece((i-5)*.406,y,5,.29,.34,.1,GOLD)
	bake()
	begin(root)
	var door := Vector3(x,0,z)+Vector3(1,0,1).normalized()*4.74
	for h: float in [2.4,5.55]:
		piece(door.x,h,door.z,3.65,4.77 if h<3 else 1.15,.52,INK,0,PI/4,Vector3.UP)
	for i in [-1,1]:
		var entry := door+Basis(Vector3.UP,PI/4)*Vector3(i*.73,2.1,.31)
		piece(entry.x,entry.y,entry.z,1.36,4,.14,"805837",0,PI/4,Vector3.UP)
		piece(entry.x+.08,2.59,entry.z+.08,1.11,2.25,.14,GLASS,0,PI/4,Vector3.UP)
	piece(door.x,4.83,door.z,5.1,.27,3.5,COPPER,0,PI/4,Vector3.UP)
	bake()
	begin(corner)
	piece(0,4.72,6.51,5.18,.19,.16,GOLD)
	for j in 17:
		piece((j-8)*.29,4.55,6.49,.22,.29,.19,EDGE,2)
	for side: int in [-1,1]:
		piece(side*.14,1.63,5.28,.074,.76,.1,GOLD)
		piece(side*1.53,2.31,5.17,.16,4.56,.31,GOLD)
		piece(side*.74,.55,5.17,1.16,.68,.13,"452d27")
		beam(Vector3(side*1.58,3.12,5.18),Vector3(side*2.35,4.78,6.38),.104,COPPER)
		piece(side*2.06,3.69,5.82,.38,.72,.38,"ffda77",2)
		piece(side*2.06,4.09,5.82,.49,.19,.49,INK,1)
	bake()
	begin(root)
	var plaque := Label3D.new()
	plaque.text = "З И Н Г Е Р Ъ"
	plaque.font_size=80
	plaque.pixel_size=.006
	plaque.modulate=Color("f7ce87")
	plaque.position=door+Vector3(.32,5.55,.32)
	plaque.rotation.y=PI/4
	root.add_child(plaque)
	band(x,z,22.5,5.12,24.7,4.43,COPPER)
	band(x,z,24.7,4.43,25.6,3.75,EDGE)
	band(x,z,25.6,3.75,30.1,3.75,"769ab2")
	for i in 16:
		var a := i*TAU/16
		if i%2==0:
			for j in 8:
				var p := a+j*PI/32
				var q := p+PI/32
				beam(Vector3(x+4*sin(p),29.85-3.74*sin(j*PI/8),z+4*cos(p)),Vector3(x+4*sin(q),29.85-3.74*sin((j+1)*PI/8),z+4*cos(q)),.24,COPPER)
		var dir := Vector3(sin(a),0,cos(a))
		var base := Vector3(x,0,z)
		beam(base+dir*4.92+Vector3.UP*22.48,base+dir*3.79+Vector3.UP*25.55,.22,INK)
		beam(base+dir*3.79+Vector3.UP*25.55,base+dir*3.79+Vector3.UP*30.18,.19,COPPER)
		for j in 6:
			var b := j*PI/12
			var c := (j+1)*PI/12
			beam(base+dir*3.88*cos(b)+Vector3.UP*(30+3.68*sin(b)),base+dir*3.88*cos(c)+Vector3.UP*(30+3.68*sin(c)),.14,INK)
	for j in 6:
		var b := j*PI/12
		var c := (j+1)*PI/12
		band(x,z,30+3.6*sin(b),3.76*cos(b),30+3.6*sin(c),3.76*cos(c),"829fae")
	for y: float in [25.54,27.76,30.05]:
		piece(x,y,z,7.89,.23,7.89,COPPER,1)
	band(x,z,32.96,2.48,34.38,.72,COPPER)
	for j in 12:
		var a := j*TAU/12
		var radial := Vector3(sin(a),0,cos(a))
		var origin := Vector3(x,0,z)
		beam(origin+radial*2.51+Vector3.UP*32.91,origin+radial*.77+Vector3.UP*34.46,.17,EDGE)
		var leaf := origin+radial*3.8+Vector3.UP*25.55
		piece(leaf.x,leaf.y,leaf.z,.81,2.42,.85,COPPER,2)
		piece(leaf.x,leaf.y+.97,leaf.z,.42,.78,.43,GOLD,2)
	piece(x,33.7,z,1.3,1.04,1.3,GOLD,1)
	ball.radial_segments=28
	ball.rings=14
	piece(x,35.6,z,3.04,3.04,3.04,"92bfcd",2)
	for i in 6:
		var axis := Vector3(sin(i*PI/6),0,cos(i*PI/6))
		for j in 16:
			var a := j*PI/16
			var b := (j+1)*PI/16
			var origin := Vector3(x,35.6,z)
			beam(origin+1.56*(axis*sin(a)+Vector3.UP*cos(a)),origin+1.56*(axis*sin(b)+Vector3.UP*cos(b)),.052,INK)
	piece(x,35.6,z,3.19,.13,3.19,GOLD,1)
	piece(x,35.6,z,3.26,.43,3.26,GOLD,1,-.46)
	bake()

# A cast copper allegory set into a tall arched niche on each street front.
func allegory(panel: Node3D) -> void:
	begin(panel)
	piece(0,19.65,0,3.64,6.31,.27,INK)
	for j in 16:
		var a := PI*j/16
		var b := PI*(j+1)/16
		for r: float in [1.85,2.28]:
			beam(Vector3(r*cos(a),22.42+r*sin(a),.25),Vector3(r*cos(b),22.42+r*sin(b),.25),.29,PIER if r>2 else COPPER)
	for side: int in [-1,1]:
		piece(side*2.05,19.54,.28,.46,5.91,.54,PIER)
		for j in 7:
			var tip := Vector3(side*(1.68-j*.14),20.96+j*.34,.57)
			beam(Vector3(side*.31,19.44,.68),tip,.19,EDGE if j%2 else COPPER)
	piece(0,16.59,.52,3.93,.44,1.64,COPPER)
	piece(0,16.91,.7,2.38,.26,1.13,GOLD)
	band(0,.76,17.04,.84,19.62,.39,COPPER,20,true)
	for j in 7:
		var x := (j-3)*.21
		beam(Vector3(x,17.14,1.45-absf(x)*.39),Vector3(x*.41,19.46,1.13),.089,EDGE)
	piece(0,20,.78,1.02,1.42,.71,COPPER,2)
	piece(0,20.87,.81,.41,.58,.41,COPPER,1)
	piece(.02,21.28,.92,.75,.93,.73,EDGE,2)
	piece(0,21.56,.78,.84,.64,.84,COPPER,2)
	for side: int in [-1,1]:
		var elbow := Vector3(side*.89,20.21+side*.4,1.26)
		beam(Vector3(side*.39,20.36,.98),elbow,.26,COPPER)
		beam(elbow,Vector3(side*.71,20.73+side*1.24,1.49),.21,EDGE)
	bake()
