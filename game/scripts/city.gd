extends "res://scripts/geometry.gd"

enum Quality { AUTO, FULL, ECONOMY }
@export var quality: Quality = Quality.AUTO
@export var cool: bool = false
@export var shadows: bool = true
@export var reflections: bool = true
@export var lanterns: bool = true
var tram: Node3D
var walkers: Array[Node3D] = []
const Plan = preload("res://scripts/plan.gd")
const DARK: String = "22303b"
const STONE: String = "dfcba6"
const GOLD: String = "ffbe62"
const COPPER: String = "3b676a"

# Shared imported surfaces retain their Blender vertex tints and PBR values.
const MODELS: String = "res://assets/nevsky/"
var halo_map: GradientTexture2D
var glazing: ShaderMaterial = ShaderMaterial.new()
var scenes: Dictionary[String,PackedScene] = {}

func model(parent: Node3D,asset: String) -> Node3D:
	var fresh: bool = not scenes.has(asset)
	if fresh:
		scenes[asset] = load(MODELS+asset+".glb")
	var root: Node3D = scenes[asset].instantiate()
	parent.add_child(root)
	if fresh:
		for mesh: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
			for i in mesh.mesh.get_surface_count():
				var mat: StandardMaterial3D = mesh.mesh.surface_get_material(i) as StandardMaterial3D
				if not mat:
					continue
				if mat.resource_name=="pane":
					mesh.mesh.surface_set_material(i,glazing)
					continue
				# Godot 4.7 can omit this flag on surface zero despite COLOR_0.
				mat.vertex_color_use_as_albedo = true
				mat.vertex_color_is_srgb = true
				if mat.resource_name in ["stone","plaster","wood"]:
					var tile: String = "oak" if mat.resource_name=="wood" else "lime"
					mat.albedo_texture = load(MODELS+tile+".png")
					mat.normal_enabled = true
					mat.normal_texture = load(MODELS+tile+"_n.png")
					mat.normal_scale = .65
	return root

func build() -> void:
	glazing.shader = preload("res://assets/materials/window.gdshader")
	var bounds: Node3D = group(self,Vector3.ZERO,true)
	for signum: int in [-1,1]:
		solid(bounds,Vector3(75*signum,1,0),Vector3(1,3,150))
		solid(bounds,Vector3(0,1,75*signum),Vector3(150,3,1))
	begin(self)
	# Split the terrain at the Ekaterininsky Canal. The bridge carries the
	# existing road and sidewalks across the gap outside the walkable area.
	piece(37,-.24,0,226,.36,460,"737887")
	piece(-124,-.24,0,52,.36,460,"737887")
	piece(-87,-.34,0,22,.5,28,"737887")
	piece(64,-.05,-119,11,.07,222,"49515e")
	piece(0,-.13,0,270,.2,16,"414957")
	for side: int in [-1,1]:
		piece(0,-.04,side*10.6,270,.08,6,"999590")
		piece(0,0,side*8,270,.13,.24,STONE)
		for rail: float in [1.1,2.62]:
			piece(0,-.01,side*rail,270,.05,.24,DARK)
			piece(0,.01,side*(rail-.09),270,.028,.032,"89949f")
			piece(0,.02,side*rail,270,.035,.075,"c5c6bf")
		for x in range(-72,74,16):
			piece(x,6.6,side*4,.035,.035,8,DARK)
		piece(0,6.55,side*1.86,150,.035,.035,DARK)
	var paving: ShaderMaterial = load("res://assets/materials/paving.tres")
	paving.set_shader_parameter("reflections",reflections and lanterns)
	finish().material_override = paving
	for i in range(-3,4):
		house(i*21,14,i+3)
		house(i*21,48,i+4)
	begin(self)
	for side: int in [-1,1]:
		for row in 2:
			var z: float = -21-row*12
			var width: float = 22-row*6
			var middle: float = side*(9+width/2)
			piece(middle,-.035,z,width+.44,.18,10.44,"ad9c84")
			piece(middle,.02,z,width,.12,10,"46583f")
			for k in 5:
				piece(middle,.085,z-4+k*2,width-.14,.016,1.93,"516440" if k%2 else "4c6143")
			for i in int(width/1.5):
				var bush: float = 1+.22*sin(i*7+row)
				if side>0:
					var spray: Node3D = model(self,"lilac")
					spray.position = Vector3(10+i*1.5,.1,z-4)
					spray.rotation.y = i*2.39
					spray.scale = Vector3.ONE*bush
					continue
				piece(side*(10+i*1.5),.44,z-4,1.9,bush,1.38,"637244" if i%3 else "536744",2)
	finish()
	embankment()
	landmarks()
	cathedral()
	for side: int in [-1,1]:
		for x in range(-72,74,16):
			lamp(x,side*8.6)

		for x in [15,25]:
			tree(side*x,-21)
			fence(side*x,-16)
		for x in [13,21]:
			tree(side*x,-33)
	for x in range(-68,73,9):
		tree(x,32)
	for x in range(-70,71,10):
		fence(x,34)
	light()
	vehicles()

