extends "res://district/geometry.gd"

# Scenic elevations for the view from the water. Each has a local +Z front,
# X along the cornice and Y measured from the pavement. Origin and yaw follow
# the bridge axis. The off-route elevations are deliberately simplified.
const QUAY := 3.4
const CUT := "aa9183"
const STONE := "e3ccb0"
const LIME := "f3e5cb"
const SLATE := "4d5560"
const DARK := "34323f"
const COPPER := "477671"
const GOLD := "f8c059"
const PAINT := "b65945"
const TRIM := "dc896b"
const SAND := "e5b970"

func build() -> void:
	# Small finials and clocks are only a few pixels wide from the footway.
	ball.radial_segments = 8
	ball.rings = 3
	exchange()
	beacon(-270.,-60.)
	beacon(-347.,-218.)
	palace()
	admiralty()

func place(x: float,z: float,yaw: float) -> void:
	finish().transform = Transform3D(Basis(Vector3.UP,yaw),Vector3(x,QUAY,z))

# The outlines of the window reveals, recessed glass and the shallow trim are
# flat at these viewing distances. Spend the silhouette budget on real columns.
func panel(x: float,y: float,z: float,width: float,height: float,color: String) -> void:
	var p := Vector3(x-width*.5,y,z)
	var w := Vector3.RIGHT*width
	var h := Vector3.UP*height
	brush.set_color(Color(color))
	brush.set_normal(Vector3.BACK)
	for v: Vector3 in [p,p+h,p+w,p+w,p+h,p+h+w]:
		brush.add_vertex(v)

func triangle(x: float,y: float,z: float,width: float,height: float,color: String) -> void:
	brush.set_color(Color(color))
	brush.set_normal(Vector3.BACK)
	brush.add_vertex(Vector3(x-width*.5,y,z))
	brush.add_vertex(Vector3(x,y+height,z))
	brush.add_vertex(Vector3(x+width*.5,y,z))

func doric(x: float,z: float,y: float,h: float,r: float) -> void:
	piece(x,y+.22,z,r*2.6,.44,r*2.6,STONE)
	band(x,z,y+.44,r,y+h-.91,r*.81,LIME,10)
	band(x,z,y+h-.91,r*.81,y+h-.43,r*1.24,STONE,10)
	piece(x,y+h-.215,z,r*2.55,.43,r*2.55,LIME)

func pediment(x: float,y: float,z: float,w: float,h: float) -> void:
	triangle(x,y,z,w,h,STONE)
	triangle(x,y+.15,z+.12,w*.86,h*.8,CUT)
	triangle(x,y+.22,z+.19,w*.76,h*.67,"d1b798")
	for side: int in [-1,1]:
		beam(Vector3(x+side*w*.5,y,z+.21),Vector3(x,y+h,z+.21),.6,LIME)
	piece(x,y,z,w,.5,1.3,LIME)

func exchange() -> void:
	begin(self)
	# Grey granite stylobate, deep colonnade, high central hall and gable.
	for i in 8:
		piece(0,.29+i*.56,0,57.-i*.95,.57,95.-i*1.35,"98837a" if i%2 else "b09c8b")
	piece(0,4.52,0,50.7,.45,85.8,STONE)
	piece(0,11.4,0,35.,13.4,68.,"c1a17f")
	for i in 7:
		var x := (i-3)*4.7
		panel(x,4.72,34.1,3.8,10.,CUT)
		panel(x,4.72,34.3,3.15,9.3,DARK)
		panel(x,12.3,34.4,3.15,.22,STONE)
	for signum: int in [-1,1]:
		for i in 10:
			doric((i-4.5)*5.05,40.5*signum,4.72,13.2,1.15)
		for j in range(1,13):
			var z := (j-6.5)*81./13.
			doric(signum*22.725,z,4.72,13.2,1.15)
			piece(17.5*signum,10.7,z,.3,7.9,3.6,DARK)
	piece(0,18.3,0,49.6,.85,85.,STONE)
	piece(0,19.65,0,49.,1.9,84.,"d4bda9")
	for i in 29:
		panel((i-14)*1.66,18.8,42.15,.62,1.6,LIME)
	piece(0,20.78,0,51.,.51,86.,LIME)
	for side: int in [-1,1]:
		piece(side*13.,23.,0,26.8,.65,86.6,SLATE,0,side*.18)
	pediment(0.,21.1,43.,52.,4.7)
	piece(0,23.8,0,24.,7.,52.,SAND)
	piece(0,27.28,0,25.3,.52,53.,LIME)
	piece(0,27.71,0,25.6,.35,53.3,SLATE)
	for i in 7:
		panel((i-3)*3.1,25.1,26.1,1.8,1.8,DARK)
	# Bronze crest and trident against the sky.
	piece(0.,26.,42.,12.,.9,3.4,CUT)
	for side: int in [-1,1]:
		for i in 4:
			var x := (i+1)*1.26*side
			beam(Vector3(x,26.3,42),Vector3(x+side*1.,29.7-i*.78,42),.72,COPPER)
	piece(0.,28.,42.,1.5,3.6,1.6,COPPER)
	piece(0.,30.,42.,1.1,1.4,1.1,COPPER,2)
	piece(1.7,30.,42.,.18,7.,.18,COPPER)
	piece(1.7,31.9,42.,1.65,.21,.21,COPPER)
	for side: int in [-1,1]:
		piece(1.7+side*.77,32.6,42.,.2,1.55,.2,COPPER)
	place(-391.,-133.,2.01)

