extends "res://lamps.gd"

# Local +Z faces the street. Nominal bay 3.4 m, floor 3.8 m.
const CREAM := "e7e1d2"
const BRONZE := "33545a"
const SHADE := "96796c"
const OXIDE := "496d70"
const NAMES := ["Классицизм","Эклектика","Модерн","Неоклассицизм","Торговый дом","Угловой доходный дом"]
const PALETTE := ["e3c681","b67f68","819f96","e5d9be","c6a063","c89b98"]
var origin := Transform3D.IDENTITY
var pane_transform := Transform3D.IDENTITY
var passages: Array = []
var ornamented := false
var relief := preload("res://relief.gd").new()

func blocked(x: float, half: float) -> bool:
	for gap: Vector2 in passages:
		if x+half>gap.x and x-half<gap.y:
			return true
	return false

# Keep both returns, including between two gates in a single bay.
func exposed(left: float,right: float) -> Array[Vector2]:
	var spans: Array[Vector2] = [Vector2(left,right)]
	for gap: Vector2 in passages:
		var free: Array[Vector2] = []
		for span: Vector2 in spans:
			if span.x<gap.x: free.append(Vector2(span.x,minf(gap.x,span.y)))
			if span.y>gap.y: free.append(Vector2(maxf(gap.y,span.x),span.y))
		spans=free
	return spans

var groups: Dictionary = {}
var surface := ShaderMaterial.new()

func _init() -> void:
	surface.shader = preload("res://modules.gdshader")
	surface.set_shader_parameter("masonry",preload("res://masonry.png"))
	surface.set_shader_parameter("atlas",preload("res://openings.png"))

func put(kind: String,x: float,y: float,z: float=0.0,sx: float=1.0,sy: float=1.0,angle: float=0.0) -> void:
	if not passages.is_empty() and y<4.3 and kind not in ["cornice","frieze","pediment","crown","stack","sky"]:
		var extent := 1.7*sx
		if kind in ["order","pilaster"]: extent=.46*sx
		if kind=="corner": extent=2.2
		if kind=="drainpipe": extent=.15
		if kind=="pier": extent=sx*.5
		if blocked(x,extent) or (kind=="belt" and y<4.47):
			return
	relief.place(kind,x,y,sx,sy)
	if not groups.has(kind):
		groups[kind]=[]
	groups[kind].append(origin*Transform3D(Basis(Vector3.UP,angle)*Basis.from_scale(Vector3(sx,sy,1)),Vector3(x,y,z)))

# Group static glass across styles. No separate submission per pane type.
const PANELS := ["french","plain","crest","round","tall","twin","attic","entrance","portal","display","tea","book","bread","chemist","flowers","clock","fabric","coffee"]
func flush() -> void:
	var glazing: Dictionary = {}
	for kind: String in groups:
		for detail: bool in [false,true]:
			begin(self)
			brush.set_uv(Vector2.ZERO)
			if not make(kind,detail):
				continue
			brush.index()
			var model := brush.commit()
			relief.model(kind,model.get_aabb())
			model.surface_set_material(0,surface)
			if not detail and kind in PANELS:
				for tr: Transform3D in groups[kind]:
					var tile := Vector2i(floori(tr.origin.x/96.),floori(tr.origin.z/96.))
					if not glazing.has(tile):
						var panes := SurfaceTool.new()
						panes.begin(Mesh.PRIMITIVE_TRIANGLES)
						panes.set_material(surface)
						glazing[tile]=panes
					glazing[tile].append_from(model,0,tr)
				continue
			var tiles: Dictionary = {}
			for tr: Transform3D in groups[kind]:
				var cell := 48. if detail else 88.
				var key := Vector2i(floori(tr.origin.x/cell),floori(tr.origin.z/cell))
				if not tiles.has(key):
					tiles[key]=[]
				tiles[key].append(tr)
			for key: Vector2i in tiles:
				var transforms: Array = tiles[key]
				var batch := MultiMesh.new()
				batch.transform_format=MultiMesh.TRANSFORM_3D
				batch.mesh=model
				batch.instance_count=transforms.size()
				for i in transforms.size():
					batch.set_instance_transform(i,transforms[i])
				var node := MultiMeshInstance3D.new()
				node.multimesh=batch
				if detail:
					node.visibility_range_end=70
				elif kind in ["stack","sky","pilaster","order","shade","claret","moss","pier","stringcourse","base","stone","frieze","belt"]:
					node.visibility_range_end=145
				if detail or kind not in ["lantern","corner","shade","moss","claret","pediment","crown"]:
					node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(node)
	for tile: Vector2i in glazing:
		var windows := MeshInstance3D.new()
		windows.mesh=glazing[tile].commit()
		windows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(windows)
	groups.clear()