func embankment() -> void:
	begin(self)
	piece(-87,-1.7,0,22,.12,460,"284457")
	for side: int in [-1,1]:
		var bank: float = -87+side*11
		piece(bank,-.79,0,1.3,1.9,460,"92867d")
		for end: int in [-1,1]:
			piece(bank,.41,end*122,.72,.92,216,"887e79")
			piece(bank,.92,end*122,.84,.18,216,STONE)
		piece(-87,-.33,side*14,22,1.24,.6,"9d8b81")
		piece(-87,.94,side*14,22,.08,.08,DARK)
		for j in 55:
			piece(-97.8+j*.4,.65,side*14,.06,.65,.07,DARK)
		for j in 70:
			piece(-87+8*sin(j*3.1),-1.62,side*(15+1.3*j),1.2+sin(j),.02,.16,"486876")
	finish()

func landmarks() -> void:
	# Bronze silhouettes on the two granite pedestals.
	for side: int in [-1,1]:
		var statue: Node3D = group(self,Vector3(side*34,0,-18),true)
		solid(statue,Vector3(0,4,0),Vector3(3,8,3))
		begin(statue)
		for j in 3:
			piece(0,.22+j*.38,0,4.6-.5*j,.42,4.6-.5*j,"847575")
		piece(0,3.05,0,2.7,4,2.7,"855b4b")
		piece(0,3.25,1.36,1.9,1.2,.06,"483730")
		piece(0,5.16,0,3.24,.32,3.24,"ac8974")
		for j: int in [-1,1]:
			piece(.32*j,6.12,.14*j,.47,1.9,.55,"354847",1)
		band(0,-.38,5.5,.9,8.33,.61,"324a46",12)
		piece(0,7.63,0,1.44,1.86,.98,"44605a",2)
		piece(0,8.89,0,.76,.98,.79,"4c665c",2)
		beam(Vector3(-.6,8,0),Vector3(-1,7,.6),.42,"334440")
		beam(Vector3(.56,8,0),Vector3(1.02,7.9+side*.4,.66),.41,"405651")
		finish()
	var fountain: Node3D = group(self,Vector3(0,0,-29),true)
	solid(fountain,Vector3(0,.5,0),Vector3(5,1,5))
	begin(fountain)
	piece(0,.25,0,6,.58,6,"968578",1)
	piece(0,.55,0,5.42,.09,5.42,"577683",1)
	band(0,0,.5,.9,2,.48,STONE)
	band(0,0,2,.48,2.54,1.64,"baaa94")
	piece(0,2.55,0,3.32,.19,3.32,STONE,1)
	finish()

