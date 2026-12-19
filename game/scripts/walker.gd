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

var ankles: Array[Node3D] = []
var head := Node3D.new()
var hem := Node3D.new()
var jacket: String = COAT
var hair: String = "463129"
var trousers: String = WOOL
var seated: bool = false
var skirt: bool = false
var beard: bool = false
var player_model: bool = true
var cycle: float = .26
var gait: float = 0.
var steering: float = 0.
var cadence: float = 1.36

# Interpolate the slopes across adjacent rings so a seam doesn't read as a ledge.
func profile(y: float,z: float,rows: Array,shade: String,x: float=0.,pleats: float=0.) -> void:
	var count: int = 32 if pleats else (20 if player_model else 14)
	var rings := PackedVector3Array()
	var normals := PackedVector3Array()
	for i in rows.size():
		var ring: Vector4 = rows[i]
		var slope: Vector4 = rows[mini(i+1,rows.size()-1)]-rows[maxi(i-1,0)]
		for k in count:
			var a: float = k*TAU/count
			var fold: float = pleats*(1.-float(i)/(rows.size()-1))
			var radius: float = 1.+fold*cos(8.*a)
			rings.append(Vector3(x+sin(a)*ring.y*radius,y+ring.x,z+cos(a)*ring.z*radius+ring.w))
			var tangent: float = a+fold*8.*sin(8.*a)
			var ny: float = -(slope.y*sin(a)*sin(a)+slope.z*cos(a)*cos(a)+slope.w*cos(a))/maxf(.001,slope.x)
			normals.append(Vector3(sin(tangent),ny,cos(tangent)*ring.y/maxf(.001,ring.z)).normalized())
	brush.set_color(Color(shade))
	for i in rows.size()-1:
		for k in count:
			for corner: int in [0,2,1,1,2,3]:
				var j: int = (i+(corner>>1))*count+(k+corner%2)%count
				brush.set_normal(normals[j])
				brush.add_vertex(rings[j])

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
	profile(0,0,[Vector4(-.164,.231,.18,-.014),Vector4(-.139,.23,.183,-.014),Vector4(.01,.212,.17,-.008),
		Vector4(.16,.174,.132,0),Vector4(.39,.212,.146,.01),
		Vector4(.45,.222,.125,0),Vector4(.49,.176,.11,0),Vector4(.535,.092,.084,0)],COAT)
	const LINEN := "f3e7d0"
	profile(.49,0,[Vector4(0,.117,.11,0),Vector4(.079,.094,.093,0),Vector4(.084,.08,.08,0)],LINEN)
	beam(Vector3(0,.425,-.128),Vector3(0,.15,-.13),.008,PIPING)
	beam(Vector3(0,.15,-.134),Vector3(0,.01,-.18),.007,PIPING)
	beam(Vector3(0,.01,-.18),Vector3(0,-.163,-.199),.007,PIPING)
	# Half-belt follows the shaped back at the waist.
	for side: int in [-1,1]:
		beam(Vector3(0,.123,-.148),Vector3(side*.096,.131,-.126),.032,"2a4158")
		beam(Vector3(side*.096,.131,-.126),Vector3(side*.144,.148,-.085),.029,"2a4158")
	for side: int in [-1,1]:
		panel("956a48",[Vector3(0,.035,.149),Vector3(side*.06,.008,.147),
			Vector3(side*.11,.43,.154),Vector3(0,.44,.161)])
		panel(LINEN,[Vector3(0,.34,.165),Vector3(side*.092,.502,.123),Vector3(0,.54,.128)])
		panel(PIPING,[Vector3(0,.16,.154),Vector3(side*.153,.422,.125),
			Vector3(side*.099,.443,.155),Vector3(side*.137,.455,.12),Vector3(side*.081,.523,.104)])
		beam(Vector3(side*.17,.09,.062),Vector3(side*.078,.063,.133),.019,PIPING)
		piece(side*.084,.131,-.144,.021,.021,.013,"d5ad6e",2)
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