func pane_vertex(p: Vector3,u: float,v: float,tile: int) -> void:
	brush.set_normal(pane_transform.basis.z)
	brush.set_color(Color(1,1,1,.5))
	brush.set_uv((Vector2(tile%4,tile/4)+Vector2(.006+.988*u,.006+.988*v))*Vector2(.25,1./6.))
	brush.add_vertex(pane_transform*p)

# Glass fills a fan with the same elliptical head as the stone archivolt.
func glass(tile: int,w: float,base: float,h: float,rise: float,z: float=0.055) -> void:
	var points := PackedVector2Array([Vector2(-w*.5,0),Vector2(-w*.5,h-rise)])
	if rise>0:
		for j in range(1,10):
			var a := PI*j/10.
			points.append(Vector2(-w*.5*cos(a),h-rise+rise*sin(a)))
	points.append(Vector2(w*.5,h-rise))
	points.append(Vector2(w*.5,0))
	for j in range(1,points.size()-1):
		for index: int in [0,j,j+1]:
			var p := points[index]
			pane_vertex(Vector3(p.x,base+p.y,z),.5+p.x/w,1.-p.y/h,tile)

func arc(w: float,base: float,rise: float,depth: float,margin: float,color: String) -> void:
	for i in 8:
		var a: float = PI*i/8
		var b: float = PI*(i+1)/8
		var p := Vector3((w*.5+margin*.5)*cos(a),base+(rise+margin*.5)*sin(a),depth)
		var q := Vector3((w*.5+margin*.5)*cos(b),base+(rise+margin*.5)*sin(b),depth)
		# Two strips for the moulding and its inner reveal. No hidden end caps.
		var r := Vector3(cos(a),sin(a),0)*margin*.54
		var t := Vector3(cos(b),sin(b),0)*margin*.54
		var lip := Vector3.BACK*margin*.5
		brush.set_color(Color(color))
		brush.set_normal(Vector3.BACK)
		for v: Vector3 in [p-r,p+r,q+t,p-r,q+t,q-t]:
			brush.add_vertex(v+lip)
		brush.set_normal(-(r+t).normalized())
		for v: Vector3 in [p-r+lip,q-t+lip,q-t-lip,p-r+lip,q-t-lip,p-r-lip]:
			brush.add_vertex(v)

func opening(tile: int,w: float,y: float,h: float,rise: float,trim: String,detail: bool) -> void:
	if not detail:
		glass(tile,w,y,h,rise)
		return
	piece(0,y-.06,.109,w+.37,.12,.27,trim)
	var leg := h-rise
	for s in [-1,1]:
		piece(s*(w+.13)*.5,y+leg*.5,.1,.152,leg,.205,trim)
	if rise>.01:
		arc(w,y+leg,rise,.119,.14,trim)
		piece(0,y+h+.09,.163,.23,.31,.2,trim)
	else:
		piece(0,y+h+.08,.11,w+.28,.17,.22,trim)

func gable(w: float,h: float,y: float,trim: String) -> void:
	brush.set_color(Color(trim))
	brush.set_normal(Vector3.BACK)
	for p: Vector3 in [Vector3(-w*.5,y,.13),Vector3(0,y+h,.13),Vector3(w*.5,y,.13)]:
		brush.add_vertex(pane_transform*p)
	for s in [-1,1]:
		beam(Vector3(s*w*.52,y,.22),Vector3(0,y+h,.22),.15,CREAM)
	piece(0,y,.19,w*1.04,.17,.41,CREAM)

func rosette(x: float,y: float,z: float) -> void:
	for j in 6:
		var a: float = TAU*j/6
		piece(x+.12*sin(a),y+.12*cos(a),z,.09,.19,.085,CREAM,0,a)
	piece(x,y,z+.04,.07,.07,.07,GOLD,1)