func house(x: float,z: float,n: int) -> void:
	var node: Node3D = group(self,Vector3(x,0,z),true)
	if z>0:
		node.rotation.y = PI
	# Roof and wall sections share a collider for camera occlusion.
	var wall: String = ["bd856b","98a699","d1ab71","b77462"][n%4]
	var singer: bool = x==-63 and z==14
	var style: int = 2 if singer else n%3
	var h: float = 14+3*style
	if z==14 and x in [21.0,42.0]:
		solid(node,Vector3(0,h/2,-6),Vector3(21,h,12))
		model(node,"books" if x==21 else "chemist")
		if lanterns:
			for u in [-7,0,7]:
				var lamp_light: OmniLight3D = OmniLight3D.new()
				node.add_child(lamp_light)
				lamp_light.position = Vector3(u,2.4,1.35)
				lamp_light.light_color = Color("ffae62")
				lamp_light.light_energy = 1.65
				lamp_light.omni_range = 5
		return
	begin(node)
	if singer:
		wall = "697575"
		globe_tower(h)
		for bay in 3:
			var depth: float = -5.7-bay*2.5
			for floor_index in 6:
				var level: float = 2+3.1*floor_index
				piece(10.55,level,depth,.16,2.77,2.13,"3e515d" if floor_index else GOLD)
				piece(10.68,level,depth,.16,2.77,.09,"a3997f")
				piece(10.65,level+.72,depth,.17,.1,2.15,COPPER)
				piece(10.65,level-1.42,depth,.34,.19,2.55,COPPER)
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
	for side: int in [-1,1]:
		piece(side*9.94,(h+4)/2,.12,.87,h-4,.36,STONE)
		for j in int(h-5):
			piece(side*9.94,5+j,.34,1,.09,.16,"b29b84")
		for j in 3:
			piece(side*(2+j*3),h+1.04,-2.16,1.64,1.62,1.46,wall)
			piece(side*(2+j*3),h+1.1,-1.4,1.1,1.05,.08,DARK)
			piece(side*(2+j*3),h+1.91,-2,1.96,.14,2,DARK)
	for y: float in [4.3,h-.65,h,h+.24]:
		piece(0,y,-6,21.3,.29,13,STONE)
	for s: int in [-1,1]:
		piece(6*s,4.14,.55,8.8,.91,.2,DARK)
		var signboard: Label3D = Label3D.new()
		node.add_child(signboard)
		signboard.position = Vector3(s*6,4.14,.68)
		signboard.font_size = 64
		signboard.pixel_size = .009
		signboard.modulate = Color("ffce83")
		signboard.text = "ЗИНГЕРЪ" if singer else ["КНИЖНЫЙ МАГАЗИНЪ","АПТЕКА","БАКАЛЕЯ","КОФЕЙНЯ"][(n+s+4)%4]
	for i in range(-3,4):
		var u: float = i*3
		if i!=0 or z!=14 or x!=0:
			piece(u,.3,.1,3,.6,.24,"59535a")
			piece(u,1.92,.16,2.63,2.95,.25,DARK)
			piece(u,1.96,.31,2.28,2.46,.08,GOLD if i else "693c30")
			piece(u,2,.4,.1,2.8,.12,DARK)
			piece(u,2.66,.4,2.5,.1,.12,DARK)
			var cloth: String = "633342" if n%2 else COPPER
			if style==1:
				cloth = "c9ae85"
			piece(u,3.46,.65,2.98,.16,1.49,cloth,0,.48,Vector3.RIGHT)
			for stripe in 5:
				piece(u-1.22+stripe*.6,3.5,.65,.25,.16,1.51,STONE,0,.48,Vector3.RIGHT)
			if abs(i)==2 and lanterns:
				var glow: OmniLight3D = OmniLight3D.new()
				node.add_child(glow)
				glow.position = Vector3(u,2,1.1)
				glow.light_color = Color("ffbf64")
				glow.light_energy = 1.05
				glow.omni_range = 4
			if i==0:
				piece(u,1.58,.48,1.55,3.16,.22,"55332c")
				piece(u,2,.6,1.23,1.76,.08,"e6ad65")
				piece(u+.54,1.16,.7,.08,.54,.08,GOLD)
				piece(u,.09,.68,2,.18,.84,STONE)
			elif (n+signi(i)+4)%4==0:
				for shelf in 3:
					piece(u,1+shelf*.54,.47,2.24,.08,.15,"674732")
					for book in 9:
						var height: float = .24+.14*sin(book*7+shelf)
						piece(u-.91+book*.22,1+shelf*.54+height*.5,.48,.18,height,.1,["97482c","485e58","794342","9a723b"][(book+shelf)%4])
		for floor_index in int((h-5)/3):
			var y: float = 6.2+floor_index*3
			piece(u,y,-12.1,1.58,2.4,.23,STONE)
			piece(u,y,-12.24,1.34,2.16,.09,DARK if (i+n)%4 else GOLD)
			if singer:
				piece(u,y,.18,2.62,2.93,.36,"436072")
				for edge: int in [-1,1]:
					piece(u+edge*1.35,y,.39,.2,3,.4,"385052")
					piece(u+edge*.49,y,.39,.076,2.9,.12,"938977")
				piece(u,y+.64,.4,2.62,.084,.14,"b3a78a")
				if floor_index in [0,3]:
					piece(u,y-1.08,.61,2.71,.66,.29,"456b67")
					piece(u,y-1.08,.79,.43,.43,.08,"b49054",0,PI/4)
				piece(u,y-.83,.51,2.77,.23,.36,COPPER)
				continue
			piece(u,y,.08,1.65,2.46,.23,STONE)
			piece(u,y,.22,1.36,2.17,.1,GOLD if (i*3+n+floor_index)%5==0 else "344456")
			piece(u,y,.3,.08,2.2,.09,STONE)
			piece(u,y+.45,.31,1.4,.09,.08,STONE)
			piece(u,y-1.22,.25,1.94,.16,.56,STONE)
			if floor_index==0:
				window_crown(u,y,style)
			if style==1 and floor_index==1 and abs(i)==2:
				balcony(u,y)
			if style==2 and floor_index%2==0:
				piece(u,y+1.28,.27,2,.16,.52,STONE)
				piece(u,y+1.28,.48,.36,.46,.24,"ebd9b8")
	finish()

