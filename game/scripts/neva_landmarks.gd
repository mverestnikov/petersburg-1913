extends "res://district/geometry.gd"

# Scenic elevations for the view from the water. Each has a local +Z front,
# X along the cornice and Y measured from the pavement.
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

# Origins and bearings measured in city/route.osm.gz with the same X-east,
# Z-south projection as the central district. The walk reaches the western
# elevation of the palace and passes close to the Admiralty's eastern wing.
func build_route() -> void:
	ball.radial_segments = 8
	ball.rings = 3
	exchange(frame(-1081.79,-1029.01,2.109)) # 3084726
	beacon(frame(-953.69,-986.38,.539)) # 3084697
	beacon(frame(-1057.90,-1160.92,.539)) # 19710429
	winter_palace(frame(-564.12,-689.83,.631)) # 69424
	var admiral := frame(-902.55,-417.82,.652) # 2612859
	admiralty(admiral.translated_local(Vector3(0,0,78.)).scaled_local(Vector3(1.21,1.,.51)))
	for side: int in [-1,1]:
		wing(admiral,side)
	alexander(frame(-456.41,-534.03,.638)) # 2000648

func frame(x: float,z: float,yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw),Vector3(x,0.,z))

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

func exchange(site: Transform3D) -> void:
	begin(self)
	# Grey granite stylobate, deep colonnade, high central hall and gable.
	# The footprint includes four projecting staircases. Keep the
	# individual granite risers below 20 cm where the walk begins.
	piece(0.,2.16,0.,70.8,4.32,95.3,"967a6b")
	piece(0.,4.39,0.,71.,.31,95.5,"b49a86")
	for i in 24:
		var h := (i+.5)*.188
		var stone_face := "b7a08e" if i%2==0 else "a88f7e"
		for side: int in [-1,1]:
			piece(0.,h,side*(51.12-i*.14),57.6,.188,6.94-i*.28,stone_face)
			piece(side*(38.84-i*.14),h,0.,6.88-i*.28,.188,66.6,stone_face)
	piece(0.,4.59,0.,61.,.18,89.,STONE)
	piece(0,4.52,0,50.7,.45,85.8,STONE)
	piece(0,11.4,0,35.,13.4,68.,"c1a17f")
	for i in 7:
		var x := (i-3)*4.7
		panel(x,4.72,34.1,3.8,10.,CUT)
		panel(x,4.72,34.3,3.15,9.3,DARK)
		panel(x,12.3,34.4,3.15,.22,STONE)
		for u: float in [-.84,.0,.84]:
			panel(x+u,4.73,34.44,.09,9.3,CUT)
		for q in 7:
			panel(x,5.72+q*1.08,34.47,3.15,.085,CUT)
	for signum: int in [-1,1]:
		for i in 10:
			doric((i-4.5)*5.05,40.5*signum,4.72,13.2,1.15)
		for j in range(1,13):
			var z := (j-6.5)*81./13.
			doric(signum*22.725,z,4.72,13.2,1.15)
			piece(17.5*signum,10.7,z,.3,7.9,3.6,DARK)
			piece(17.69*signum,10.7,z,.14,7.9,.13,CUT)
			for v in 4:
				piece(17.69*signum,7.91+v*1.61,z,.14,.12,3.6,CUT)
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
		piece(side*3.47,26.9,42.,5.42,1.52,2.1,COPPER,2)
		piece(side*2.35,27.8,42.,1.62,2.25,1.54,COPPER,2,.56*side)
		piece(side*2.96,28.76,42.,1.47,.73,.77,COPPER,2,.18*side)
		beam(Vector3(.38*side,29.,42.),Vector3(2.*side,27.51,42.1),.43,COPPER)
	piece(0.,28.,42.,1.5,3.6,1.6,COPPER)
	piece(0.,30.,42.,1.1,1.4,1.1,COPPER,2)
	piece(1.7,30.,42.,.18,7.,.18,COPPER)
	piece(1.7,31.9,42.,1.65,.21,.21,COPPER)
	for side: int in [-1,1]:
		piece(1.7+side*.77,32.6,42.,.2,1.55,.2,COPPER)
	finish().transform = site

# Staggered pairs of bronze ships' bows and a brazier at the top of each
# orange-red lighthouse. Alternate their axes around the tapering shaft.
func beacon(site: Transform3D) -> void:
	begin(self)
	# Granite platform and paving against the mapped monument edge.
	for i in 4:
		piece(0.,.109+i*.218,0.,17.65-i*1.4,.218,17.72-i*1.4,"a48b79")
	for side: int in [-1,1]:
		piece(0.,.2,side*9.34,10.8,.4,2.0,"9a8175")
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
	finish().transform = site

