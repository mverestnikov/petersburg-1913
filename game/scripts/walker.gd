extends "res://district/geometry.gd"
# Elliptical tailoring profiles in metres, local +Z forward.
const COAT := "354c64"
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
var occluded := ShaderMaterial.new()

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

# Tailored panels face the front of the jacket (+Z), mirrored at the placket.
func panel(shade: String, vertices: Array[Vector3]) -> void:
	brush.set_color(Color(shade))
	brush.set_normal(Vector3.BACK)
	for i in range(1,vertices.size()-1):
		var a:=vertices[0]
		var b:=vertices[i]
		var c:=vertices[i+1]
		var flip:=(b-a).cross(c-a).z>0
		brush.add_vertex(a)
		brush.add_vertex(c if flip else b)
		brush.add_vertex(b if flip else c)

func suit() -> void:
	profile(0,0,[Vector4(-.116,.21,.157,-.012),Vector4(.01,.19,.141,0),
		Vector4(.16,.165,.128,0),Vector4(.39,.212,.146,.01),
		Vector4(.49,.218,.116,0),Vector4(.535,.092,.084,0)],COAT)
	const LINEN := "f3e7d0"
	profile(.49,0,[Vector4(0,.117,.11,0),Vector4(.079,.094,.093,0),Vector4(.084,.08,.08,0)],LINEN)
	beam(Vector3(0,.425,-.128),Vector3(0,.15,-.13),.008,PIPING)
	beam(Vector3(0,.15,-.13),Vector3(0,-.116,-.169),.008,PIPING)
	for side: int in [-1,1]:
		panel("956a48",[Vector3(0,.035,.149),Vector3(side*.06,.008,.147),
			Vector3(side*.11,.43,.154),Vector3(0,.44,.161)])
		panel(LINEN,[Vector3(0,.34,.165),Vector3(side*.092,.502,.123),Vector3(0,.54,.128)])
		panel(PIPING,[Vector3(0,.16,.154),Vector3(side*.153,.422,.125),
			Vector3(side*.099,.443,.155),Vector3(side*.137,.455,.12),Vector3(side*.081,.523,.104)])
		beam(Vector3(side*.17,.09,.062),Vector3(side*.078,.063,.133),.019,PIPING)
		piece(side*.078,.15,-.13,.027,.027,.019,"d5ad6e",2)
	# Wine-coloured tie and waistcoat buttons.
	piece(0,.49,.148,.046,.054,.03,"823e36",2)
	beam(Vector3(0,.49,.141),Vector3(0,.35,.167),.028,"823e36")
	for j in 4:
		piece(0,.085+j*.066,.159,.018,.018,.018,"ebc288",2)
	beam(Vector3(.083,.337,.15),Vector3(.144,.35,.116),.021,LINEN)

func cap() -> void:
	# Flat cloth crown falling forward over the peak.
	piece(0,.71,.123,.23,.024,.165,"42312a",2,.115,Vector3.RIGHT)
	profile(.689,0,[Vector4(0,.107,.116,0),Vector4(.027,.113,.121,0),
		Vector4(.036,.14,.164,.022),Vector4(.073,.131,.148,-.004),
		Vector4(.106,.092,.11,-.023),Vector4(.123,0,0,-.036)],"805940")
	band(0,0,.689,.115,.712,.12,"49342b",16)
	piece(0,.813,-.036,.022,.012,.022,LEATHER,2)

func _ready() -> void:
	occluded.shader=preload("res://scripts/occluded.gdshader")
	paint.next_pass=occluded
	paint.emission_enabled=true
	paint.emission=Color("141a23")
	add_child(chest)
	begin(chest)
	suit()
	# Jaw, nose, moustache and swept hair.
	profile(.545,.025,[Vector4(0,.06,.073,.016),Vector4(.064,.102,.107,0),Vector4(.16,.096,.11,0)],SKIN)
	piece(0,.644,.134,.033,.051,.042,SKIN,2)
	piece(0,.616,.13,.093,.023,.032,LEATHER,2)
	piece(0,.675,-.032,.218,.193,.162,LEATHER,2)
	for side: int in [-1,1]:
		piece(side*.098,.644,.025,.039,.055,.036,SKIN,2)
		piece(side*.044,.666,.124,.018,.016,.017,"312734",2)
	cap()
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
		band(0,0,-.279,.062,-.257,.064,"e8decb",10)
		piece(0,-.32,0,.096,.153,.101,SKIN,2)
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