# Approximation of the glass corner lantern on the canal side.
func globe_tower(h: float) -> void:
	var x: float = 7.6
	var z: float = -2.35
	for floor_index in 5:
		var y: float = 5.94+floor_index*3
		piece(x,y,z,6.6,3,6.6,"354954",1)
		piece(x,y-1.4,z,6.88,.32,6.88,COPPER,1)
		for j in 12:
			var a: float = j*TAU/12
			piece(x+3.26*sin(a),y,z+3.26*cos(a),.21,3,.21,"91a095")
	piece(x,h+.12,z,7.44,.68,7.44,COPPER,1)
	band(x,z,h+.44,3.44,h+3.3,2.42,"334f54")
	band(x,z,h+3.3,2.42,h+5.8,1.86,"759392")
	for i in 12:
		var ray: Vector3 = Vector3(sin(i*TAU/12),0,cos(i*TAU/12))
		beam(Vector3(x,h+.42,z)+ray*3.46,Vector3(x,h+6,z)+ray*1.9,.18,"283d40")
	piece(x,h+6,z,4.15,.51,4.15,COPPER,1)
	piece(x,h+7.61,z,3.12,3.12,3.12,"93b9b8",2)
	piece(x,h+7.61,z,3.24,.11,3.24,"cfa769",1)
	for meridian in 3:
		var ray: Vector3 = Vector3(sin(meridian*PI/3),0,cos(meridian*PI/3))
		var center: Vector3 = Vector3(x,h+7.61,z)
		for i in 16:
			var a: float = i*PI/8
			var b: float = a+PI/8
			beam(center+1.6*(ray*cos(a)+Vector3.UP*sin(a)),center+1.6*(ray*cos(b)+Vector3.UP*sin(b)),.074,"927946")
	piece(x,h+9.24,z,.34,.51,.34,GOLD,1)

func window_crown(x: float,y: float,style: int) -> void:
	if style==0:
		for side: int in [-1,1]:
			piece(x+.51*side,y+1.39,.31,1.12,.16,.55,STONE,0,.32*side)
	elif style==1:
		for i in 9:
			var a: float = i*PI/8
			piece(x+.83*cos(a),y+1+.44*sin(a),.28,.22,.35,.32,STONE,0,a,Vector3.BACK)
	else:
		balcony(x,y)

func balcony(x: float,y: float) -> void:
	piece(x,y-1.2,.7,2.46,.2,1.47,STONE)
	piece(x,y-.27,1.33,2.35,.08,.09,DARK)
	for i in 10:
		piece(x-1.13+i*.25,y-.7,1.33,.046,.96,.06,DARK)
	for side: int in [-1,1]:
		piece(x+1.13*side,y-.27,.78,.08,.08,1.18,DARK)

