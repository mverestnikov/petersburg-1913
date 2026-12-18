extends "res://district/geometry.gd"
# Elliptical tailoring profiles in metres, local +Z forward.
const COAT := "366078"
const PIPING := "203646"
const WOOL := "384052"
const LEATHER := "412c2a"
const SKIN := "dc996e"
var chest := Node3D.new()
var hips: Array[Node3D] = []
var knees: Array[Node3D] = []
var shoulders: Array[Node3D] = []
var elbows: Array[Node3D] = []
var clock := 0.

func profile(y: float, z: float, rows: Array, shade: String, x:=0.) -> void:
	# row = height, half width, half depth, forward offset
	brush.set_color(Color(shade))
	for i in rows.size()-1:
		var a: Vector4=rows[i]
		var b: Vector4=rows[i+1]
		for k in 12:
			for corner in [0,2,1,1,2,3]:
				var angle: float=(k+corner%2)*TAU/12
				var ring:=a if corner<2 else b
				var slope: float=((a.y-b.y)+(a.z-b.z))*.5/maxf(.001,b.x-a.x)
				brush.set_normal(Vector3(sin(angle),slope,cos(angle)).normalized())
				brush.add_vertex(Vector3(x+sin(angle)*ring.y,y+ring.x,z+cos(angle)*ring.z+ring.w))

func _ready() -> void:
	paint.emission_enabled=true
	paint.emission=Color("141a23")
	add_child(chest)
	begin(chest)
	profile(0,0,[Vector4(-.26,.224,.182,-.034),Vector4(-.1,.196,.146,0),
		Vector4(.16,.165,.128,0),Vector4(.39,.212,.146,.01),
		Vector4(.49,.218,.116,0),Vector4(.535,.092,.084,0)],COAT)
	profile(.48,0,[Vector4(0,.16,.135,0),Vector4(.071,.125,.116,0),Vector4(.096,.084,.085,0)],"bd5438")
	# Back half-belt and centre seam continue down into the coat vent.
	piece(0,.15,-.122,.204,.044,.026,PIPING)
	beam(Vector3(0,.13,-.128),Vector3(0,-.099,-.145),.011,PIPING)
	beam(Vector3(0,-.099,-.145),Vector3(0,-.26,-.216),.012,PIPING)
	beam(Vector3(.056,.514,.105),Vector3(.028,.343,.16),.055,"ac462c")
	for side: int in [-1,1]:
		piece(side*.078,.15,-.137,.026,.026,.015,"daaa63",2)
		beam(Vector3(side*.14,.48,.088),Vector3(0,.29,.145),.046,PIPING)
		beam(Vector3(side*.171,.09,.055),Vector3(side*.08,.05,.123),.021,PIPING)
		for j in 3:
			piece(side*.049,.09+j*.088,.148,.026,.026,.026,"edc17a",2)
	# Collar, jaw, nose, hair, moustache, felt bowler with a grosgrain band.
	profile(.545,.025,[Vector4(0,.06,.073,.016),Vector4(.064,.102,.107,0),Vector4(.16,.096,.11,0)],SKIN)
	piece(0,.644,.134,.033,.051,.042,SKIN,2)
	piece(0,.616,.13,.093,.023,.032,LEATHER,2)
	piece(0,.675,-.032,.218,.193,.162,LEATHER,2)
	for side: int in [-1,1]:
		piece(side*.098,.644,.025,.039,.055,.036,SKIN,2)
		piece(side*.044,.666,.124,.018,.016,.017,"312734",2)
	profile(.699,0,[Vector4(0,0,0,0),Vector4(.012,.17,.184,0),Vector4(.021,.17,.184,0),
		Vector4(.025,.123,.14,0),Vector4(.108,.113,.124,0),Vector4(.14,.08,.096,0),Vector4(.153,0,0,0)],"252335")
	band(0,0,.725,.141,.759,.137,"76473a",16)
	finish()
	for side: int in [-1,1]:
		var thigh := group(self,Vector3(side*.095,.946,0))
		hips.append(thigh)
		begin(thigh)
		profile(0,0,[Vector4(-.46,.079,.084,0),Vector4(-.35,.087,.095,0),Vector4(-.09,.099,.12,0),Vector4(.04,.081,.099,0)],WOOL)
		finish()
		var shin := group(thigh,Vector3.DOWN*.43)
		knees.append(shin)
		begin(shin)
		profile(0,0,[Vector4(-.432,.074,.085,0),Vector4(-.379,.079,.083,0),Vector4(-.165,.07,.085,-.012),Vector4(.037,.079,.084,0)],WOOL)
		profile(-.514,.05,[Vector4(0,.076,.143,0),Vector4(.053,.081,.15,.008),Vector4(.094,.075,.12,0),Vector4(.148,.065,.08,-.05)],LEATHER)
		finish()
		var arm := group(chest,Vector3(side*.22,.425,0))
		shoulders.append(arm)
		begin(arm)
		profile(0,0,[Vector4(-.314,.059,.067,0),Vector4(-.036,.078,.094,0),Vector4(.039,.063,.078,0),Vector4(.07,0,0,0)],COAT)
		finish()
		var sleeve := group(arm,Vector3.DOWN*.289)
		elbows.append(sleeve)
		begin(sleeve)
		profile(0,0,[Vector4(-.268,.064,.07,0),Vector4(-.116,.065,.069,0),Vector4(.034,.06,.066,0)],COAT)
		band(0,0,-.28,.071,-.252,.071,PIPING,10)
		piece(0,-.32,0,.096,.153,.101,LEATHER,2)
		finish()
	var shadow:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1.05,.84)
	shadow.mesh=plane
	shadow.position.y=.018
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/contact.gdshader")
	shadow.material_override=mat
	add_child(shadow)
	pose(0,0,0)

func pose(phase: float,speed: float,turn: float) -> void:
	var weight := smoothstep(0.,1.65,speed)
	var run := smoothstep(2.,5.,speed)
	var sway := sin(phase)*weight
	var bob := (.035+.034*run)*sway*sway
	chest.position.y=.946+bob+.005*sin(clock*3.)
	chest.rotation=Vector3(.04*weight+.18*run,.17*sway,-.085*clampf(turn,-1.,1.))
	for i in 2:
		var side := i*2.-1.
		var swing := sway*side
		var bend := weight*maxf(0.,side*cos(phase))*(.54+.78*run)
		hips[i].rotation.x=-swing*(.42+.26*run)-bend*.48
		knees[i].rotation.x=bend
		hips[i].position.y=.946+bob
		shoulders[i].rotation=Vector3(swing*(.4+.34*run)+.23*run,0,side*.1)
		elbows[i].rotation.x=-.19-.24*weight-.76*run

func _process(dt: float) -> void:
	clock+=dt