# Staggered pairs of bronze ships' bows and a brazier at the top of each
# orange-red lighthouse. Alternate their axes around the tapering shaft.
func beacon(x: float,z: float) -> void:
	begin(self)
	piece(0,.45,0,12.,.9,12.,"897675")
	piece(0,1.1,0,10.6,.45,10.6,CUT)
	piece(0,3.1,0,7.65,3.8,7.65,"976651")
	piece(0,5.08,0,8.35,.53,8.35,STONE)
	for side: int in [-1,1]:
		piece(side*4.44,2.,0,2.7,1.52,6.9,CUT)
		piece(side*4.21,3.37,0,2.4,2.67,4.8,STONE,2)
		piece(side*4.3,4.28,-1.23,1.77,3.74,2.1,STONE,2)
	band(0,0,5.3,3.5,6.1,3.1,"904334",16)
	band(0,0,6.1,3.,26.7,2.32,"d94f32",20)
	for i in 4:
		var y := 8.6+i*4.95
		for side: int in [-1,1]:
			var angle := i*PI*.5+.35+side*PI*.5
			var out := Vector3(cos(angle),0,sin(angle))
			var base := Vector3.UP*y
			var tip := base+out*(5.68-i*.17)
			beam(base+out*2.-Vector3.UP*.44,tip,.99,"315450")
			beam(base+out*2.3+Vector3.UP*.56,tip+Vector3.UP*.88,.67,COPPER)
			beam(tip,tip+Vector3.UP*1.64,.52,COPPER)
			piece(tip.x,y+1.6,tip.z,.75,.75,.75,"ad8e56",1)
	band(0,0,26.7,2.32,27.6,3.3,"b6412c",16)
	piece(0,27.81,0,6.8,.48,6.8,"873833")
	piece(0,28.27,0,6.2,.46,6.2,"d95437")
	for j in 12:
		var a := j*TAU/12
		piece(cos(a)*2.63,29.,sin(a)*2.63,.18,1.3,.18,DARK)
	band(0,0,29.52,2.74,29.76,2.74,DARK,12)
	band(0,0,28.42,1.47,30.5,1.02,COPPER,12)
	band(0,0,30.5,1.02,31.84,2.16,DARK,16)
	piece(0,31.88,0,4.46,.24,4.46,COPPER,1)
	place(x,z,0.)

# The palace in its red-ochre period. Project the centre and the two ends of
# each elevation, and vary their pediments and attic silhouettes by bay.
func palace() -> void:
	begin(self)
	piece(0.,10.1,-72.5,212.,20.2,145.,PAINT)
	piece(0.,20.8,-72.5,204.,1.2,137.,SLATE)
	palace_front(212.,47)
	place(189.,-190.,-PI/2.)
	begin(self)
	palace_front(145.,33)
	place(261.5,-84.,0.)

