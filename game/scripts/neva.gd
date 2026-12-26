extends "res://district/main.gd"

const Deck = preload("res://scripts/neva_deck.gd")
const Promenade = preload("res://scripts/promenade.gd")
const Guide = preload("res://scripts/route_guide.gd")
var deck := Deck.new()
var guide := Guide.new()
var points := PackedVector2Array()
var labels := {}
var stops := {}
var island_walk := preload("res://scripts/island_walk.gd").new()

func _ready() -> void:
	prefix = "route_"
	super._ready()
	add_child(island_walk)
	fade_batches.merge(island_walk.island.fade_batches)
	fade_batches.merge(island_walk.link.fade_batches)
	var record: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://district/route_walk.bin"))
	for pair: Array in record.points:
		points.append(Vector2(pair[0],pair[1]))
	for key: String in record.stops:
		var index := int(record.stops[key][0])
		labels[index] = record.stops[key][1]
		stops[key] = index

	# The bridge uses a local frame. Both ends meet the mapped pavements.
	var works := preload("res://scripts/neva_works.gd").new()
	var landmarks := preload("res://scripts/neva_landmarks.gd").new()
	add_child(works)
	add_child(landmarks)
	add_child(deck)
	works.transform = Transform3D(Basis(Vector3.UP,-float(record.angle)),
		Vector3(record.origin[0],.16-Deck.LEVEL,record.origin[1]))
	deck.transform = works.transform.translated_local(Vector3(record.offset,0,0))
	works.build()
	landmarks.build_route()
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/neva_solid.gdshader")
	deck.build(material)
	var mirror := Transform3D(Basis.from_scale(Vector3(1,-1,1)),Vector3.UP*works.position.y*2.)
	for group: Node3D in [works,landmarks]:
		for item: MeshInstance3D in group.find_children("*","MeshInstance3D",true,false):
			item.material_override = material
			var reflected := MeshInstance3D.new()
			reflected.mesh = item.mesh
			reflected.material_override = material
			reflected.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			reflected.transform = mirror * item.global_transform
			reflected.visibility_range_end = 530.
			add_child(reflected)
	var river := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2(940.,2100.)
	var ripples := ShaderMaterial.new()
	ripples.shader = preload("res://scripts/neva_water.gdshader")
	ripples.render_priority = -119
	surface.material = ripples
	river.mesh = surface
	river.transform = works.transform
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(river)

func viewpoint(stop: String, full_walk: bool) -> Vector4:
	if full_walk and stop in ["bolshoy","kadetskaya","university"]:
		guide.configure(island_walk.points,island_walk.labels)
		var index: int = island_walk.stops[stop]
		var point: Vector2 = island_walk.points[index]
		var forward := point.direction_to(island_walk.points[index+1])
		return Vector4(point.x,.146,point.y,rad_to_deg(atan2(-forward.x,-forward.y)))
	guide.configure(points,labels)
	if full_walk:
		var index: int = stops.get(stop,0)
		var point := points[index]
		var next := index+1 if index<points.size()-1 else index-1
		var forward := point.direction_to(points[next])
		var heading := rad_to_deg(atan2(-forward.x,-forward.y))
		if stop == "square": heading = -157.
		return Vector4(point.x,1.005 if index==points.size()-1 else .146,point.y,heading)
	var x := -Deck.BANK-8.
	var heading := -90.
	match stop:
		"palace":
			x = Deck.BANK+8.
			heading = 90.
		"works":
			x = -69.
			heading = -59.
		"mid": x = 0.
		"strelka":
			x = -60.
			heading = 65.
	var p := deck.to_global(Vector3(x,Deck.LEVEL,Deck.AXIS))
	return Vector4(p.x,p.y,p.z,heading+deck.rotation_degrees.y)

func populate(crowd: Promenade) -> void:
	var start := deck.to_global(Vector3(-Deck.BANK-5.,Deck.LEVEL,Deck.AXIS))
	var end := deck.to_global(Vector3(Deck.BANK+5.,Deck.LEVEL,Deck.AXIS))
	var lane := deck.basis.z*1.12
	crowd.add(Promenade.Style.ARTISAN,start+lane,end+lane,1.33,.047,3.)
	crowd.add(Promenade.Style.LADY,end-lane,start-lane,1.06,.22,4.)
	crowd.add(Promenade.Style.BOWLER,start+lane,end+lane,1.42,.51,3.)
	crowd.add(Promenade.Style.BLOUSE,end-lane,start-lane,1.18,.68,4.)

	# Keep the promenades anchored to the same pavements as the guide.
	walkers(crowd,"exchange",0,Promenade.Style.LADY,1.12,.37)
	walkers(crowd,"passage",0,Promenade.Style.BOWLER,1.32,.16)
	walkers(crowd,"garden",1,Promenade.Style.BLOUSE,1.03,.72)
	walkers(crowd,"avenue",0,Promenade.Style.ARTISAN,1.24,.17)
	walkers(crowd,"avenue",2,Promenade.Style.ELDER,.91,.53)
	walkers(crowd,"moika",3,Promenade.Style.LADY,.99,.31)

func walkers(crowd: Promenade,stop: String,offset: int,style: Promenade.Style,speed: float,start: float) -> void:
	var index := int(stops[stop])+offset
	var a := points[index]
	var b := points[index+1]
	var lane := a.direction_to(b).orthogonal()*.68
	var first := a.lerp(b,.09)+lane
	var last := a.lerp(b,.91)+lane
	crowd.add(style,Vector3(first.x,.146,first.y),Vector3(last.x,.146,last.y),speed,start,3.)
