extends "res://geometry.gd"
# Local -Z points out from the facade.
const IRON := "303632"
const GOLD := "b28a50"
const STONE := "e2cfb7"
const SLATE := "45485e"
const TILE := 64.0

var solids: Array[Transform3D] = []

func populate(file: FileAccess) -> void:
	ball.radial_segments = 6
	ball.rings = 2
	var material := ShaderMaterial.new()
	material.shader=preload("res://street.gdshader")
	material.set_shader_parameter("bed",preload("res://bed.png"))
	material.set_shader_parameter("posters",preload("res://posters.png"))
	material.set_shader_parameter("masonry",preload("res://masonry.png"))
	for kind: String in ["lamp","tree","balcony","dormer","bench","awning","chimney","linden","shrub","flowers","poster","kiosk","sign","pot","drain"]:
		var tiles: Dictionary = {}
		for i in range(file.get_32()):
			var p := Vector3(file.get_float(), file.get_float(), file.get_float())
			var basis := Basis(Vector3.UP, file.get_float())
			var size := file.get_float()
			var bounds := Vector3.ZERO
			match kind:
				"kiosk": bounds=Vector3(2.4,2.5,2.4)
				"bench": bounds=Vector3(2,.94,.75)
				"lamp","sign": bounds=Vector3(.32,2,.32)
				"tree","linden": bounds=Vector3(.38,2,.38)*size
				"poster": bounds=Vector3(1.05,2,1.05)
			if not bounds.is_zero_approx():
				solids.append(Transform3D(basis*Basis.from_scale(bounds),p+Vector3.UP*bounds.y*.5))
			basis = basis.scaled(Vector3.ONE*size) if kind in ["tree","linden"] else basis*Basis.from_scale(Vector3(size,1,1))
			var key := Vector2i(floori(p.x/TILE), floori(p.z/TILE))
			if not tiles.has(key):
				tiles[key] = []
			tiles[key].append(Transform3D(basis,p))
		for close: bool in [true,false]:
			if tiles.is_empty() or (not close and kind in ["balcony","awning","bench","drain","pot","flowers","shrub","sign","poster","kiosk"]):
				continue
			begin(self)
			brush.set_uv(Vector2.ZERO)
			call(kind,close)
			brush.index()
			var model := brush.commit()
			model.surface_set_material(0,material)
			for key: Vector2i in tiles:
				var transforms: Array = tiles[key]
				var batch := MultiMesh.new()
				batch.transform_format = MultiMesh.TRANSFORM_3D
				batch.mesh = model
				batch.instance_count = transforms.size()
				for i in transforms.size():
					batch.set_instance_transform(i,transforms[i])
				var node := MultiMeshInstance3D.new()
				node.multimesh = batch
				if close:
					node.visibility_range_end = 84 if kind=="lamp" else (89 if kind in ["tree","linden"] else 122)
				else:
					node.visibility_range_begin = 84 if kind=="lamp" else (89 if kind in ["tree","linden"] else 122)
					if kind not in ["tree","linden"]:
						node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if kind in ["shrub","flowers","pot","drain"]:
					node.visibility_range_end=58
					node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if kind in ["poster","kiosk"]: node.visibility_range_end=190
				add_child(node)

func lamp(close: bool) -> void:
	band(0,0,0,.14,4.52,.055,IRON,8)
	band(0,0,0,.28,.84,.18,IRON,8)
	if close:
		for y: float in [.14,.78,3.8,4.4]:
			var r: float = .24 if y<1 else .115
			band(0,0,y,r,y+.08,r,GOLD,8)
		band(0,0,4.52,.17,4.98,.014,GOLD,8)
		band(0,0,.92,.19,1.34,.1,IRON,8)
	for s: int in [-1,1]:
		var x: float = s*.68
		beam(Vector3(0,3.95,0),Vector3(x,4.45,0),.078,IRON)
		if close:
			beam(Vector3(0,4.36,0),Vector3(x,4.45,0),.06,IRON)
			band(x,0,4.4,.15,4.5,.18,IRON,6)
		band(x,0,4.49,.145,5.08,.27,"f8dca0",6)
		band(x,0,5.08,.34,5.32,.04,IRON,6)
		if close:
			for j in 6:
				var dir := Vector3(sin(j*TAU/6),0,cos(j*TAU/6))
				beam(Vector3(x,4.48,0)+dir*.15,Vector3(x,5.09,0)+dir*.27,.033,IRON)
			band(x,0,5.32,.065,5.46,.01,GOLD,6)

