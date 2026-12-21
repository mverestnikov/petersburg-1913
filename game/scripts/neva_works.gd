extends "res://district/geometry.gd"

# A study of the Palace Bridge works, not a reconstruction of a dated
# construction phase. X runs across the Neva. The separate footway is on +Z.
const IRON := "394953"
const STEEL := "586f74"
const CAP := "899995"
const OXIDE := "9d503a"
const PINE := "bd8c57"
const OAK := "8e603d"
const TAR := "4b3935"
const LINE := "3e373a"
const GRANITE := ["ac8c7d","b29281","a18275","b39989","af9083"]

func build() -> void:
	begin(self)
	for side: int in [-1,1]:
		pier(side*30.,3.55)
		pier(side*78.,3.1)
		abutment(side)
		shore_ribs(side)
		falsework(side,5 if side>0 else 3)
	# The centre is still open water. Each timber derrick rests on a
	# capstone or on a temporary bent directly over a line of piles.
	derrick(Vector3(-30,3.55,7),Vector3(14,11,5),11.7)
	derrick(Vector3(30,3.55,-4),Vector3(-10,9,-2),5.0)
	derrick(Vector3(58,7.55,7),Vector3(-11,11,3),7.4)
	barges()
	finish()

# Lower and upper profiles run clockwise viewed from below. Godot's front
# faces are clockwise, so put the upper edge first when looking from outside.
func skin(low: PackedVector3Array,high: PackedVector3Array,tint: String,cap: bool=false) -> void:
	brush.set_color(Color(tint))
	for i in low.size():
		var j := (i+1)%low.size()
		brush.set_normal((low[j]-low[i]).cross(high[i]-low[i]).normalized())
		for p: Vector3 in [low[i],high[i],low[j],low[j],high[i],high[j]]:
			brush.add_vertex(p)
	if cap:
		brush.set_normal(Vector3.UP)
		var center := (high[0]+high[high.size()/2])*.5
		for i in high.size():
			brush.add_vertex(center)
			brush.add_vertex(high[(i+1)%high.size()])
			brush.add_vertex(high[i])