func face() -> void:
	# Neck, chin, cheekbones, brow and nape share an elliptical section.
	profile(0,0,[Vector4(.485,.069,.066,0),Vector4(.586,.061,.065,0),
		Vector4(.59,.044,.058,.046),Vector4(.612,.074,.082,.029),
		Vector4(.663,.088,.098,.017),Vector4(.717,.086,.099,.012),
		Vector4(.779,.065,.077,0),Vector4(.805,.001,.001,0)],SKIN)
	profile(0,0,[Vector4(.621,.012,.014,.112),Vector4(.633,.019,.018,.115),
		Vector4(.684,.009,.009,.106)],SKIN)
	piece(0,.697,-.047,.193,.204,.155,hair,2)
	for side: int in [-1,1]:
		piece(side*.087,.65,.008,.026,.053,.033,SKIN,2)
		piece(side*.038,.662,.106,.014,.009,.008,"392a27",2)
		piece(side*.038,.676,.105,.042,.008,.01,hair,2,side*.1)
		piece(side*.081,.693,.018,.023,.081,.089,hair,2)
		if not skirt:
			piece(side*.021,.619,.111,.056,.018,.019,hair,2,side*.21)
	piece(0,.608,.111,.043,.007,.009,"9d5849",2)
	if beard:
		profile(0,0,[Vector4(.514,.02,.022,.093),Vector4(.563,.058,.057,.068),
			Vector4(.62,.081,.084,.036),Vector4(.648,.083,.055,.018)],hair)

func limb(side: int) -> void:
	var thigh: Node3D = group(self,Vector3(side*.091,.94,0))
	hips.append(thigh)
	begin(thigh)
	profile(0,0,[Vector4(-.498,.031,.036,0),Vector4(-.458,.076,.08,.004),
		Vector4(-.4,.079,.087,.006),Vector4(-.31,.078,.093,0),
		Vector4(-.18,.094,.111,-.003),Vector4(-.06,.102,.124,-.01),
		Vector4(.036,.087,.1,0),Vector4(.075,.01,.01,0)],trousers)
	finish()
	var shin: Node3D = group(thigh,Vector3.DOWN*.45)
	knees.append(shin)
	begin(shin)
	profile(0,0,[Vector4(-.44,.065,.079,0),Vector4(-.402,.075,.082,.007),
		Vector4(-.376,.067,.074,0),Vector4(-.35,.071,.079,-.004),
		Vector4(-.226,.073,.082,-.016),Vector4(-.151,.079,.088,-.013),
		Vector4(-.075,.074,.077,0),Vector4(-.025,.08,.087,.004),
		Vector4(.035,.068,.073,0),Vector4(.066,.02,.025,0)],trousers)
	finish()
	var ankle: Node3D = group(shin,Vector3.DOWN*.45)
	ankles.append(ankle)
	begin(ankle)
	profile(0,0,[Vector4(-.085,.066,.144,.061),Vector4(-.064,.068,.148,.061)],"241c20")
	profile(0,0,[Vector4(-.064,.067,.147,.06),Vector4(-.036,.067,.142,.058),
		Vector4(-.012,.062,.119,.04),Vector4(.02,.059,.084,.007),Vector4(.088,.055,.062,0)],LEATHER)
	finish()
	var arm: Node3D = group(chest,Vector3(side*.201,.423,0))
	shoulders.append(arm)
	begin(arm)
	profile(0,0,[Vector4(-.335,.041,.05,0),Vector4(-.29,.064,.07,0),
		Vector4(-.24,.062,.071,0),Vector4(-.125,.071,.082,0),
		Vector4(-.027,.082,.094,0),Vector4(.031,.069,.078,0),
		Vector4(.057,.043,.049,0),Vector4(.069,.001,.001,0)],jacket)
	finish()
	var elbow: Node3D = group(arm,Vector3.DOWN*.296)
	elbows.append(elbow)
	begin(elbow)
	profile(0,0,[Vector4(-.27,.054,.061,0),Vector4(-.25,.056,.063,0),
		Vector4(-.206,.053,.059,0),Vector4(-.094,.064,.072,0),
		Vector4(-.038,.06,.068,0),Vector4(-.012,.066,.072,0),
		Vector4(.043,.046,.053,0),Vector4(.056,.01,.01,0)],jacket)
	band(0,0,-.28,.049,-.261,.052,"e8decb",12)
	profile(0,0,[Vector4(-.412,.008,.014,.018),Vector4(-.392,.03,.039,.01),
		Vector4(-.35,.035,.049,0),Vector4(-.297,.028,.036,0),Vector4(-.255,.031,.036,0)],SKIN)
	piece(-side*.024,-.341,.031,.031,.076,.031,SKIN,2,-.24,Vector3.RIGHT)
	finish()