# The palace in its red-ochre period. Project the centre and the two ends of
# each elevation, and vary their pediments and attic silhouettes by bay.
func winter_palace(site: Transform3D) -> void:
	begin(self)
	piece(0.,10.,-2.7,177.6,20.,164.4,PAINT)
	piece(0.,20.51,-2.7,172.,1.02,161.,SLATE)
	for z: float in [-69.,61.]:
		piece(-98.,9.9,z,21.,19.8,40.,PAINT)
		piece(-98.,20.1,z,21.,.59,40.,SLATE)
	finish().transform = site
	# Square and river fronts, then the recessed bays facing the passage.
	begin(self)
	palace_front(210.,47)
	finish().transform = site.translated_local(Vector3(0,0,79.7))
	begin(self)
	palace_front(218.,47)
	finish().transform = site * frame(0.,-85.,PI)
	begin(self)
	palace_front(172.,39,true)
	finish().transform = site * frame(-89.,-4.,-PI/2.)

func palace_front(length: float,bays: int,west: bool=false) -> void:
	var pitch := length/bays
	var end := 9 if west else 11
	var count := floori((bays-5)*.5)-end
	var sections: Array[int] = [end,count,5,count,end]
	var start := -length*.5
	for index in sections.size():
		var section := sections[index]
		var projection := index%2==0
		var d := 3.8 if projection else .4
		if west and (index==0 or index==4): d = 21.6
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

func admiralty(site: Transform3D) -> void:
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
	finish().transform = site

# The portico facing the Palace Passage projects only six metres beyond
# the general wall line. Return the wings towards the Neva at both ends.
func wing(site: Transform3D,side: int) -> void:
	begin(self)
	piece(0.,7.75,-19.,159.,15.5,37.8,SAND)
	piece(0.,.94,0.,159.,1.88,.5,CUT)
	piece(0.,6.64,0.,159.,.62,.76,LIME)
	piece(0.,14.63,0.,159.,.4,.52,STONE)
	piece(0.,15.33,0.,159.,.79,.94,LIME)
	piece(0.,16.12,-18.,158.,.93,34.,SLATE)
	for i in 34:
		var x := (i-16.5)*4.59
		if absf(x)<19.: continue
		panel(x,2.18,.19,2.7,3.54,STONE)
		panel(x,2.31,.24,2.27,3.19,DARK)
		panel(x,3.97,.29,2.25,.13,CUT)
		panel(x,7.17,.19,2.9,6.55,LIME)
		panel(x,7.53,.32,2.24,5.82,"51505c")
		panel(x,7.56,.36,.15,5.8,STONE)
		panel(x,11.67,.37,2.26,.15,STONE)
		piece(x,7.15,.42,3.07,.27,.54,LIME)
		piece(x,13.8,.29,3.45,.29,.85,STONE)
	piece(0.,7.75,1.1,37.4,15.5,2.66,SAND)
	piece(0.,3.96,2.81,37.6,7.92,4.02,SAND)
	piece(0.,8.15,3.08,38.,.46,4.52,LIME)
	for i in 12:
		panel(0.,.75+i*.58,4.845,37.6,.037,"af8657")
	for i in 7:
		var u := (i-3)*4.6
		arcade(u,i==3)
		panel(u,8.52,2.48,2.78,5.97,DARK)
		panel(u,8.52,2.51,.1,5.97,STONE)
		panel(u,12.53,2.52,2.78,.11,STONE)
	for i in 8:
		doric((i-3.5)*4.6,4.31,8.38,8.61,.91)
	pediment(0.,17.1,4.84,38.2,5.8)
	piece(0.,16.3,1.78,37.9,1.35,5.6,SAND)
	finish().transform = site * frame(side*201.,-3.4,side*PI*.5)

	# Small river pavilion on the quay.
	begin(self)
	piece(0.,9.,-10.,56.,18.,20.,SAND)
	piece(0.,1.43,0.,56.,2.86,.68,CUT)
	piece(0.,17.95,0.,56.,.68,.74,LIME)
	for i in 12:
		var x := (i-5.5)*4.56
		panel(x,4.5,.4,2.75,9.52,LIME)
		panel(x,4.7,.45,2.15,8.95,DARK)
	for i in 6:
		doric((i-2.5)*4.5,2.4,3.,14.78,1.04)
	pediment(0.,18.,2.82,27.,4.5)
	band(0.,-10.,17.9,11.,19.6,11.,LIME,16)
	piece(0.,19.48,-10.,21.,12.,21.,SLATE,2)
	piece(0.,25.94,-10.,2.7,2.3,2.7,GOLD,1)
	band(0.,-10.,27.04,1.48,30.1,.05,GOLD,8)
	finish().transform = site * frame(side*175.,-82.,PI)

	# Return the cornices and window bays along the narrow pavement.
	begin(self)
	piece(0.,1.43,0.,20.,2.86,.68,CUT)
	piece(0.,3.12,0.,20.,.52,.83,STONE)
	piece(0.,15.,0.,20.,.37,.64,STONE)
	piece(0.,17.95,0.,20.,.68,.74,LIME)
	for i in 4:
		var x := (i-1.5)*4.56
		panel(x,4.5,.04,2.75,9.52,LIME)
		panel(x,4.7,.09,2.15,8.95,DARK)
		panel(x,4.7,.13,.11,8.95,STONE)
		for j in 4:
			panel(x,6.45+j*1.78,.14,2.15,.095,STONE)
		piece(x,4.54,.18,2.98,.37,.69,LIME)
		piece(x,14.,.18,3.19,.32,.71,STONE)
		piece(x,1.53,.32,1.95,1.37,.1,DARK)
	finish().transform = site * frame(side*203.,-72.,side*PI*.5)

