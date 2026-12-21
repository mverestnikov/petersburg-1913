extends "res://geometry.gd"
# Local -Z points out from the facade.
const IRON := "303632"
const GOLD := "b28a50"
const STONE := "e2cfb7"
const SLATE := "45485e"
const TILE := 64.0

var fade_batches: Dictionary[MultiMeshInstance3D, Array] = {}
const VISIBILITY = preload("res://visibility.gd")
var solids: Array[Transform3D] = []

# One static single-channel map for ground contact. Store only the strongest
# contact at each point, especially along overlapping hedge sections.
const CONTACT := {
	"tree": Vector2(.94,.94), "linden": Vector2(.94,.94),
	"pot": Vector2(.64,.64), "lamp": Vector2(.61,.61),
	"shrub": Vector2(1.52,.88), "flowers": Vector2(1.55,1.55),
}
var texels := 4.
func stamp(image: Image,tr: Transform3D,radius: Vector2) -> void:
	var center := Vector2(tr.origin.x,tr.origin.z)*texels+Vector2(image.get_size())*.5-Vector2(.5,.5)
	var along := Vector2(tr.basis.x.x,tr.basis.x.z)
	var across := Vector2(tr.basis.z.x,tr.basis.z.z)
	var size := radius*Vector2(along.length(),across.length())*texels
	var r := ceili(size.length())
	var du := along.normalized()/size.x
	var dv := across.normalized()/size.y
	for y in range(maxi(0,int(center.y)-r),mini(image.get_height(),int(center.y)+r+1)):
		for x in range(maxi(0,int(center.x)-r),mini(image.get_width(),int(center.x)+r+1)):
			var d := Vector2(x,y)-center
			var q := Vector2(d.dot(du),d.dot(dv)).length_squared()
			if q<1.:
				var falloff := (1.-q)*(1.-q)
				image.set_pixel(x,y,Color(maxf(image.get_pixel(x,y).r,falloff),0,0))

func populate(file: FileAccess,extent: Vector2) -> ImageTexture:
	var contact := Image.create(ceili(extent.x*texels),ceili(extent.y*texels),false,Image.FORMAT_R8)
	ball.radial_segments = 6
	ball.rings = 2
	var material := ShaderMaterial.new()
	material.shader=preload("res://street.gdshader")
	material.set_shader_parameter("foliage",preload("res://foliage.png"))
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
			var tr := Transform3D(basis,p)
			tiles[key].append(tr)
			if CONTACT.has(kind):
				stamp(contact,tr,CONTACT[kind])
		for close: bool in [true,false]:
			if tiles.is_empty():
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
				var individual := close and kind in ["lamp","tree","linden","kiosk","bench","poster","sign","pot","shrub","flowers"]
				batch.use_custom_data = individual
				batch.use_colors = individual
				batch.mesh = model
				batch.instance_count = transforms.size()
				for i in transforms.size():
					batch.set_instance_transform(i,transforms[i])
					if individual:
						batch.set_instance_color(i,Color.WHITE)
						batch.set_instance_custom_data(i,Color(0,0,0,0))
				var node := MultiMeshInstance3D.new()
				node.multimesh = batch
				if individual:
					fade_batches[node] = transforms
				var switch_distance := 84 if kind=="lamp" else (89 if kind in ["tree","linden"] else (58 if kind in ["shrub","flowers","pot","drain"] else (190 if kind in ["poster","kiosk"] else 122)))
				if close:
					node.visibility_range_end = switch_distance
				else:
					node.visibility_range_begin = switch_distance
					node.visibility_range_end = VISIBILITY.FAR
					if kind not in ["tree","linden"]:
						node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if kind=="drain":
					node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(node)
	contact.generate_mipmaps()
	return ImageTexture.create_from_image(contact)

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