func _ready() -> void:
	if player_model:
		occluded.shader=preload("res://scripts/occluded.gdshader")
		paint.next_pass=occluded
		paint.emission_enabled=true
		paint.emission=Color("141a23")
	add_child(hem)
	add_child(chest)
	begin(chest)
	suit()
	finish()
	chest.add_child(head)
	begin(head)
	face()
	cap()
	finish()
	for side: int in [-1,1]:
		limb(side)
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
	reset_pose()

func reset_pose() -> void:
	gait=0.
	cycle=.26
	steering=0.
	pose(0.)

# Advance by horizontal distance, including when the player slides along a wall.
func advance(distance: float,turn: float,dt: float) -> void:
	var speed: float = distance/dt
	gait=lerpf(gait,speed,1.-exp(-15.*dt))
	steering=lerpf(steering,clampf(turn,-1.,1.),1.-exp(-9.*dt))
	var run: float = smoothstep(1.85,4.6,gait)
	cadence=lerpf(1.12+.18*minf(gait,1.8),2.72,run)
	cycle=fposmod(cycle+distance/cadence+absf(steering)*dt*.94*(1.-smoothstep(0.,.6,gait)),1.)
	pose(run)

# During support the ankle moves backwards at ground speed. During recovery,
# flex the knee and lift the toe, then extend the leg towards heel strike.
func leg(i: int,t: float,height: float,weight: float,run: float) -> void:
	var contact: float = lerpf(.53,.285,run)
	var u: float = maxf(0.,(t-contact)/(1.-contact))
	var reach: float = cadence*contact*.5
	var forward: float = reach-t*cadence
	if t>contact:
		forward=lerpf(-reach,reach,smoothstep(0.,1.,u))
	var lift: float = sin(PI*u)
	var rise: float = lift*lift*(.115+.245*run)*(1.+.35*cos(PI*u))
	var pitch: float = lift*(.34+.66*run)*cos(PI*u)
	forward*=weight
	var down: float = height-.085-rise*weight
	var bend: float = 2.*acos(clampf(Vector2(forward,down).length()/.90,0.,1.))
	var hip: float = -atan2(forward,down)-bend*.5
	hips[i].position.y=height
	hips[i].rotation.x=hip
	knees[i].rotation.x=bend
	ankles[i].rotation.x=-hip-bend-pitch*weight

func pose(run: float) -> void:
	var weight: float = smoothstep(.005,.85,gait)
	var turn_step: float = absf(steering)*(1.-weight)
	var swing: float = cos(TAU*cycle)*weight
	var idle: float = 1.-weight
	var walk_y: float = .934-.046*cos(2.*TAU*(cycle-.015))
	var run_y: float = .882-.071*cos(2.*TAU*(cycle-.15))
	var height: float = lerpf(.985,lerpf(walk_y,run_y,run),weight)
	var breath: float = sin(clock*2.3)
	chest.position=Vector3(.024*sin(TAU*cycle)*weight+.013*idle,height+.004*breath,0)
	chest.rotation=Vector3(.025+.055*weight+.17*run+(.09 if beard else 0.),
		.115*swing+.19*steering+.018*breath,-.038*swing-.085*steering)
	head.rotation=Vector3(-.12*run,-.092*swing+.12*steering+.03*sin(clock*1.4),.025*swing)
	hem.position.y=height
	hem.rotation=Vector3(.036*swing,-.09*swing,0)
	for i in 2:
		var side: float = i*2.-1.
		var t: float = fposmod(cycle+i*.5,1.)
		leg(i,t,height,weight+.22*turn_step,run)
		hips[i].rotation.z=side*.026*idle
		ankles[i].rotation.y=side*(.08+.094*idle)
		ankles[i].rotation.z=-hips[i].rotation.z
		var arm: float = cos(TAU*(t-.035))*weight
		shoulders[i].rotation=Vector3(.105+idle*(.062+.041*side+.015*breath)+arm*(.32+.27*run)+.28*run,-side*.09*run,side*(.157+.043*run))
		elbows[i].rotation=Vector3(-.33-.054*weight-1.02*run+.112*arm-.07*side*idle,0,-side*.18)
		if seated:
			chest.position.y=.625+.005*breath
			chest.rotation.x=.19
			hips[i].position.y=.625
			hips[i].rotation=Vector3(-1.48,side*.115,0)
			knees[i].rotation.x=1.37+.12*side
			ankles[i].rotation.x=.11-.12*side
			shoulders[i].rotation.x=-.21
			elbows[i].rotation=Vector3(-1.21,0,-side*.41)

func _process(dt: float) -> void:
	clock+=dt
