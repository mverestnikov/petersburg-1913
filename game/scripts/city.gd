extends "res://scripts/geometry.gd"

@export var shadows: bool = true
@export var reflections: bool = true
@export var lanterns: bool = true
var tram: Node3D
var walkers: Array[Node3D] = []
const DARK: String = "22303b"
const STONE: String = "dfcba6"
const GOLD: String = "ffbe62"
const COPPER: String = "3b676a"

func build() -> void:
	var bounds: Node3D = group(self,Vector3.ZERO,true)
	for signum: int in [-1,1]:
		solid(bounds,Vector3(75*signum,1,0),Vector3(1,3,150))
		solid(bounds,Vector3(0,1,75*signum),Vector3(150,3,1))
	begin(self)
	piece(0,-.24,0,150,.36,150,"737887")
	piece(0,-.13,0,150,.2,16,"414957")
	for side: int in [-1,1]:
		piece(0,-.04,side*10.6,150,.08,5.2,"999590")
		piece(0,0,side*8,150,.13,.24,STONE)
		for rail: float in [1.1,2.62]:
			piece(0,-.01,side*rail,150,.05,.22,DARK)
			piece(0,.02,side*rail,150,.035,.075,"c5c6bf")
		for x in range(-72,74,16):
			piece(x,6.6,side*4,.035,.035,8,DARK)
		piece(0,6.55,side*1.86,150,.035,.035,DARK)
	var paving: ShaderMaterial = load("res://assets/materials/paving.tres")
	paving.set_shader_parameter("reflections",reflections and lanterns)
	finish().material_override = paving
	for i in range(-3,4):
		house(i*21,14,i+3)
		if abs(i)>1:
			house(i*21,-14,i+3)
		house(i*21,48,i+4)
	begin(self)
	for side: int in [-1,1]:
		piece(side*19,.01,-17,20,.14,6,"424f39")
		for i in 12:
			piece(side*(10+i*1.6),.75,-19,1.9,1.55,1.69,"526441",2)
	finish()
	cathedral()
	for side: int in [-1,1]:
		for x in range(-72,74,16):
			lamp(x,side*8.6)
		for x in range(-68,73,9):
			if side<0 and (abs(x)>29 or abs(x)<10):
				continue
			tree(x,32 if side>0 else -18)
		for x in range(-70,71,10):
			if abs(x)>10 and (side<0 and abs(x)<30 or side>0):
				fence(x,-20 if side<0 else 34)
	light()
	vehicles()

func house(x: float,z: float,n: int) -> void:
	var node: Node3D = group(self,Vector3(x,0,z),true)
	if z>0:
		node.rotation.y = PI
	# Roof and wall sections share a collider for camera occlusion.
	var wall: String = ["bd856b","98a699","d1ab71","b77462"][n%4]
	var h: float = 14+3*(n%3)
	begin(node)
	if x==0 and z==14:
		for s: int in [-1,1]:
			piece(s*6.5,2,-6,8,4,12,wall)
			solid(node,Vector3(s*6.5,2,-6),Vector3(8,4,12))
		for i in 15:
			var a: float = i*PI/14
			piece(2.4*cos(a),2+2.35*sin(a),.12,.6,.54,.42,STONE,0,a,Vector3.BACK)
			var top: float = 2+2*sin(a)
			piece(2.45*cos(a),(top+4.1)/2,-6,.56,4.1-top,12,wall)
	else:
		piece(0,2,-6,21,4,12,wall)
		solid(node,Vector3(0,2,-6),Vector3(21,4,12))
	piece(0,(h+4)/2,-6,21,h-4,12,wall)
	solid(node,Vector3(0,(h+4)/2,-6),Vector3(21,h-4,12))
	for j in 2:
		piece(0,h+1,-3-j*6,21,.25,6.6,DARK,0,-.31 if j==0 else .31,Vector3.RIGHT)
		piece(6-j*12,h+2,-5,1.1,2.6,.9,wall)
		piece(6-j*12,h+3.3,-5,1.3,.24,1.1,DARK)
	for y: float in [4.3,h-.65,h]:
		piece(0,y,-6,21.3,.29,13,STONE)
	for s: int in [-1,1]:
		piece(6*s,4.14,.55,8.8,.91,.2,DARK)
		var signboard: Label3D = Label3D.new()
		node.add_child(signboard)
		signboard.position = Vector3(s*6,4.14,.68)
		signboard.font_size = 64
		signboard.pixel_size = .009
		signboard.modulate = Color("ffce83")
		signboard.text = ["КНИЖНЫЙ МАГАЗИНЪ","АПТЕКА","БАКАЛЕЯ","КОФЕЙНЯ"][(n+s+4)%4]
	for i in range(-3,4):
		var u: float = i*3
		if i!=0 or z!=14 or x!=0:
			piece(u,.3,.1,3,.6,.24,"59535a")
			piece(u,1.92,.16,2.63,2.95,.25,DARK)
			piece(u,1.96,.31,2.28,2.46,.08,GOLD if i else "693c30")
			piece(u,2,.4,.1,2.8,.12,DARK)
			piece(u,2.66,.4,2.5,.1,.12,DARK)
			piece(u,3.54,.65,2.98,.16,1.32,"633342" if n%2 else COPPER,0,.24,Vector3.RIGHT)
			for stripe in 5:
				piece(u-1.22+stripe*.6,3.58,.65,.25,.16,1.34,STONE,0,.24,Vector3.RIGHT)
			if abs(i)==2 and lanterns:
				var glow: OmniLight3D = OmniLight3D.new()
				node.add_child(glow)
				glow.position = Vector3(u,2,1.1)
				glow.light_color = Color("ffbf64")
				glow.light_energy = 1.8
				glow.omni_range = 4
		for floor_index in int((h-5)/3):
			var y: float = 6.2+floor_index*3
			piece(u,y,-12.1,1.58,2.4,.23,STONE)
			piece(u,y,-12.24,1.34,2.16,.09,DARK if (i+n)%4 else GOLD)
			piece(u,y,.08,1.65,2.46,.23,STONE)
			piece(u,y,.22,1.36,2.17,.1,GOLD if (i*3+n+floor_index)%5==0 else "344456")
			piece(u,y,.3,.08,2.2,.09,STONE)
			piece(u,y+.45,.31,1.4,.09,.08,STONE)
			piece(u,y-1.22,.25,1.94,.16,.56,STONE)
	finish()