func cathedral() -> void:
	var core: Node3D = group(self,Vector3(0,0,Plan.CENTRE_Z),true)
	solid(core,Vector3(0,15,0),Vector3(39,30,50.56))
	# Keep individual portico occluders separate from the entire church.
	for i in 8:
		var pillar: Node3D = group(self,Vector3((i-3.5)*4.74,0,Plan.PORTICO_Z),true)
		solid(pillar,Vector3(0,7,0),Vector3(1.9,14,1.9))
		begin(pillar)
		column(0,0,1.4)
		finish()
	begin(core)
	# Longer western nave, shorter eastern sanctuary, north transept.
	var length_m: float = Plan.BODY_LENGTH
	solid(core,Vector3(6,12,-3.16),Vector3(length_m,24,20.54))
	piece(6,12.6,-3.16,length_m,25.2,20.54,"b09c7c")
	piece(6,25.2,-3.16,length_m+.9,1,21.5,STONE)
	piece(6,26,-3.16,length_m+1.4,.74,22,COPPER)
	for side: int in [-1,1]:
		var count: int = 5 if side>0 else 2
		for i in count:
			var x: float = side*(22+4.4*i)
			piece(x,13.3,7.24,2.1,12.6,.55,DARK)
			piece(x+side*1.72,13,7.35,1,22,1,STONE)
			piece(x,21,7.4,4.5,.85,1.1,STONE)
	# West entrance and rounded apse.
	piece(42.4,12.5,-3.16,.5,15,7,DARK)
	piece(-29,11.5,-3.16,12,23,18,"b09c7c",1)
	piece(-29,23,-3.16,12.6,.8,18.6,STONE,1)
	finish()
	begin(core)
	var depth: float = Plan.BODY_WIDTH/1.58
	piece(0,9,16-depth/2,25,18,depth,"b09c7c")
	# Lunette in the north transept, with radial glazing bars.
	piece(0,13.1,16.1,11.8,.24,.64,STONE)
	for i in 23:
		var u: float = (i-11)*.48
		var height: float = sqrt(31-u*u)*.73
		piece(u,13.2+height*.5,16.07,.5,height,.14,"34414a")
	for i in 25:
		var angle: float = i*PI/24
		var rim: Vector3 = Vector3(5.72*cos(angle),13.1+4.18*sin(angle),16.33)
		piece(rim.x,rim.y,rim.z,.64,.82,.5,STONE,0,angle,Vector3.BACK)
		if i%3==0:
			beam(Vector3(0,13.1,16.28),rim,.12,"caba9c")
	for side: int in [-1,1]:
		for i in 3:
			piece(side*(7.6+2*i),14.7,16.12,.8,5.86,.52,STONE)
	piece(0,17.84,16.22,25,.45,.82,STONE)
	piece(0,18,16-depth/2,26,1,depth+1,STONE)
	for s: int in [-1,1]:
		piece(6.5*s,20,16-depth/2,13.55,.44,depth+1,"456367",0,s*.24)
		for j in 19:
			piece(6.5*s,20.23,j*2-20,13.5,.1,.09,COPPER,0,s*.24)
		for j in 8:
			piece(s*12.6,9,j*4-14,.32,10,2,DARK)
			piece(s*12.9,9,j*4-12,.9,16,1.35,STONE)
		piece(s*12.8,15.7,0,1.3,.52,33,STONE)
	finish().scale = Vector3(1.58,Plan.HEIGHT/44.5,1.58)
	begin(core)
	for i in 7:
		piece(0,i*.14,18,26-i*.42,.16,10-i*.65,"c6b89f" if i%2 else STONE)
	for i in range(-3,4):
		piece(3*i,7,16.1,2.1,12,.3,DARK)
		if i%2==0:
			piece(3*i,4,16.3,1.76,6.1,.19,"654137")
			piece(3*i,4,16.42,.09,6.1,.09,GOLD)
	piece(0,14,18,25,2.2,5,STONE)
	for i in 25:
		piece(i-12,15,18,1,8.2-abs(i-12)*.66,4,"bea37c")
	for s: int in [-1,1]:
		piece(s*6.2,17.2,18,13.4,.62,5,COPPER,0,s*.32)
	for y: float in [13.1,14.7,15.1]:
		piece(0,y,18,25.6,.24,5.55,"f4dfb6")
	for i in range(-10,11):
		piece(i,14.42,20.56,.36,.38,.28,"fff0c9")
	piece(0,16.7,20.55,2.4,.4,2.4,GOLD,1,PI/2,Vector3.RIGHT)
	finish().scale = Vector3(1.58,1.11,1.58)
	begin(core)
	# Drum, paired cornices and a ribbed copper shell.
	band(0,0,18,8.5,26,8.5,"aa9577",40)
	for i in 20:
		var a: float = i*TAU/20
		piece(8.46*sin(a),23,8.46*cos(a),1.25,4.4,.36,DARK,0,a,Vector3.UP)
		piece(8.7*sin(a+.157),23,8.7*cos(a+.157),.71,6,.71,STONE,1)
	for y: float in [20,25.7,26.35]:
		piece(0,y,0,18.7,.45,18.7,STONE,1)
	piece(0,26.8,0,19,.52,19,"28484c",1)
	for i in 10:
		var a: float = i*.144
		var b: float = a+.144
		band(0,0,27+11*sin(a),9*cos(a),27+11*sin(b),9*cos(b),COPPER,40)
		for j in 20:
			var radial: Vector3 = Vector3(sin(j*TAU/20),0,cos(j*TAU/20))
			beam(radial*9.04*cos(a)+Vector3.UP*(27+11*sin(a)),radial*9.04*cos(b)+Vector3.UP*(27+11*sin(b)),.14,"72a19a")
	piece(0,38,0,3.8,.5,3.8,"27454b",1)
	piece(0,39,0,2.5,2,2.5,DARK,1)
	for i in 8:
		piece(1.34*sin(i*PI/4),39,1.34*cos(i*PI/4),.25,2,.25,STONE,1)
	piece(0,40,0,3.5,.4,3.5,STONE,1)
	piece(0,40.3,0,3.4,3,3.4,COPPER,2)
	piece(0,43,0,.24,3,.24,GOLD)
	piece(0,43.5,0,1.8,.22,.22,GOLD)
	finish().scale = Vector3(1.58,Plan.HEIGHT/44.5,1.58)
	for s: int in [-1,1]:
		# Quarter arcs open onto Nevsky. The end bays stop short of the pavement.
		for i in 12:
			var a: float = (i+.5)*Plan.SWEEP/12
			var wing: Node3D = group(self,Vector3(s*(Plan.HALF_PORTICO+Plan.RADIUS*sin(a)),0,Plan.END_Z-Plan.RADIUS*cos(a)),true)
			wing.rotation.y = -a*s
			if i%2==0 and lanterns:
				var uplight: OmniLight3D = OmniLight3D.new()
				wing.add_child(uplight)
				uplight.position = Vector3(0,2,6.7)
				uplight.light_color = Color("ffac53")
				uplight.light_energy = 1.55
				uplight.omni_range = 8
			begin(wing)
			var rows: Array[float] = [-5.4,-1.8,1.8,5.4]
			if i==11:
				rows = [-6.0,-3.6,3.6,6.0]
			for offset: float in rows:
				if s>0 and i<11 and offset==5.4:
					model(wing,"capital").position.z = offset
				else:
					column(0,offset,1.0)
				solid(wing,Vector3(0,7,offset),Vector3(1.35,14,1.35))
			if s>0 and i<11:
				model(wing,"entablature")
			else:
				piece(0,15,0,4.55,2.1,14,"cbb694")
				for y: float in [14,15.85,16.32]:
					piece(0,y,0,4.62,.24,14.6,STONE)
				piece(0,16.6,0,4.62,.32,14.6,COPPER)
				for edge: int in [-1,1]:
					piece(0,16.93,edge*6.86,4.6,.46,.54,STONE)
					piece(0,17.26,edge*6.86,4.6,.21,.76,"f5dfb9")
				for rib in range(-5,6):
					piece(0,16.79,rib,4.53,.08,.066,"507e78")
			for k in 6:
				piece(0,.08+k*.15,0,4.8,.16,17-k*.5,STONE)
				if s<0 or i==11:
					piece((k-2.5)*.51,15.55,7.05,.34,.47,.3,STONE)
			if i==11:
				for j: int in [-1,1]:
					piece(0,7,j*5,3.3,14,3.8,STONE)
					solid(wing,Vector3(0,7,j*5),Vector3(3.3,14,3.8))
				piece(0,17.4,0,7,1.5,15,STONE)
				for k in [-1,1]:
					piece(0,14.4,k*5,6.3,.52,4.6,STONE)
					piece(0,1,k*5,6.2,1.24,4.4,"b4a184")
					piece(0,15.92,k*5,6.4,.28,4.6,STONE)
				piece(0,18.3,0,7.3,.3,15.4,COPPER)
			solid(wing,Vector3(0,15,0),Vector3(3.6,3,14))
			finish()

