extends "res://geometry.gd"
# Local -Z points out from the facade.
const IRON := "303632"
const GOLD := "b28a50"
const STONE := "e2cfb7"
const SLATE := "45485e"
const TILE := 64.0

func populate(file: FileAccess) -> void:
	ball.radial_segments = 6
	ball.rings = 2
	var material := preload("res://facade.tres")
	for kind: String in ["lamp","tree","balcony","dormer","bench","awning","chimney"]:
		var tiles: Dictionary = {}
		for i in range(file.get_32()):
			var p := Vector3(file.get_float(), file.get_float(), file.get_float())
			var basis := Basis(Vector3.UP, file.get_float())
			var size := file.get_float()
			basis = basis.scaled(Vector3.ONE*size) if kind=="tree" else basis*Basis.from_scale(Vector3(size,1,1))
			var key := Vector2i(floori(p.x/TILE), floori(p.z/TILE))
			if not tiles.has(key):
				tiles[key] = []
			tiles[key].append(Transform3D(basis,p))
		for close: bool in [true,false]:
			if not close and kind in ["balcony","awning","bench"]:
				continue
			begin(self)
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
					node.visibility_range_end = 84 if kind=="lamp" else 122
				else:
					node.visibility_range_begin = 84 if kind=="lamp" else 122
					if kind != "tree":
						node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(node)

func lamp(close: bool) -> void:
	band(0,0,0,.14,4.52,.055,IRON,8)
	band(0,0,0,.28,.84,.18,IRON,8)
	if close:
		for y: float in [.14,.78,3.8,4.4]:
			var r: float = .24 if y<1 else .115
			band(0,0,y,r,y+.08,r,GOLD,8)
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

func tree(close: bool) -> void:
	band(0,0,0,.28,5.9,.09,"493c40",7)
	if not close:
		piece(0,5.8,0,3.1,6.6,3,"798044",2)
		return
	for i in 9:
		var theta: float = i*2.4
		var d := Vector3(cos(theta),0,sin(theta))
		var p := d*(2.15-i*.17)+Vector3.UP*(4.15+i*.51)
		var fork := Vector3.UP*(1.9+i*.33)+d*.74
		beam(Vector3.UP*(1.35+i*.32),fork,.156,"514043")
		beam(fork,p,.11,"513f41")
		for j in 2:
			var a := theta+j*2.1
			var q := p+Vector3(.88*cos(a),j*.49,.88*sin(a))
			var tone: String = ["606e3d","7e873d","9c9b4c","acaa59"][mini(3,(i+j)/3)]
			piece(q.x,q.y,q.z,1.49,2.91,1.44,tone,2,a*.23)

func balcony(_close: bool) -> void:
	piece(0,0,-.47,2.42,.19,1.06,STONE)
	for y: float in [.18,.95]:
		piece(0,y,-.95,2.32,.062,.07,IRON)
	for s in [-1,1]:
		piece(s*1.12,.95,-.47,.07,.07,.96,IRON)
		beam(Vector3(s*.82,-.52,0),Vector3(s*.82,-.1,-.77),.14,STONE)
	for i in range(-5,6):
		piece(i*.222,.52,-.95,.036,.89,.036,IRON)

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
		piece(s*.78,.62,.24,.055,.24,.055,IRON)
	for i in 4:
		piece(0,.5,i*.14-.19,1.94,.075,.123,"96533b")
		piece(0,.68+i*.119,-.21-i*.031,1.94,.10,.045,"ad6743")