# Unequal lobes built on staggered rings around each branch tip.
func tuft(p: Vector3, size: Vector3, seed: int, tint: String) -> void:
	var rings: Array[Vector3]=[]
	for j in 4:
		for i in 6:
			var a := i*TAU/6.+seed+j*.43
			var r := (1.+.21*sin(i*3.1+seed*3+j)) if j in [1,2] else 0.
			var y := (j-1.5)*.67 + (.15*cos(a*3+seed) if r>0 else 0.)
			rings.append(Vector3(r*cos(a)+y*.16,y,r*sin(a)))
	for j in 3:
		for i in 6:
			var k := j*6+i
			var l := j*6+(i+1)%6
			var tone := Color(tint).darkened(.13*(2-j)+.063*(1+sin(seed+i)))
			brush.set_color(tone)
			var faces: Array = [l,l+6,k+6] if j==0 else ([k,l,k+6] if j==2 else [k,l,k+6,l,l+6,k+6])
			for index: int in faces:
				if tone.a<.75:
					brush.set_uv(Vector2(rings[index].x,rings[index].z)*.4+Vector2.ONE*.5)
				brush.set_normal(rings[index].normalized())
				brush.add_vertex(p+size*rings[index])

func crown(close: bool, narrow: bool) -> void:
	var bark := "483738"
	var h := 1.16 if narrow else .94
	band(0,0,0,.26,3.8,.133,bark,7)
	if not close:
		tuft(Vector3(0,5.9*h,0),Vector3(2.5,3.36*h,2.4),3,"909448" if narrow else "818747")
		return
	var tones := ["798046","a2a04b","b4ad57"] if narrow else ["627741","839345","a39f52"]
	for i in 10:
		var theta: float=i*2.4
		var axis := Vector3(cos(theta),0,sin(theta))
		var p := axis*(2.08-.188*i)*(.72 if narrow else 1.)+Vector3.UP*(3.92+.492*i)*h
		var fork := Vector3.UP*(2.5+.23*i)+axis*.66
		beam(Vector3.UP*(1.56+i*.19),fork,.143,bark)
		beam(fork,p,.084,bark)
		var radius := 1.27+.18*cos(i*2.8)
		tuft(p,Vector3(radius,1.42*h,radius),i,tones[i%3])
		tuft(p+axis*.78+Vector3.UP*.56,Vector3(.94,.89,.93),i+13,tones[1+i%2])

func tree(close: bool) -> void:
	crown(close,false)

func linden(close: bool) -> void:
	crown(close,true)

func balcony(_close: bool) -> void:
	piece(0,0,-.47,2.42,.19,1.06,STONE)
	for y: float in [.18,.95]:
		piece(0,y,-.95,2.32,.062,.07,IRON)
	for s in [-1,1]:
		piece(s*1.12,.95,-.47,.07,.07,.96,IRON)
		beam(Vector3(s*.82,-.52,0),Vector3(s*.82,-.1,-.77),.14,STONE)
		piece(s*1.12,.18,-.47,.07,.07,.96,IRON)
		for j in 5:
			piece(s*1.12,.54,-.14-j*.19,.045,.85,.045,IRON)
		piece(s*.82,-.18,-.24,.24,.31,.52,STONE)
	for i in range(-4,5):
		piece(i*.28,.55,-.95,.047,.89,.05,IRON)
	for i in 4:
		var x := (i-1.5)*.56
		for side in [-1,1]:
			var mid := Vector3(x+side*.23,.56,-.96)
			beam(Vector3(x,.23,-.96),mid,.038,IRON)
			beam(mid,Vector3(x,.89,-.96),.038,IRON)

func dormer(close: bool) -> void:
	piece(0,.61,.65,1.52,1.25,1.5,STONE)
	piece(0,.66,-.13,1.12,1.04,.08,"343950")
	if close:
		piece(0,.66,-.18,.065,1.04,.04,STONE)
		piece(0,.81,-.18,1.12,.055,.04,STONE)
	for s in [-1,1]:
		piece(s*.44,1.38,.73,1.12,.125,2.18,SLATE,0,s*.49)
		piece(s*.39,1.22,.72,.95,.32,1.7,STONE,0,s*.49)

func chimney(close: bool) -> void:
	piece(0,.56,0,.76,2.96,.68,"94695cdf")
	piece(0,2.05,0,.95,.2,.86,SLATE)
	if close:
		piece(0,1.86,0,.87,.19,.78,STONE)
		band(0,0,2.1,.19,2.48,.15,IRON,7)

func awning(_close: bool) -> void:
	piece(0,-.22,-.46,2.78,.11,1.16,"344455",0,.45,Vector3.RIGHT)
	piece(0,-.46,-.98,2.78,.23,.09,"344455")
	piece(0,-.56,-.99,2.78,.036,.1,GOLD)