func palace_front(length: float,bays: int) -> void:
	var pitch := length/bays
	var end := 11 if bays==47 else 7
	var count := floori((bays-5)*.5)-end
	var sections: Array[int] = [end,count,5,count,end]
	var start := -length*.5
	for index in sections.size():
		var section := sections[index]
		var projection := index%2==0
		var d := 3.8 if projection else .4
		var span := section*pitch
		var x := start+span*.5
		piece(x,10.,d-2.25,span,20.,4.5,PAINT if projection else "ac503f")
		piece(x,.58,d,span,1.16,.5,"835243")
		piece(x,5.47,d,span,.54,.92,TRIM)
		piece(x,18.8,d,span,.72,.92,"77463e")
		piece(x,19.54,d,span,.88,1.56,TRIM)
		piece(x,20.07,d,span,.22,1.72,"f1b18a")
		piece(x,21.32,d,span,.29,.88,TRIM)
		for j in section:
			var u := start+(j+.5)*pitch
			var t := d+.19
			panel(u,1.39,t,2.42,3.5,"7e423c")
			panel(u,1.66,t+.11,1.83,2.92,DARK)
			panel(u,6.76,t,2.9,6.87,TRIM)
			panel(u,7.09,t+.08,2.33,6.25,DARK)
			panel(u,10.7,t+.13,1.93,2.4,"697182")
			panel(u,7.13,t+.19,2.,3.31,"444457")
			panel(u,7.15,t+.25,.13,6.15,TRIM)
			panel(u,14.98,t,2.57,2.98,"e59876")
			panel(u,15.18,t+.1,2.06,2.49,"43445a")
			panel(u,13.56,t,3.45,.42,"eaa27f")
			if j%2==0:
				triangle(u,13.97,t,3.6,.79,TRIM)
				triangle(u,13.97,t+.1,2.34,.5,"914737")
			else:
				panel(u,13.95,t,2.64,.47,TRIM)
			var col := u-pitch*.5
			piece(col,12.14,d+.28,.62,12.7,.78,TRIM)
			panel(col,17.73,d+.8,1.18,.81,"f4bb91")
			panel(col,5.71,d+.8,1.11,1.09,"e8a77c")
			piece(col,20.82,d,1.2,1.42,1.2,TRIM)
			if projection or j%2==0:
				band(col,d,21.48,.37,22.69,.67,CUT,6)
				band(col,d,22.69,.67,23.51,.19,STONE,6)
			if j%3==0:
				piece(u,22.,d-5.8,1.71,2.67,1.7,"a65543")
				piece(u,23.38,d-5.8,1.98,.39,1.96,SLATE)
		if projection:
			piece(x,21.41,d,9.,2.5,1.4,PAINT)
			triangle(x,22.61,d+.75,11.,2.22,TRIM)
			triangle(x,22.61,d+.84,7.6,1.53,PAINT)
			piece(x,22.51,d+.96,2.86,3.2,1.,CUT,2)
		start+=span

func admiralty() -> void:
	begin(self)
	# Long ochre wings with projecting white porticoes.
	piece(0.,7.75,-17.,332.,15.5,34.,SAND)
	piece(0.,1.18,0.,332.,2.36,.6,CUT)
	piece(0.,6.38,0.,332.,.53,.92,LIME)
	piece(0.,15.18,0.,332.,.94,1.28,LIME)
	piece(0.,16.22,-16.,332.,1.18,33.,SLATE)
	for side: int in [-1,1]:
		for i in 32:
			var x := (i+4)*4.7*side
			panel(x,2.42,.19,2.7,3.54,DARK)
			panel(x,7.17,.19,2.9,6.55,LIME)
			panel(x,7.53,.32,2.24,5.82,"51505c")
		for col: float in [65.,151.]:
			var x := col*side
			piece(x,4.,1.83,26.,8.,5.3,SAND)
			piece(x,8.21,1.83,26.4,.51,5.6,LIME)
			for i in 6:
				doric(x+(i-2.5)*4.32,3.1,8.42,9.,.88)
			pediment(x,17.4,4.,27.,4.3)
	# Gate, flanked by reliefs, below the tower and gilt lantern.
	piece(0.,11.,-12.,34.,22.,34.,SAND)
	piece(0.,22.2,-12.,36.,.89,36.,LIME)
	panel(0.,0.,5.3,11.,10.,STONE)
	panel(0.,0.,5.5,9.5,9.,DARK)
	piece(0.,8.88,5.38,11.,11.,.12,STONE,2)
	piece(0.,8.88,5.53,9.5,9.5,.1,DARK,2)
	for side: int in [-1,1]:
		piece(side*10.,7.,5.1,4.5,6.,1.22,LIME)
	piece(0.,28.53,-12.,16.,12.,16.,"b39c82")
	for side: int in [-1,1]:
		for j in 6:
			doric((j-2.5)*4.07,-12.+side*10.2,22.6,12.4,.81)
		for j in 4:
			doric(side*10.2,-12.+(j-1.5)*4.07,22.6,12.4,.81)
	piece(0.,35.32,-12.,24.,1.02,24.,LIME)
	piece(0.,37.38,-12.,21.,3.17,21.,SAND)
	piece(0.,39.12,-12.,22.,.68,22.,LIME)
	band(0.,-12.,39.48,10.76,43.6,6.88,GOLD,16)
	piece(0.,45.49,-12.,12.8,4.,12.8,GOLD,1)
	for side: int in [-1,1]:
		piece(0.,45.5,-12.+6.46*side,3.38,3.38,.34,DARK,2)
		piece(side*6.46,45.5,-12.,.34,3.38,3.38,DARK,2)
	band(0.,-12.,47.5,7.5,50.,2.16,GOLD,16)
	band(0.,-12.,50.,2.15,69.,.19,"ffce56",16)
	piece(0.,69.15,-12.,1.7,1.7,1.7,GOLD,2)
	beam(Vector3(0,69.,-12),Vector3(0,72.,-12),.23,GOLD)
	piece(0.,71.82,-12.,3.6,.66,.48,GOLD)
	triangle(0.,72.,-11.98,2.72,1.56,GOLD)
	place(378.,212.,-PI/2.)