func cathedral() -> void:
	var core: Node3D = group(self,Vector3(0,0,-45),true)
	solid(core,Vector3(0,11,0),Vector3(25,22,32))
	begin(core)
	piece(0,9,0,25,18,32,"b09c7c")
	piece(0,18,0,26,1,33,STONE)
	for s: int in [-1,1]:
		piece(6.5*s,20,0,13.55,.44,33,"456367",0,s*.24)
		for j in 17:
			piece(6.5*s,20.23,j*2-16,13.5,.1,.09,COPPER,0,s*.24)
		for j in 8:
			piece(s*12.6,9,j*4-14,.32,10,2,DARK)
			piece(s*12.9,9,j*4-12,.9,16,1.35,STONE)
		piece(s*12.8,15.7,0,1.3,.52,33,STONE)
	for i in 4:
		piece(0,i*.22,18,25-i,.42,10-i,STONE)
	for i in range(-3,4):
		piece(3*i,7,16.1,2.1,12,.3,DARK)
	for i in 8:
		column((i-3.5)*3,19)
	piece(0,14,18,25,2.2,5,STONE)
	for i in 25:
		piece(i-12,15,18,1,8.2-abs(i-12)*.66,4,"bea37c")
	for s: int in [-1,1]:
		piece(s*6.2,17.2,18,13.4,.62,5,COPPER,0,s*.32)
	piece(0,22,0,17,8,17,STONE,1)
	for i in 20:
		var a: float = i*TAU/20
		piece(8.42*sin(a),22,8.42*cos(a),1.2,5,.36,DARK,0,a,Vector3.UP)
		piece(8.7*sin(a+.157),22,8.7*cos(a+.157),.71,7,.71,STONE,1)
	piece(0,26,0,19,1,19,STONE,1)
	piece(0,26,0,18,24,18,COPPER,2)
	piece(0,38,0,3,4,3,STONE,1)
	piece(0,40,0,3.8,4,3.8,COPPER,2)
	piece(0,43,0,.24,3,.24,GOLD)
	piece(0,43.5,0,1.8,.22,.22,GOLD)
	finish()
	for s: int in [-1,1]:
		for i in 12:
			var a: float = (i+.5)*1.44/12
			var wing: Node3D = group(self,Vector3(s*(10+20*sin(a)),0,-46+20*cos(a)),true)
			wing.rotation.y = a*s
			if i%2==0 and lanterns:
				var uplight: OmniLight3D = OmniLight3D.new()
				wing.add_child(uplight)
				uplight.position = Vector3(0,2,2.7)
				uplight.light_color = Color("ffac53")
				uplight.light_energy = 4
				uplight.omni_range = 8
			begin(wing)
			for j: int in [-1,1]:
				column(0,j*1.35)
				solid(wing,Vector3(0,6,j*1.35),Vector3(1.2,12,1.2))
			piece(0,13.8,0,2.85,1.7,4.6,STONE)
			piece(0,14.8,0,2.95,.36,5,COPPER)
			piece(0,.15,0,2.9,.3,5,STONE)
			solid(wing,Vector3(0,14,0),Vector3(2.8,2,5))
			finish()