func bench(_close: bool) -> void:
	for s in [-1,1]:
		piece(s*.78,.29,0,.10,.55,.49,IRON)
		beam(Vector3(s*.78,.38,-.16),Vector3(s*.78,1.1,-.34),.07,IRON)
		piece(s*.78,.73,0,.07,.07,.62,IRON)
		band(s*.78,.24,.71,.054,.79,.036,GOLD,6)
		beam(Vector3(s*.78,.44,.15),Vector3(s*.78,.12,-.2),.044,IRON)
		piece(s*.78,.62,.24,.055,.24,.055,IRON)
	for i in 4:
		piece(0,.5,i*.14-.19,1.94,.075,.123,"96533b")
		piece(0,.68+i*.119,-.21-i*.031,1.94,.10,.045,"ad6743")

func shrub(_close: bool) -> void:
	for i in 3:
		tuft(Vector3(i*.53-.53,.51,.22*sin(i*3.)),Vector3(.66,.62,.68),i,"869744" if i==1 else "657c40")

func flowers(_close: bool) -> void:
	band(0,0,0,1.05,.15,1.03,"a68771",10)
	tuft(Vector3.UP*.17,Vector3(1.,.26,1.),3,"68783db7")


func pot(_close: bool) -> void:
	band(0,0,0,.33,.13,.25,IRON,8)
	band(0,0,.12,.17,.59,.46,"486054",8)
	band(0,0,.56,.47,.66,.47,GOLD,8)
	tuft(Vector3.UP*.68,Vector3(.44,.27,.44),3,"78813db7")


func drain(_close: bool) -> void:
	brush.set_color(Color.hex(0x312d32a1))
	brush.set_normal(Vector3.UP)
	for point: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ONE,Vector2.RIGHT,Vector2.ZERO]:
		brush.set_uv(point)
		brush.add_vertex(Vector3((point.x-.5)*.67,.02,(point.y-.5)*.26))

func panel(a: Vector3,b: Vector3,h: float,uv: Rect2) -> void:
	brush.set_color(Color.hex(0xffffffc8))
	brush.set_normal((b-a).cross(Vector3.UP).normalized())
	for point: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ONE,Vector2.RIGHT,Vector2.ZERO]:
		brush.set_uv(uv.position+uv.size*point)
		brush.add_vertex(a.lerp(b,point.x)+Vector3.UP*(1.-point.y)*h)

func poster(_close: bool) -> void:
	band(0,0,0,.77,.31,.67,IRON,16)
	for i in 16:
		var a := i*TAU/16.
		var b := (i+1)*TAU/16.
		panel(Vector3(sin(a)*.632,.29,cos(a)*.632),Vector3(sin(b)*.632,.29,cos(b)*.632),2.02,Rect2(i/16.,.002,.0625,.494))
	band(0,0,2.29,.68,2.44,.78,IRON,16)
	band(0,0,2.44,.78,2.5,.78,GOLD,16)
	band(0,0,2.5,.79,2.83,.18,"41695d",16)
	band(0,0,2.83,.2,3.13,.02,IRON,8)

func sign(_close: bool) -> void:
	band(0,0,0,.075,2.94,.054,IRON,8)
	band(0,0,2.94,.11,3.14,.02,GOLD,6)
	for s in [-1,1]:
		panel(Vector3(-.72*s,2.42,.09*s),Vector3(.72*s,2.42,.09*s),.42,Rect2(.001,.751,.998,.248))

func kiosk(_close: bool) -> void:
	piece(0,1.25,0,2.4,2.5,2.4,"37594f")
	for side in 4:
		var a := side*PI*.5
		var n := Vector3(sin(a),0,cos(a))
		var right := Vector3(n.z,0,-n.x)
		for j in range(-2,3):
			var p := n*1.23+right*j*.47
			piece(p.x,1.59,p.z,.41,1.12,.068,"4a4850",0,a,Vector3.UP)
			piece(p.x,.54,p.z,.39,.61,.09,"507267",0,a,Vector3.UP)
			if absi(j)==2:
				panel(p-right*.201+n*.05+Vector3.UP*1.08,p+right*.201+n*.05+Vector3.UP*1.08,1.04,Rect2(.25*side,.002,.25,.49))
		panel(n*1.28-right*.89+Vector3.UP*2.24,n*1.28+right*.89+Vector3.UP*2.24,.39,Rect2(.001,.502,.998,.244))
		# Display horizontal rows of folded papers under the counter canopy.
		for j in range(-1,2):
			var paper := n*1.29+right*.43*j
			piece(paper.x,1.28,paper.z,.34,.44,.03,STONE,0,a,Vector3.UP)
			for row in 3:
				var pos := paper+n*.023
				piece(pos.x,1.33+.048*row,pos.z,.24,.018,.02,IRON,0,a,Vector3.UP)
	for y: float in [.14,1.,2.15,2.68]:
		piece(0,y,0,2.65,.084,2.65,GOLD if y>2 else IRON)
	band(0,0,2.72,2.11,3.68,.64,"42675f",8)
	band(0,0,3.68,.64,3.85,.64,IRON,8)
	band(0,0,3.85,.64,4.24,.01,GOLD,8)