# Fanlights, iron transoms and dressed voussoirs on the side closest
# to the player. These shallow openings in the wall are not passages.
func arcade(x: float,gate: bool) -> void:
	var glass := "465565"
	var iron := "303341"
	panel(x,.09,4.86,3.12,5.32,STONE)
	panel(x,.1,4.89,2.86,5.31,DARK)
	piece(x,5.41,4.93,2.84,2.84,.11,DARK,2)
	piece(x,5.41,4.99,2.49,2.49,.12,glass,2)
	for j in 12:
		var angle := (j+.5)*PI/12.
		piece(x+1.53*cos(angle),5.41+1.53*sin(angle),4.96,.29,.41,.35,STONE,0,-angle)
		if j%2==0:
			var a := (j+1)*PI/12.
			beam(Vector3(x,5.41,5.07),Vector3(x+1.26*cos(a),5.41+1.26*sin(a),5.07),.066,iron)
	piece(x,7.04,5.05,.41,.64,.41,LIME)
	for dir: int in [-1,1]:
		piece(x+dir*1.55,2.74,4.95,.25,5.42,.34,STONE)
		piece(x+dir*1.55,5.42,4.95,.55,.24,.52,LIME)
		piece(x+dir*1.54,.48,4.95,.45,.95,.45,CUT)
	panel(x,.34,5.064,2.52,5.07,glass)
	piece(x,5.4,5.08,2.76,.18,.16,iron)
	panel(x,.31,5.09,.11,5.16,iron)
	for i in 5:
		panel(x,.44+.96*i,5.12,2.62,.08,iron)
	if gate:
		piece(x,1.81,5.19,2.63,3.49,.14,"493437")
		for dir: int in [-1,1]:
			for y: float in [1.01,2.65]:
				panel(x+dir*.64,y-.74,5.27,1.09,1.47,"926047")
				panel(x+dir*.64,y-.66,5.28,.97,1.31,"614132")
			piece(x+dir*.18,1.47,5.38,.066,.74,.15,GOLD)
	else:
		for dir: int in [-1,1]:
			panel(x+dir*.64,.35,5.13,.052,5.05,iron)
		piece(x,.53,5.18,2.77,.99,.19,STONE)
		piece(x,1.04,5.18,2.95,.14,.33,LIME)

# Distant bronze angel and cross above the granite monolith.
func alexander(site: Transform3D) -> void:
	begin(self)
	for i in 4:
		piece(0.,.21+.42*i,0.,10.-i*.79,.42,10.-i*.79,"9c8276")
	piece(0.,5.14,0.,6.93,6.95,6.93,"85534a")
	piece(0.,5.,0.,7.16,4.65,7.16,COPPER)
	piece(0.,8.89,0.,7.89,.63,7.89,CUT)
	band(0.,0.,9.2,3.1,10.8,2.06,COPPER,20)
	band(0.,0.,10.8,1.83,36.4,1.57,"aa604b",24)
	band(0.,0.,36.4,1.58,37.7,2.4,COPPER,20)
	piece(0.,38.,0.,5.,.66,5.,COPPER)
	band(0.,0.,38.3,1.75,41.55,1.56,STONE,16)
	piece(0.,41.9,0.,2.62,1.61,2.62,COPPER,2)
	band(0.,0.,42.,1.02,45.22,.54,COPPER,10)
	piece(0.,45.59,0.,.79,.92,.79,COPPER,2)
	for side: int in [-1,1]:
		beam(Vector3(side*.5,43.8,0.),Vector3(side*1.5,46.,-.25),.56,COPPER)
	beam(Vector3(.71,42.6,.69),Vector3(1.74,47.48,.69),.23,COPPER)
	beam(Vector3(.72,46.6,.69),Vector3(2.26,46.24,.69),.22,COPPER)
	finish().transform = site