func column(x: float,z: float,extra: float = 0) -> void:
	piece(x,.64,z,1.66,.66,1.66,"baa687")
	band(x,z,1,.71,12+extra,.52,"d8c29e",32,true)
	for y: float in [1,1.25,11.86+extra,12.65+extra]:
		piece(x,y,z,1.49,.21,1.49,STONE,1)
	band(x,z,11.95+extra,.52,12.62+extra,.84,"bfa277",12)
	piece(x,12.9+extra,z,1.85,.32,1.85,STONE)

func tree(x: float,z: float) -> void:
	var node: Node3D = group(self,Vector3(x,0,z),true)
	solid(node,Vector3(0,3,0),Vector3(.55,6,.55))
	if z<0:
		var linden: Node3D = model(node,"linden")
		linden.rotation.y = x*2.4
		linden.scale = Vector3.ONE*(1+.14*sin(x))
		return
	begin(node)
	piece(0,2,0,.42,4,.42,"473531",1)
	var phase: float = sin(x*7+z)
	var height: float = 6.6+phase*1.15
	for i in 9:
		var a: float = phase+i*2.4
		var radius: float = 1.74-i*.17
		var crown: Vector3 = Vector3(sin(a)*radius,height-2.25+i*.49,cos(a)*radius)
		beam(Vector3(0,2.3+i*.2,0),crown,.19,"503c32")
		var tint: String = ["415741","677546","596939","89904e","778340"][(i+int(absf(x)))%5]
		piece(crown.x,crown.y,crown.z,2.6+phase*.4,3.3,2.7,tint,2,.34*sin(a))
	finish()