# Three oblique cutouts per spray. A sloping top keeps foliage visible
# from the follow camera, while the other two break up the silhouette.
func spray(p: Vector3, radius: float, angle: float, tile: int, tint: String) -> void:
	var color := Color(tint)
	color.a=.48
	brush.set_color(color)
	for j in 3:
		var a := angle+2.094*j
		var right := Vector3(cos(a),0,sin(a))
		var slope := .98 if j==2 else .37
		var up := Vector3.UP*cos(slope)+right.cross(Vector3.UP)*sin(slope)
		var center := p+right.cross(Vector3.UP)*radius*.16
		for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			brush.set_uv((Vector2(tile%2,floori(tile*.5))+uv*.96+Vector2.ONE*.02)*.5)
			brush.set_normal((Vector3.UP+right*(uv.x-.5)).normalized())
			brush.add_vertex(center+radius*(right*(uv.x-.5)*2.+up*(.5-uv.y)*2.))

func crown(close: bool, narrow: bool) -> void:
	var bark := "493935"
	var h := 1.16 if narrow else .94
	band(0,0,0,.24,2.4,.15,bark,8)
	band(0,0,2.4,.15,6*h,.044,bark,7)
	var tones := ["81934c","a8b256","b7be60"] if narrow else ["607d4c","86a650","a1b457"]
	var count := 12 if close else 6
	for i in count:
		var t := float(i)/count
		var theta := i*2.4
		var axis := Vector3(cos(theta),0,sin(theta))
		var p := axis*(2.15-1.98*t)*(.68 if narrow else 1.)+Vector3.UP*(3.92+4.54*t)*h
		var fork := Vector3.UP*(2.77+3.1*t)*h+axis*.76
		if close:
			beam(Vector3.UP*(2.+2.6*t),fork,.13-.05*t,bark)
			beam(fork,p,.08,bark)
			for side: int in [-1,1]:
				var tip := p+axis.rotated(Vector3.UP,side*1.15)*.85+Vector3.UP*(.45+.32*sin(theta))
				beam(fork.lerp(p,.58),tip,.041,bark)
				spray(tip,1.04+.21*cos(theta),theta+side,i%2,tones[1+i%2])
		spray(p,1.63 if close else 2.45,theta,int(narrow),tones[i%2])

func tree(close: bool) -> void:
	crown(close,false)

func linden(close: bool) -> void:
	crown(close,true)

func balcony(close: bool) -> void:
	if not close:
		piece(0,0,-.47,2.42,.19,1.06,STONE)
		for s in [-1,1]:
			piece(s*1.12,.95,-.47,.07,.07,.96,IRON)
			piece(s*1.12,.18,-.47,.07,.07,.96,IRON)
		return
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

func awning(close: bool) -> void:
	if not close:
		piece(0,-.3,-.62,2.78,.14,1.16,"344455",0,.45,Vector3.RIGHT)
		return
	piece(0,-.22,-.46,2.78,.11,1.16,"344455",0,.45,Vector3.RIGHT)
	piece(0,-.46,-.98,2.78,.23,.09,"344455")
	piece(0,-.56,-.99,2.78,.036,.1,GOLD)

func bench(close: bool) -> void:
	if not close:
		piece(0,.5,0,1.94,.16,.58,"96533b")
		for s in [-1,1]:
			piece(s*.78,.29,0,.10,.55,.49,IRON)
		return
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

func shrub(close: bool) -> void:
	if not close:
		spray(Vector3(0,.48,0),1.05,0,1,"819b4f")
		spray(Vector3(.42,.52,0),.82,1.7,0,"6e8945")
		return
	for i in 5:
		var p:=Vector3((i-2)*.34,.41,.19*sin(i*2.4))
		spray(p,.54+.12*sin(i*1.7),i*2.4,i%2,"96a851" if i%2 else "6e8945")

func flowers(close: bool) -> void:
	if not close:
		band(0,0,0,1.14,.14,1.08,"a88771",12)
		for i in 4:
			spray(Vector3(cos(i*TAU/4)*.42,.48,sin(i*TAU/4)*.42),.38,i*TAU/4,3,"d9bea1")
		return
	band(0,0,0,1.14,.135,1.11,"a88771",24)
	band(0,0,.135,1.11,.151,1.02,"d9bea1",24)
	band(0,0,.15,1.02,.16,0,"504039",24)
	for ring in 3:
		var n := [1,6,13][ring] as int
		for i in n:
			var a := TAU*i/n
			var p := Vector3(cos(a)*ring*.41,.47-.059*ring,sin(a)*ring*.41)
			spray(p,.38-.04*ring,a,3-ring%2,"ffffff")