# Profile of a scalloped canvas valance, with a folded brass-coloured hem.
func valance(x: float,dy: float,color: String) -> void:
	for i in 6:
		var u := float(i)/6.
		var v := float(i+1)/6.
		var a := Vector3(x+(u-.5)*.42,dy,1.22)
		var b := Vector3(x+(v-.5)*.42,dy,1.22)
		var c := b-Vector3.UP*(.115+sin(PI*v)*.085)
		var d := a-Vector3.UP*(.115+sin(PI*u)*.085)
		brush.set_normal(Vector3.BACK)
		brush.set_color(Color(color))
		for p: Vector3 in [a,b,c,c,d,a]:
			brush.add_vertex(p)
		brush.set_color(Color("dcaf68"))
		for p: Vector3 in [d,c,c-Vector3.UP*.021,c-Vector3.UP*.021,d-Vector3.UP*.021,d]:
			brush.add_vertex(p)

func make(kind: String,detail: bool) -> bool:
	match kind:
		"pier":
			if detail: return false
			# Narrow piers continue the shop plinth up to the vault jamb.
			piece(0,1.88,.014,1.,3.76,.062,"bca692eb")
			piece(0,.27,.078,1.,.51,.125,"81736aeb")
			piece(0,.54,.139,1.,.075,.18,SHADE)
			for s in [-1,1]:
				piece(s*.43,1.96,.091,.085,2.77,.12,CREAM)
			piece(0,3.54,.102,1.,.22,.22,CREAM)
			piece(0,3.38,.074,.92,.097,.14,SHADE)
		"apron":
			if not detail: return false
			# Recessed panel and a pair of fluted brackets below each tall opening.
			piece(0,.17,.08,2.38,.19,.19,"506563")
			piece(0,.16,.18,2.04,.074,.046,"ab9668")
			for s in [-1,1]:
				piece(s*1.04,.164,.203,.19,.233,.164,BRONZE)
				piece(s*1.04,.167,.298,.092,.092,.027,GOLD,0,PI*.25)
		"drainpipe":
			if not detail: return false
			band(0,.31,.36,.078,3.52,.072,"42555a",8)
			band(0,.31,3.52,.072,3.76,.15,"637575",8)
			for y: float in [.41,1.14,2.36,3.51]:
				band(0,.31,y,.091,y+.056,.091,"2d393f",8)
			beam(Vector3(0,.36,.31),Vector3(0,.22,.46),.139,"465558")
		"porch":
			if not detail: return false
			for s in [-1,1]:
				var x: float = s*1.14
				piece(x,1.62,.175,.21,2.96,.34,"cebfa4")
				piece(x,.33,.204,.31,.5,.46,SHADE)
				piece(x,3.07,.2,.39,.19,.41,CREAM)
				beam(Vector3(x,2.56,.31),Vector3(x,2.56,.78),.054,IRON)
				beam(Vector3(x,2.25,.31),Vector3(x,2.56,.68),.044,IRON)
				band(x,.73,2.54,.056,2.65,.133,IRON,6)
				band(x,.73,2.65,.124,2.93,.167,"ffe4a8",6)
				band(x,.73,2.93,.193,3.07,.041,IRON,6)
				for k in 6:
					var v := Vector3(sin(k*PI/3),0,cos(k*PI/3))
					beam(Vector3(x,2.65,.73)+v*.126,Vector3(x,2.93,.73)+v*.17,.018,IRON)
			piece(0,3.28,.45,2.68,.083,1.04,"38454a")
			piece(0,3.32,.972,2.68,.045,.045,GOLD)
		"joinery":
			if not detail: return false
			for s in [-1,1]:
				piece(s*1.53,1.55,.208,.185,2.88,.175,"333940")
				piece(s*1.53,1.53,.301,.056,2.35,.037,"806741")
				piece(s*1.53,.27,.228,.255,.32,.24,IRON)
				piece(s*1.53,2.78,.23,.27,.19,.24,GOLD)
			piece(0,.245,.21,2.92,.17,.23,"493632")
			piece(0,2.91,.191,3.33,.142,.34,IRON)
			piece(0,2.954,.37,3.33,.043,.045,GOLD)
			piece(0,3.717,.187,3.38,.074,.38,IRON)
		"base","stone","frieze":
			if detail: return false
			if kind=="frieze":
				piece(0,-.32,.08,3.4,.51,.17,"b99d83")
				for s in [-1,1]:
					piece(s*1.03,-.31,.2,1.28,.074,.09,CREAM)

			else:
				piece(0,1.9,.012,3.38,3.8,.05,"c8b29ceb" if kind=="base" else "ab8874eb")
				piece(0,.121,.043,3.4,.242,.11,"8c857ceb")
		"plain": opening(0,1.42,.78,2.1,0,CREAM,detail)
		"crest":
			opening(1,1.53,.61,2.18,0,CREAM,detail)
			if detail:
				gable(2.07,.42,3.04,SHADE)
				rosette(0,3.19,.25)
		"round": opening(1,1.61,.62,2.48,.65,CREAM,detail)
		"tall": opening(2,2.13,.37,3.03,.49,BRONZE,detail)
		"twin":
			opening(3,2.06,.77,2.07,0,CREAM,detail)
			if detail: piece(0,1.8,.14,.16,2.14,.28,CREAM)
		"attic": opening(5,1.58,1.02,1.62,0,CREAM,detail)
		"entrance","portal":
			opening(6 if kind=="entrance" else 7,1.85,.21,2.91,.54,CREAM,detail)
			if detail:
				piece(0,.14,.28,2.32,.19,.62,SHADE)
				piece(0,3.39,.46,2.46,.13,.98,BRONZE)
				for s in [-1,1]:
					beam(Vector3(s,2.9,.05),Vector3(s,3.34,.9),.064,IRON)
		"display","book","bread","tea","chemist","flowers","clock","fabric","coffee":
			var wares: int = {"bread":21,"flowers":22,"fabric":23,"tea":11,"coffee":11,"clock":8,"chemist":9}.get(kind,10)
			opening(wares,2.89,.2,2.58,.0,IRON,detail)
			if not detail:
				var idx: int = maxi(0,["book","bread","chemist","tea","flowers","clock","fabric","coffee"].find(kind))
				if kind!="display": glass(12+idx,3.28,2.978,.71,0,.24)
				else: piece(0,3.31,.11,3.19,.5,.18,BRONZE)
		"hall":
			opening(4,2.9,.23,3.16,.72,BRONZE,detail)
			if detail:
				for s in [-1,1]:
					piece(s*.64,1.62,.084,.05,2.7,.095,GOLD)
		"shade","moss","claret":
			if detail: return false
			for i in range(-3,4):
				var color: String = CREAM if i%2==0 else "7d3936"
				if kind!="shade":
					color = "ead3a3" if i%2==0 else ("305852" if kind=="moss" else "7d3b3d")
				piece(i*.42,-.28,.6,.42,.076,1.37,color,0,.439,Vector3.RIGHT)
				if kind=="shade":
					piece(i*.42,-.67,1.2,.425,.18,.07,color)
				else:
					valance(i*.42,-.56,color)
			if kind!="shade":
				for s in [-1,1]:
					beam(Vector3(s*1.39,-1.03,.22),Vector3(s*1.39,-.54,1.19),.038,IRON)
		"pilaster","order":
			if detail: return false
			if kind=="order":
				band(0,.35,.23,.31,3.49,.242,CREAM,12,true)
				band(0,.35,3.43,.25,3.61,.395,CREAM,12)
			else:
				piece(0,1.9,.142,.38,3.8,.3,CREAM)
				piece(0,1.89,.295,.22,2.99,.04,"c6b59e")
			for y: float in [.15,3.67]:
				piece(0,y,.287,.77,.24,.658,CREAM)
		"pediment":
			if detail: return false
			gable(3.4,1.99,0,"c5aa86")
			piece(0,.75,.19,.18,.92,.19,CREAM,2)
		"cornice","belt","stringcourse":
			if detail: return false
			piece(0,-.099,.14,3.4,.15,.32,CREAM)
			if kind=="cornice":
				piece(0,.076,.25,3.4,.19,.54,CREAM)
				piece(0,-.33,.091,3.4,.29,.2,SHADE)
		"balustrade":
			if not detail: return false
			balcony(true)
		"french":
			opening(1,1.54,.26,2.68,.0,CREAM,detail)
			if detail:
				piece(0,1.57,.14,.08,2.58,.1,CREAM)
				piece(0,3.15,.22,2.19,.14,.46,CREAM)
				for s in [-1,1]:
					piece(s*.79,3.03,.22,.21,.23,.33,SHADE)
		"crown":
			if detail: return false
			arc(3.05,0,1.86,.24,.34,BRONZE)
			glass(2,3.06,-.12,1.98,1.86,.14)
			for s in [-1,1]:
				piece(s*1.52,.62,.162,.22,1.55,.37,BRONZE)
		"lantern":
			if detail: return false
			band(0,0,0,1.91,2.69,1.91,OXIDE,10)
			band(0,0,2.69,2.07,3.,1.98,GOLD,10)
			band(0,0,3.,2.05,4.27,1.61,OXIDE,10)
			band(0,0,4.27,1.61,5.24,.47,BRONZE,10)
			band(0,0,5.24,.45,6.83,.045,IRON,8)
			for i in 10:
				var a: float = TAU*i/10
				pane_transform=Transform3D(Basis(Vector3.UP,a),Vector3.ZERO)
				glass(5,.92,.35,2.12,.42,1.917)
			pane_transform=Transform3D.IDENTITY
			band(0,0,4.24,1.72,4.36,1.61,GOLD,10)
		"corner":
			if detail: return false
			band(0,0,0,1.82,3.8,1.82,"cc9c75df",10)
			for i in 10:
				var a: float = TAU*i/10
				pane_transform=Transform3D(Basis(Vector3.UP,a),Vector3.ZERO)
				glass(0,.91,.63,2.55,.18,1.84)
				piece(1.876*sin(a),1.92,1.876*cos(a),.046,2.44,.05,CREAM,0,a,Vector3.UP)
			pane_transform=Transform3D.IDENTITY
			band(0,0,0,1.92,.21,1.92,CREAM,10)
			band(0,0,3.35,1.88,3.52,1.88,CREAM,10)
		"sky":
			if detail: return false
			dormer(true)
		"stack":
			if detail: return false
			chimney(false)
		_: return false
	return true