func fence(x: float,z: float) -> void:
	var node: Node3D = group(self,Vector3(x,0,z),true)
	solid(node,Vector3(0,.6,0),Vector3(10,1.2,.2))
	begin(node)
	piece(0,.12,0,10,.26,.38,"827768")
	for i in 5:
		piece(-5+i*2, .8,0,.16,1.54,.16,DARK)
		piece(-5+i*2,1.62,0,.24,.24,.24,"ba9457",2)
	for i in 25:
		piece(-5+i*.4,.76,0,.058,1.22,.07,DARK)
		piece(-5+i*.4,1.4,0,.12,.12,.07,DARK,0,PI/4)
	for y: float in [.22,1.12]:
		piece(0,y,0,10,.09,.1,DARK)
	finish()

func halo(parent: Node3D,at: Vector3,size_m: float) -> void:
	if not halo_map:
		var gradient: Gradient = Gradient.new()
		gradient.colors = PackedColorArray([Color(1,.68,.24,.8),Color(1,.37,.09,.18),Color(1,.22,.04,0)])
		gradient.offsets = PackedFloat32Array([0,.33,1])
		halo_map = GradientTexture2D.new()
		halo_map.gradient = gradient
		halo_map.fill = GradientTexture2D.FILL_RADIAL
		halo_map.fill_from = Vector2(.5,.5)
		halo_map.fill_to = Vector2(1,.5)
	var glow: Sprite3D = Sprite3D.new()
	parent.add_child(glow)
	glow.texture = halo_map
	glow.pixel_size = size_m
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.position = at

func lamp(x: float,z: float) -> void:
	var node: Node3D = group(self,Vector3(x,0,z),true)
	solid(node,Vector3(0,3,0),Vector3(.45,6,.45))
	var cast_iron: Node3D = model(node,"lamp")
	if not lanterns:
		var shell: MeshInstance3D = cast_iron.get_child(0)
		for i in shell.mesh.get_surface_count():
			var glass: StandardMaterial3D = shell.mesh.surface_get_material(i)
			if glass.emission_enabled:
				var off: StandardMaterial3D = glass.duplicate()
				off.emission_enabled = false
				shell.set_surface_override_material(i,off)
	if lanterns:
		for s: int in [-1,1]:
			halo(node,Vector3(s*.89,5.08,0),.052)
		var l: OmniLight3D = OmniLight3D.new()
		node.add_child(l)
		l.position.y = 4
		l.light_color = Color("ffae59")
		l.light_energy = 3.2
		l.omni_range = 10

func light() -> void:
	var economy: bool = quality==Quality.ECONOMY or (quality==Quality.AUTO and OS.has_feature("web"))
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-23,52,0)
	sun.light_color = Color("b1c6ec" if cool else "ffd1b4")
	sun.light_energy = .25
	sun.shadow_enabled = shadows and not economy
	sun.shadow_blur = 1.6
	sun.directional_shadow_max_distance = 90
	sun.directional_shadow_blend_splits = true
	var env: Environment = Environment.new()
	env.sky = Sky.new()
	var atmosphere: ShaderMaterial = ShaderMaterial.new()
	atmosphere.shader = preload("res://assets/materials/dusk.gdshader")
	env.sky.sky_material = atmosphere
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("99aed9" if cool else "abb5cf")
	env.ambient_light_energy = .44
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = .82
	env.tonemap_white = 3.2
	env.adjustment_enabled = true
	env.adjustment_saturation = .95
	env.adjustment_contrast = 1.12
	env.fog_enabled = true
	env.fog_light_color = Color("8797b4" if cool else "b09ba6")
	env.fog_density = .0038
	env.fog_sky_affect = .18
	get_viewport().world_3d.environment = env
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if economy else Viewport.MSAA_2X