func pier_ring(x: float,h: float,radius: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for end: int in [1,-1]:
		for i in 11:
			var a := PI*(i*.1-.5)
			ring.append(Vector3(x+end*radius*sin(a),h,end*(10.3+radius*cos(a))))
	return ring

func pier(x: float,h: float) -> void:
	# Splayed footing, dark water stain, recessed joints and a projecting
	# coping. An unbroken inner shell keeps sky out of the joints.
	var radius := 3.1 if absf(x)<40. else 2.45
	skin(pier_ring(x,-.45,radius+.48),pier_ring(x,.46,radius+.38),"635557")
	skin(pier_ring(x,.46,radius+.38),pier_ring(x,.65,radius+.24),"88716a",true)
	skin(pier_ring(x,.65,radius-.03),pier_ring(x,h-.25,radius-.12),"685656")
	var step := (h-.90)/6.
	for i in 6:
		var y := .65+step*i
		var r := radius+.17-.04*i
		skin(pier_ring(x,y,r),pier_ring(x,y+step-.02,r-.02),GRANITE[i%5])
	skin(pier_ring(x,h-.25,radius+.1),pier_ring(x,h,radius+.1),"d3b8a0",true)
	for z: float in [-9.5,-4.75,0.,4.75,9.5]:
		piece(x,h+.11,z,2.4,.22,1.1,IRON)
		piece(x,h+.39,z,1.62,.35,.84,STEEL)

func abutment(side: int) -> void:
	piece(side*124.,1.4,0,9.,3.6,21.6,"907971")
	piece(side*124.,3.28,0,9.,.24,22.,"d4b8a3")
	for i in 7:
		piece(side*124.,i*.4+.39,0.,9.1,.38,21.74,GRANITE[i%5])
	# Bundles of spare flanges and temporary end stops.
	for z: int in [-9,9]:
		for i in 3:
			piece(side*124.,3.58+i*.32,z,6.,.27,1.6,STEEL if i==0 else OXIDE)
		piece(side*121.,4.,z,1.,1.2,2.,OAK)

func rib(side: int,t: float,z: float) -> Vector3:
	# Curved lower chord between the shoulder pier and the abutment.
	return Vector3(side*lerpf(78.,120.,t),lerpf(3.83,1.53,t)+6.5*t*(1.-t),z)

func shore_ribs(side: int) -> void:
	# The two banks are at different stages. One has cross ties and some
	# decking, the other only a few ribs and shop-primed stringers.
	var east := side>0
	for z: float in [-9.5,-4.75,0.,4.75,9.5]:
		if not east and z in [-9.5,0.]: continue
		var outer := absf(z)>9.
		var steel := STEEL if east else OXIDE
		for i in 12:
			var a := rib(side,i/12.,z)
			var b := rib(side,(i+1)/12.,z)
			var top := Vector3(a.x,6.8-.25*i,z)
			var next := Vector3(b.x,top.y-.25,z)
			beam(a,b,.58,steel)
			beam(top,next,.33,IRON)
			beam(a,top,.26,steel)
			if outer:
				beam(a+Vector3.UP*.3,b+Vector3.UP*.3,.16,CAP)
				beam(a,next,.15,steel)
				piece(a.x,a.y,z,.86,.81,.65,IRON)
				piece(a.x,a.y,z,.63,.61,.7,steel)
				piece(top.x,top.y,z,.71,.46,.54,CAP)
		piece(side*78.,5.42,z,.43,2.83,.56,IRON)
		piece(side*120.,2.63,z,.58,2.42,.58,steel)
	for i in range(0,13,1 if east else 3):
		piece(side*(78.+3.5*i),6.95-i*.25,0.,.32,.37,20.5,STEEL)
		if east and i>6:
			piece(side*(78.+3.5*i-1.75),7.34-i*.25,0.,3.5,.18,18.,OAK,0,atan(.25/3.5))

func falsework(side: int,bays: int) -> void:
	# Trestles are 5 m apart. Diagonal sway bracing, tide marks and
	# metal collars remain visible from a walk along the staging.
	for i in bays+1:
		var x := side*(78.-5.*i)
		var y := 6.8+i*.10
		if i>0:
			for z: int in [-9,-3,3,9]:
				piece(x,y*.5,z,.38,y,.38,OAK)
				piece(x,.21,z,.42,1.12,.42,TAR)
				piece(x,y-.68,z,.44,.27,.44,IRON)
			for z: int in [-9,-3,3]:
				beam(Vector3(x,.66,z),Vector3(x,y-.4,z+6),.21,PINE)
				beam(Vector3(x,.66,z+6),Vector3(x,y-.4,z),.21,OAK)
		piece(x,y-.27,0.,.51,.34,21.,TAR)
		piece(x,y+.05,0.,.54,.34,20.4,STEEL)
		if i==bays: break
		for z: float in [-9.2,9.2]:
			var foot := .92 if i>0 else 3.3
			beam(Vector3(x,foot,z),Vector3(x-5.*side,y-.34,z),.22,PINE)
			beam(Vector3(x,y-.34,z),Vector3(x-5.*side,.92,z),.22,OAK)
			piece(x-2.5*side,3.4,z,5.25,.25,.3,OAK)
			piece(x-2.5*side,y+.22,z,5.02,.37,.45,OXIDE)
			piece(x-2.5*side,y-.37,z,5.02,.22,.35,PINE)
		# Narrow work galleries leave the central span uncovered.
		for z: int in [-7,7]:
			piece(x-2.5*side,y+.28,z,5.,.16,4.2,"c69969")
			piece(x,y+.83,z*1.34,.12,1.17,.12,OAK)
			piece(x-2.5*side,y+1.35,z*1.34,5.1,.1,.1,PINE)
		if i==1 or i==bays-1:
			ladder(x,y)
	if side>0:
		# Short length of temporary narrow-gauge track for heavy loads.
		for i in 14:
			piece(78-i,.0+7.13+i*.02,0.,.26,.17,3.3,OAK)
		for z: int in [-1,1]:
			beam(Vector3(79,7.24,z),Vector3(64.5,7.53,z),.14,CAP)

func ladder(x: float,y: float) -> void:
	for d: float in [-.42,.42]:
		beam(Vector3(x+d,.14,11.44),Vector3(x+d,y+.84,9.62),.1,PINE)
	for i in 18:
		var p := Vector3(x,.14,11.44).lerp(Vector3(x,y+.84,9.62),(i+.5)/18.)
		piece(p.x,p.y,p.z,.87,.082,.1,OAK)

func derrick(p: Vector3,reach: Vector3,drop: float) -> void:
	# A king post held by two backstays, a built-up wooden jib, a small
	# steam winch and a two-point sling. All dimensions in metres.
	var heel := p+Vector3.UP*1.05
	var head := p+Vector3.UP*14.5
	var tip := heel+reach
	var side := signf(reach.x)
	piece(p.x,p.y+.13,p.z,5.35,.35,5.,OAK)
	piece(p.x,p.y+.51,p.z,2.8,.53,2.,IRON)
	beam(p,head,.51,PINE)
	for i in 5:
		piece(p.x,p.y+1+i*3.1,p.z,.61,.27,.61,IRON)
	for s: int in [-1,1]:
		var anchor := p+Vector3(-2.*side,.27,2.*s)
		beam(anchor,head,.095,LINE)
		beam(anchor,p+Vector3.UP*4.,.23,OAK)
		beam(heel+Vector3(0,0,.49*s),tip+Vector3(0,0,.19*s),.27,PINE)
		beam(head+Vector3(0,0,.19*s),tip+Vector3(0,0,.19*s),.07,IRON)
		beam(heel+Vector3(0,0,.42*s),head+Vector3(0,0,.18*s),.056,LINE)
	for i in 8:
		var t := i/8.
		var a := heel.lerp(tip,t)
		var b := heel.lerp(tip,t+.125)
		beam(a+Vector3(0,0,.43),b-Vector3(0,0,.43),.12,OAK)
		piece(a.x,a.y,a.z,.24,.31,1.06-t*.52,IRON if i%2==0 else OAK)
	# Sheaves and blackened iron end plates.
	for point: Vector3 in [head,tip]:
		piece(point.x,point.y,point.z,.84,.65,.84,IRON,1,PI/2.,Vector3.RIGHT)
		piece(point.x,point.y,point.z,.39,.69,.39,"c39154",1,PI/2.,Vector3.RIGHT)
	var hook := tip-Vector3.UP*drop
	for s: int in [-1,1]:
		beam(tip+Vector3(.26*s,0,0),hook+Vector3(.1*s,0,0),.045,LINE)
	piece(hook.x,hook.y,hook.z,.34,.51,.28,IRON)
	for d: int in [-2,2]:
		beam(hook,hook+Vector3(d,-1.7,0),.048,LINE)
		piece(hook.x+d,hook.y-1.8,hook.z,.1,.64,.73,IRON)
	piece(hook.x,hook.y-1.82,hook.z,6.6,.46,.59,OXIDE)
	piece(hook.x,hook.y-1.55,hook.z,6.6,.09,.67,"cd8661")
	piece(p.x-1.5*side,p.y+1.,p.z,1.44,1.32,1.4,STEEL)
	piece(p.x-1.48*side,p.y+2.35,p.z,.36,1.84,.36,IRON,1)
	piece(p.x-1.48*side,p.y+3.26,p.z,.49,.21,.49,TAR,1)

func hull(x: float,z: float,y: float,length: float,w: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for s: int in [1,-1]:
		points.append(Vector3(x-s*length*.79,y,z+w*s))
		points.append(Vector3(x+s*length*.79,y,z+w*s))
		points.append(Vector3(x+s*length,y,z+s*w*.56))
		points.append(Vector3(x+s*length,y,z-s*w*.56))
	return points

func lighter(x: float,z: float,load: int) -> void:
	var boot := hull(x,z,.29,10.87,2.34)
	var belt := hull(x,z,1.,11.,2.51)
	var rail := hull(x,z,1.14,11.,2.54)
	skin(hull(x,z,-.4,10.42,2.2),boot,"873f37")
	skin(boot,belt,"393d46")
	skin(belt,rail,"b58b61",true)
	for i in range(-9,10,3):
		piece(x+i,1.19,z,.12,.1,4.08,OAK)
	for s: int in [1,-1]:
		for n: int in [-1,1]:
			piece(x+9.1*s,1.35,z+1.51*n,.31,.52,.31,IRON)
			piece(x+9.1*s,1.6,z+1.51*n,.44,.09,.44,TAR)
		for i in range(-8,9,2):
			piece(x+i,.73,z+2.49*s,.16,.94,.18,TAR)
	if load==0:
		for i in 5:
			piece(x,1.36+i*.26,z,12.-.38*i,.24,3.7-.16*i,PINE if i%2==0 else OAK)
		for d: int in [-4,0,4]:
			piece(x+d,1.89,z,.17,1.36,3.8,IRON)
	else:
		for i in 8:
			piece(x-7.+(i%4)*2.96,1.73,z+(.88 if i<4 else -.88),2.82,.98,1.68,GRANITE[i%5])
		piece(x+6.6,2.11,z,3.24,1.94,3.33,"805240")
		piece(x+6.6,3.17,z,3.59,.23,3.71,STEEL)
		piece(x+6.6,2.3,z+1.68,2.59,.75,.1,"d4b28b")
		for i in 3:
			piece(x+5.8+i*.81,2.3,z+1.76,.66,.57,.07,"414758")
		piece(x+7.7,3.97,z-.4,.22,1.5,.22,TAR,1)

func barges() -> void:
	lighter(-14.,12.34,0)
	lighter(49.,14.,1)
	lighter(-101.,13.61,1)
	for s: int in [-1,1]:
		beam(Vector3(-14.+9.1*s,1.54,10.83),Vector3(-29.,2.02,12.95),.062,LINE)
		beam(Vector3(49.+9.1*s,1.54,12.49),Vector3(58.+5.*s,2.,9.),.062,LINE)
		beam(Vector3(-101.+9.1*s,1.54,12.1),Vector3(-104.+9.*s,1.6,9.),.07,LINE)
		piece(-104.+9.*s,1.27,9.,.42,3.22,.42,TAR)