# Array of centre positions and widths. The shopfront and the central axis
# keep their own rhythm even on an asymmetric plot.
func compose(frame: Transform3D,width: float,height: float,floors: int,style: int,seed: int,corner: int=0) -> void:
	origin=frame
	relief.start(frame,width,height)
	if style==6:
		# Service wing. A quiet entrance axis without shops or display windows.
		var step := height/floors
		var units := maxi(1,roundi(width/3.3))
		put("cornice",0,height,0,width/3.4)
		for i in units:
			var x := ((i+.5)/units-.5)*width
			for j in floors:
				var entry := i==seed%units and j==0
				put("entrance" if entry else "plain",x,j*step,0,minf(1.,width/units/3.4),step/3.8)
		return
	var pitch: float = [3.28,3.04,3.83,3.55,5.08,3.45][style]
	var bays: int = maxi(1,roundi(width/pitch))
	if style in [0,3,4] and bays%2==0 and bays>=4:
		bays+=1 if width/bays>pitch else -1
	var center: int = bays/2
	var entrance: int = center if style in [0,3,4] else seed%bays
	var ground: float = minf(height/floors*1.14,4.52) if floors>1 else height
	var upper: float = (height-ground)/maxi(1,floors-1)
	var weights: Array[float]=[]
	var total := 0.
	for i in bays:
		var factor := 1.
		if i==entrance and bays>=4: factor=1.19
		elif style==1 and i in [1,bays-2]: factor=1.14
		elif style==2 and i%3==0: factor=1.22
		elif style==5 and i%3==1: factor=.86
		weights.append(factor)
		total+=factor
	var left := -width*.5
	var portico := style==0 and bays>=5 and floors>=3
	var sales := style==4 and floors>=3
	put("cornice",0,height,0,width/3.4)
	if style in [1,5] and floors>=4: put("belt",0,height-upper,0,width/3.4)
	if floors>1:
		if ornamented and ground<4.8 and not passages.is_empty():
			for span: Vector2 in exposed(-width*.5,width*.5):
				if span.y-span.x>.08:
					put("stringcourse",(span.x+span.y)*.5,ground,0,(span.y-span.x-.02)/3.4)
		else:
			put("belt",0,ground,0,width/3.4)
	if portico:
		put("pediment",0,height+.23,.11,width/3.4*3.23/bays)
	for i in bays:
		var w := weights[i]*width/total
		var x := left+w*.5
		var sx := w/3.4
		var side := (corner==1 and i==bays-1) or (corner==-1 and i==0)
		var shop := style in [1,2,4,5]
		var first := "round" if style in [0,3] else "display"
		if style==5 and i%3==0: first="plain"
		if i==entrance:
			first="portal" if style in [2,4] else "entrance"
		elif ornamented and first=="display":
			# One cycle per frontage, including bays occupied by doors or arches.
			first=["book","bread","clock","chemist","flowers","tea","fabric","coffee"][posmod(i+seed+floori(frame.origin.x),8)]
		elif shop and not ornamented and (style==4 or (i+seed)%3==0):
			first=["book","bread","tea","chemist","flowers","clock","fabric","coffee"][(i+seed+floori(frame.origin.x))%8]
		var ground_scale := ground/3.8
		if ornamented:
			if blocked(x,1.7*sx):
				for span: Vector2 in exposed(left,left+w):
					if span.y-span.x>.32:
						put("pier",(span.x+span.y)*.5,0,0,span.y-span.x-.03,ground_scale)
			elif i==entrance:
				put("porch",x,0,.02,clampf(sx,.84,1.12),ground_scale)
			elif shop and first!="plain":
				put("joinery",x,0,.02,sx,ground_scale)
			if i==1 and not side:
				put("drainpipe",left,.0,0.,1.,height/3.8)
		put("base" if style in [0,2,3] else "stone",x,0,0,sx,ground_scale)
		var first_width := clampf(sx,.84,1.12) if i==entrance else sx
		put(first,x,0,.017,first_width,ground_scale)
		if i==entrance and w>4.1 and style in [0,3,4]:
			for s in [-1,1]:
				put("order",x+s*1.72,0,0,.72,ground_scale)
		if style in [1,3,5] and floors>1: put("frieze",x,height-.16,0,sx)
		if shop and i!=entrance and first!="plain" and (style==4 or i%3==0):
			var canopy := "shade"
			if ornamented:
				canopy = "moss" if first in ["flowers","chemist","tea"] else "claret"
			put(canopy,x,ground*.75,.13 if ornamented else 0.,sx,ground_scale)
		var accent := (style==2 and (i+seed)%4==0) or (style==1 and i in [1,bays-2] and bays>6)
		var col := portico and absi(i-center)<=1
		if col or (style==3 and floors>=2) or sales:
			var kind := "order" if col or (style==3 and i%3!=1) else "pilaster"
			var sy := (height-ground)/3.8
			if i>0 or style==3 or sales: put(kind,left+.16 if i==0 else left,ground,0,.78,sy)
			if (col and i==center+1) or (not col and i==bays-1):
				put(kind,left+w-(.16 if i==bays-1 else 0.),ground,0,.78,sy)
		for j in range(1,floors):
			var y := ground+(j-1)*upper
			if side:
				continue
			if sales and j==2: continue
			var kind := "plain"
			var sy := upper/3.8
			if sales and j==1:
				kind="hall"
				sy*=2
			elif j==1 and not col and style!=0 and (accent if style in [1,2] and bays>=7 else (i==entrance or i%4==seed%4)):
				kind="french"
			elif accent and j==2 and floors>=4:
				kind="crest"
			elif j==floors-1 and floors>=4:
				kind="attic" if style in [0,1,3,4] else "twin"
			elif style==2:
				kind="tall" if i%3!=1 else "twin"
			elif j==1:
				kind=["crest","round","tall","plain","hall","crest"][style]
			elif style==1 or (style==5 and i%2==0):
				kind="crest" if j==2 else "twin"
			put(kind,x,y,0,sx,sy)
			if ornamented and kind=="tall":
				put("apron",x,y,0,sx,sy)
			if kind=="french":
				put("balustrade",x,y+.18,0,minf(sx,1.22),1.,PI)
		if style==2 and i%3==1 and not accent and floors>=3:
			put("pilaster",left+.10,ground,0,.55,(height-ground)/3.8)
		if not side and floors>=2:
			if (style==2 and accent) or (style==1 and i==center) or (style==4 and i%2==0):
				put("crown",x,height+.11,0,sx)
			elif i%3==1:
				put("sky",x,height+.16,-.39,1.,1.,PI)
			if i%6==2: put("stack",x,height+1.35,-2.36)
		left+=w
	if style==5 and corner!=0 and floors>1 and width>=7.0:
		var cx := corner*(width*.5-1.22)
		for j in range(1,floors):
			put("corner",cx,ground+(j-1)*upper,-.26,1.,upper/3.8)
		put("lantern",cx,height,-.26)
		put("cornice",cx,ground+.09,.66,1.08)
