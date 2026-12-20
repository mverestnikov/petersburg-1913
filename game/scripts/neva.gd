extends "res://district/main.gd"

const Deck = preload("res://scripts/neva_deck.gd")
const Promenade = preload("res://scripts/promenade.gd")
var deck := Deck.new()

func _ready() -> void:
	set_process(false)
	set_process_input(false)
	span = 340.
	install_camera()
	var works := preload("res://scripts/neva_works.gd").new()
	var landmarks := preload("res://scripts/neva_landmarks.gd").new()
	add_child(works)
	add_child(landmarks)
	add_child(deck)
	works.build()
	landmarks.build()
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/neva_solid.gdshader")
	deck.build(material)
	# Reflect the static skyline and works below the water plane. Reuse
	# the mesh buffers, without another viewport or duplicating shadows.
	var mirror := Transform3D(Basis.from_scale(Vector3(1,-1,1)),Vector3.ZERO)
	for group: Node3D in [works,landmarks]:
		for item: MeshInstance3D in group.find_children("*","MeshInstance3D",true,false):
			item.material_override = material
			if group == landmarks:
				item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var reflected := MeshInstance3D.new()
			reflected.mesh = item.mesh
			reflected.material_override = material
			reflected.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			reflected.transform = mirror * item.transform
			add_child(reflected)
	var river := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2(700.,2100.)
	var ripples := ShaderMaterial.new()
	ripples.shader = preload("res://scripts/neva_water.gdshader")
	# Composite after the contour pass, so submerged copies do not
	# receive a second, undistorted ink outline.
	ripples.render_priority = -119
	surface.material = ripples
	river.mesh = surface
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(river)

func viewpoint(stop: String) -> Vector4:
	match stop:
		"palace": return Vector4(Deck.BANK+8.,Deck.LEVEL,Deck.AXIS,90.)
		"works": return Vector4(-69.,Deck.LEVEL,Deck.AXIS,-59.)
		"mid": return Vector4(0.,Deck.LEVEL,Deck.AXIS,-90.)
		"strelka": return Vector4(-60.,Deck.LEVEL,Deck.AXIS,65.)
		_: return Vector4(-Deck.BANK-8.,Deck.LEVEL,Deck.AXIS,-90.)

func populate(crowd: Promenade) -> void:
	var start := Vector3(-Deck.BANK-5.,Deck.LEVEL,Deck.AXIS)
	var end := Vector3(Deck.BANK+5.,Deck.LEVEL,Deck.AXIS)
	var lane := Vector3.BACK*1.12
	crowd.add(Promenade.Style.ARTISAN,start+lane,end+lane,1.33,.047,3.)
	crowd.add(Promenade.Style.LADY,end-lane,start-lane,1.06,.22,4.)
	crowd.add(Promenade.Style.BOWLER,start+lane,end+lane,1.42,.51,3.)
	crowd.add(Promenade.Style.BLOUSE,end-lane,start-lane,1.18,.68,4.)