func column(x: float,z: float) -> void:
	piece(x,7,z,1.28,12,1.28,"c2ad8c",1)
	for y: float in [1,12.6]:
		piece(x,y,z,1.8,.8,1.8,STONE,1)
		piece(x,y+.4,z,1.96,.21,1.96,STONE)

func tree(x: float,z: float) -> void:
	var node: Node3D = group(self,Vector3(x,0,z),true)
	solid(node,Vector3(0,3,0),Vector3(.55,6,.55))
	begin(node)
	piece(0,2,0,.42,4,.42,"473531",1)
	for i in 5:
		piece(sin(i*4)*1.2,4.6+i*.48,cos(i*4),3.7,4,3.4,["485a43","758053","927239"][i%3],2)
	finish()

func fence(x: float,z: float) -> void:
	var node: Node3D = group(self,Vector3(x,0,z),true)
	solid(node,Vector3(0,.6,0),Vector3(10,1.2,.2))
	begin(node)
	for i in 25:
		piece(-5+i*.4,.65,0,.06,1.3,.07,DARK)
	for y: float in [.22,1.12]:
		piece(0,y,0,10,.09,.1,DARK)
	finish()

func lamp(x: float,z: float) -> void:
	var node: Node3D = group(self,Vector3(x,0,z),true)
	solid(node,Vector3(0,3,0),Vector3(.45,6,.45))
	begin(node)
	piece(0,3.35,0,.14,6.7,.14,DARK,1)
	piece(0,.48,0,.42,.96,.42,DARK,1)
	piece(0,4.6,0,1.96,.11,.11,DARK)
	for s: int in [-1,1]:
		piece(s*.89,5.48,0,.7,.21,.7,DARK,1)
		piece(s*.89,5.69,0,.18,.32,.18,DARK,1)
		for j: int in [-1,1]:
			piece(s*.89+j*.27,5,0,.052,.85,.05,DARK)
	finish()
	if lanterns:
		begin(node)
		for s: int in [-1,1]:
			piece(s*.89,5,0,.58,.82,.58,"fff0af",2)
		var m: StandardMaterial3D = paint.duplicate()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		finish().material_override = m
		var gradient: Gradient = Gradient.new()
		gradient.colors = PackedColorArray([Color(1,.66,.2,.58),Color(1,.37,.09,.13),Color(1,.22,.04,0)])
		gradient.offsets = PackedFloat32Array([0,.33,1])
		var glow_map: GradientTexture2D = GradientTexture2D.new()
		glow_map.gradient = gradient
		glow_map.fill = GradientTexture2D.FILL_RADIAL
		glow_map.fill_from = Vector2(.5,.5)
		glow_map.fill_to = Vector2(1,.5)
		for s: int in [-1,1]:
			var glow: Sprite3D = Sprite3D.new()
			node.add_child(glow)
			glow.texture = glow_map
			glow.pixel_size = .071
			glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			glow.position = Vector3(s*.89,5.55,.18)
		var l: OmniLight3D = OmniLight3D.new()
		node.add_child(l)
		l.position.y = 4
		l.light_color = Color("ffae59")
		l.light_energy = 6
		l.omni_range = 10

func light() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-32,-42,0)
	sun.light_color = Color("aecfff")
	sun.light_energy = .54
	sun.shadow_enabled = shadows
	sun.directional_shadow_max_distance = 160
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("526079")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a3b6da")
	env.ambient_light_energy = .51
	get_viewport().world_3d.environment = env