func pot(close: bool) -> void:
	if not close:
		band(0,0,0,.30,.12,.25,IRON,8)
		band(0,0,.12,.25,.52,.40,"425451",8)
		spray(Vector3.UP*.78,.30,.21,2,"fff2de")
		return
	# Cast-iron garden urn with a fluted bowl above a stepped foot.
	band(0,0,0,.305,.078,.297,IRON,12)
	band(0,0,.078,.297,.12,.17,"425451",12)
	band(0,0,.119,.17,.221,.115,IRON,12)
	band(0,0,.22,.11,.257,.16,GOLD,12)
	band(0,0,.255,.16,.41,.374,"40544c",16,true)
	band(0,0,.41,.374,.563,.439,"506462",16,true)
	band(0,0,.56,.446,.605,.47,IRON,16)
	band(0,0,.602,.476,.631,.476,GOLD,16)
	band(0,0,.63,.477,.68,.432,"425451",16)
	band(0,0,.68,.432,.685,0.,"483939",16)
	for i in 3:
		var theta := 2.094*i
		spray(Vector3(sin(theta)*.224,.757+.067*i,cos(theta)*.224),.325,theta,3,"ffffff")
	spray(Vector3.UP*.94,.255,.21,2,"fff2de")


func drain(_close: bool) -> void:
	brush.set_color(Color.hex(0x312d32a1))
	brush.set_normal(Vector3.UP)
	for point: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ONE,Vector2.RIGHT,Vector2.ZERO]:
		brush.set_uv(point)
		brush.add_vertex(Vector3((point.x-.5)*.55,.004,(point.y-.5)*.22))

func panel(a: Vector3,b: Vector3,h: float,uv: Rect2) -> void:
	brush.set_color(Color.hex(0xffffffc8))
	brush.set_normal((b-a).cross(Vector3.UP).normalized())
	for point: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ONE,Vector2.RIGHT,Vector2.ZERO]:
		brush.set_uv(uv.position+uv.size*point)
		brush.add_vertex(a.lerp(b,point.x)+Vector3.UP*(1.-point.y)*h)

func poster(close: bool) -> void:
	if not close:
		band(0,0,0,.77,.31,.67,IRON,8)
		for i in 8:
			var a := i*TAU/8.
			var b := (i+1)*TAU/8.
			panel(Vector3(sin(a)*.632,.29,cos(a)*.632),Vector3(sin(b)*.632,.29,cos(b)*.632),2.02,Rect2(i/8.,.002,.125,.494))
		band(0,0,2.29,.68,2.5,.78,IRON,8)
		return
	band(0,0,0,.77,.31,.67,IRON,16)
	for i in 16:
		var a := i*TAU/16.
		var b := (i+1)*TAU/16.
		panel(Vector3(sin(a)*.632,.29,cos(a)*.632),Vector3(sin(b)*.632,.29,cos(b)*.632),2.02,Rect2(i/16.,.002,.0625,.494))
	band(0,0,2.29,.68,2.44,.78,IRON,16)
	band(0,0,2.44,.78,2.5,.78,GOLD,16)
	band(0,0,2.5,.79,2.83,.18,"41695d",16)
	band(0,0,2.83,.2,3.13,.02,IRON,8)

func sign(close: bool) -> void:
	if not close:
		band(0,0,0,.075,2.94,.054,IRON,6)
		panel(Vector3(-.72,2.42,.09),Vector3(.72,2.42,.09),.42,Rect2(.001,.751,.998,.248))
		return
	band(0,0,0,.075,2.94,.054,IRON,8)
	band(0,0,2.94,.11,3.14,.02,GOLD,6)
	for s in [-1,1]:
		panel(Vector3(-.72*s,2.42,.09*s),Vector3(.72*s,2.42,.09*s),.42,Rect2(.001,.751,.998,.248))

func kiosk(close: bool) -> void:
	if not close:
		piece(0,1.25,0,2.4,2.5,2.4,"37594f")
		band(0,0,2.72,2.11,3.68,.64,"42675f",6)
		band(0,0,3.68,.64,3.85,.64,IRON,6)
		return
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