func person(parent: Node3D,coat: String) -> Node3D:
	var variant: String = {"374539":"clerk","674057":"lady","926846":"walker"}.get(coat,"hero")
	var body: Node3D = model(parent,variant)
	# Keep the original gait and hip/shoulder transforms independent of glTF ordering.
	var order: Array[String] = ["Torso","LegR","LegL","ArmR","ArmL"]
	for i in order.size():
		body.move_child(body.get_node(order[i]),i)
	return body

func stride(body: Node3D,swing: float) -> void:
	for i in 4:
		var limb: Node3D = body.get_child(i+1)
		limb.rotation.x = swing if i==0 or i==3 else -swing

func vehicles() -> void:
	tram = group(self,Vector3(25,0,1.86),true)
	solid(tram,Vector3(0,1.8,0),Vector3(10,3.6,2.4))
	model(tram,"car")
	if lanterns:
		halo(tram,Vector3(5.24,1.01,0),.038)
		for position_x: float in [-2.4,2.4,5.55]:
			var bulb: OmniLight3D = OmniLight3D.new()
			tram.add_child(bulb)
			bulb.position = Vector3(position_x,1.04 if position_x>5 else 2.71,0)
			bulb.light_color = Color("ffc479")
			bulb.light_energy = 1.26
			bulb.omni_range = 3.2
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
			for side: int in [-1,1]:
				piece(-.58,1.87,side*.84,.09,.91,.08,"9a7646")
				piece(0,.52,side,1.85,.13,.36,"473730")
				for end: int in [-1,1]:
					piece(end*1.34,1,side,.98,.11,.4,DARK)
					piece(end*1.34+.5,.89,side,.36,.08,.42,DARK,0,.67)
					piece(end*1.34-.5,.89,side,.36,.08,.42,DARK,0,-.67)
			piece(2.07,1.2,0,.06,.58,.96,DARK)
			for k in 8:
				piece(2.11,1.2,k*.12-.42,.03,.52,.036,"cd9f57")
			piece(1.23,1.24,0,1.44,.63,1.29,COPPER)
			piece(1.99,1.2,0,.12,.71,1.12,"be9147")
			for s: int in [-1,1]:
				piece(2,1.42,s*.74,.3,.3,.3,GOLD,2)
		else:
			piece(2.01,.99,0,.24,1.2,.22,"382822",2,-.28)
			piece(3.57,1.91,0,.36,1.22,.49,"372729",2,.43)
			piece(4.5,2.03,0,.43,.39,.45,"48322a",2)
			piece(4.32,2.08,0,.078,.52,.51,"261e1b",1,PI/2)
			piece(3,1.24,0,2,.92,.79,"834e35",2)
			piece(3.77,1.73,0,.63,1.4,.57,"834e35",2,.46)
			piece(4.17,2.18,0,.95,.48,.48,"73432e",2,.34)
			for s: int in [-1,1]:
				beam(Vector3(.38,1.7,s*.65),Vector3(4.28,2.12,s*.26),.035,"342324")
				piece(4.05,2.26,s*.22,.087,.09,.08,DARK,2)
				piece(3.48,1.29,s*.37,.12,.78,.08,DARK,0,.3)
				piece(2.5,1,s*.46,2.8,.08,.08,DARK)
				piece(3.96,2.48,s*.14,.12,.32,.1,DARK)
				for j: int in [-1,1]:
					var hoof: float = 3+j*.62+s*.19
					beam(Vector3(3+j*.56,1.26,s*.24),Vector3(hoof,.54,s*.24),.2,"693c29")
					piece(hoof,.31,s*.24,.13,.54,.14,"4e3129",1)
					piece(hoof+.04,.08,s*.24,.21,.16,.19,DARK)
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
			for k in 6:
				piece(base*s,r,(gauge+.09)*j,r*1.8,.045,.045,"bd945d",0,k*PI/6)
			piece(base*s,r,(gauge+.12)*j,r*.45,.09,r*.45,DARK,1,PI/2,Vector3.RIGHT)
