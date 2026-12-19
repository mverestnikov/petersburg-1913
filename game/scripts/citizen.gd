extends Node3D

const BASE = preload("res://assets/citizens/0.glb")
static var library: AnimationLibrary
static var fabrics := {}
var outfit := 0
var seated := false
var occluded: ShaderMaterial
var tree := AnimationTree.new()
var skeleton: Skeleton3D
var blend := 0.
var cadence := 1.

func _ready() -> void:
	var rig := (load("res://assets/citizens/%d.glb"%outfit) as PackedScene).instantiate()
	if not library:
		var source := BASE.instantiate()
		library=source.get_node("AnimationPlayer").get_animation_library("")
		source.free()
	if outfit:
		var player := AnimationPlayer.new()
		player.name="AnimationPlayer"
		player.add_animation_library("",library)
		rig.add_child(player)
	add_child(rig)
	if outfit in [2,5]: rig.position.y=-.018
	if seated: rig.position.z=-.09
	skeleton=rig.get_node("Armature/Skeleton3D")
	var mesh: MeshInstance3D=skeleton.get_node("Tailored")
	if outfit:
		mesh.lod_bias=.55
		if not fabrics.has(outfit):
			fabrics[outfit]=make_fabric()
		mesh.material_override=fabrics[outfit]
	else:
		mesh.material_override=make_fabric()
	var space := AnimationNodeBlendSpace1D.new()
	space.min_space=0.
	space.max_space=2.
	space.sync=true
	var clips := ["Idle","Walk","Sprint"]
	if outfit: clips=["Idle","Walk_Formal" if outfit in [1,2,4,5] else "Walk"]
	if seated: clips=["Sitting_Idle"]
	for clip in clips:
		var node := AnimationNodeAnimation.new()
		node.animation=clip
		space.add_blend_point(node,space.get_blend_point_count(),-1,clip)
	rig.add_child(tree)
	tree.anim_player="../AnimationPlayer"
	tree.tree_root=space
	tree.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.active=true
	tree.advance(0.)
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

func move_pose(speed: float, turn: float, dt: float) -> void:
	if seated:
		tree.advance(dt)
		return
	var target := smoothstep(.01,.9,speed)+smoothstep(2.,4.7,speed)
	# Shift weight into a short walking step during a turn in place.
	if speed<.2: target=maxf(target,.40*smoothstep(.15,1.3,absf(turn)))
	blend=move_toward(blend,target,dt*6.)
	tree.set("parameters/blend_position",blend)
	cadence=lerpf(1.,clampf(speed/1.04,.8,1.8),minf(blend,1.))
	cadence=lerpf(cadence,clampf(speed/6.7,.72,1.25),maxf(0.,blend-1.))
	tree.advance(dt*cadence)

func make_fabric() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo=true
	paint.albedo_texture=load("res://assets/citizens/%d.jpg"%outfit)
	paint.roughness=.92
	if not outfit:
		occluded=ShaderMaterial.new()
		occluded.shader=preload("res://scripts/occluded.gdshader")
		paint.next_pass=occluded
	paint.emission_enabled=true
	paint.emission=Color("151924")
	return paint