func person(parent: Node3D,coat: String) -> Node3D:
	var body: Node3D = group(parent)
	begin(body)
	piece(0,1.05,0,.53,.83,.4,coat,1)
	piece(0,1.59,0,.34,.4,.34,"e4ac78",2)
	piece(0,1.75,0,.54,.07,.54,DARK,1)
	piece(0,1.84,0,.38,.2,.38,DARK,1)
	piece(0,1.42,0,.51,.12,.43,STONE,1)
	finish()
	for i in 4:
		var limb: Node3D = group(body,Vector3((.13 if i<2 else .31)*(-1 if i%2 else 1),.78 if i<2 else 1.36,0))
		begin(limb)
		piece(0,-.36,0,.16,.72,.18,DARK if i<2 else coat,1)
		piece(0,-.7,.04,.17,.15,.3 if i<2 else .18,"251f26",2)
		finish()
	return body

func stride(body: Node3D,swing: float) -> void:
	for i in 4:
		var limb: Node3D = body.get_child(i+1)
		limb.rotation.x = swing if i==0 or i==3 else -swing

func vehicles() -> void:
	tram = group(self,Vector3(25,0,1.86),true)
	solid(tram,Vector3(0,1.8,0),Vector3(10,3.6,2.4))
	begin(tram)
	piece(0,.62,0,10.5,.25,2.5,DARK)
	piece(0,1.22,0,10,1.16,2.44,"ae3226")
	piece(0,2.55,0,10,1.55,2.42,STONE)
	for s: int in [-1,1]:
		for i in 10:
			piece(i-4.5,2.56,s*1.22,.84,1.19,.05,GOLD if i%3 else "765542")
		piece(s*5,2.5,0,.05,1.2,2,GOLD)
		piece(s*5,1.2,0,.32,.38,.38,"fff6b0",2)
		piece(0,1.67,s*1.24,10,.08,.04,GOLD)
	piece(0,3.44,0,10.6,.24,2.8,"514544")
	piece(0,3.7,0,8,.35,1.65,STONE)
	piece(-1.6,5.15,0,.08,4.2,.08,DARK,0,-.86)
	wheels(3,.76,.44)
	finish()
	for i in 2:
		var car: Node3D = group(self,Vector3(43-i*53,0,-6),true)
		solid(car,Vector3(i,1,0),Vector3(4+i*2,2,2))
		begin(car)
		wheels(1.34,.94,.46+i*.19)
		piece(0,.81,0,3.9,.38,1.8,DARK)
		piece(-.58,1.34,0,2.38,.83,1.73,"673534" if i else COPPER)
		piece(-.58,2.34,0,2.62,.21,1.94,DARK)
		for s: int in [-1,1]:
			for j: int in [-1,1]:
				piece(-.58+j*1.12,2,s*.8,.1,.76,.1,"805a39")
		if i==0:
			piece(1.23,1.24,0,1.44,.63,1.29,COPPER)
			piece(1.99,1.2,0,.12,.71,1.12,"be9147")
			for s: int in [-1,1]:
				piece(2,1.42,s*.74,.3,.3,.3,GOLD,2)
		else:
			piece(3,1.24,0,2,.92,.79,"834e35",2)
			piece(3.77,1.73,0,.63,1.4,.57,"834e35",2,.46)
			piece(4.17,2.18,0,.95,.48,.48,"73432e",2,.34)
			for s: int in [-1,1]:
				piece(2.5,1,s*.46,2.8,.08,.08,DARK)
				piece(3.96,2.48,s*.14,.12,.32,.1,DARK)
				for j: int in [-1,1]:
					piece(3+j*.62,.58,s*.24,.18,1.16,.16,"4e3129",1)
		finish()
	for i in 28:
		var walker: Node3D = person(self,["374539","674057","926846"][i%3])
		walker.position = Vector3(i*5-68,0,(10+i%3)*(-1 if i%2 else 1))
		walker.rotation.y = PI/2 if i%4<2 else -PI/2
		walkers.append(walker)

func traffic(dt: float) -> void:
	tram.position.x = wrapf(tram.position.x+4*dt,-80,80)
	for walker in walkers:
		walker.position.x = wrapf(walker.position.x+sin(walker.rotation.y)*1.25*dt,-74,74)
		stride(walker,.42*sin(walker.position.x*4))

func wheels(base: float,gauge: float,r: float) -> void:
	for s: int in [-1,1]:
		for j: int in [-1,1]:
			piece(base*s,r,gauge*j,r*2,.16,r*2,DARK,1,PI/2,Vector3.RIGHT)
			piece(base*s,r,(gauge+.09)*j,r*1.52,.04,r*1.52,"ac8456",1,PI/2,Vector3.RIGHT)
			piece(base*s,r,(gauge+.12)*j,r*.45,.09,r*.45,DARK,1,PI/2,Vector3.RIGHT)
