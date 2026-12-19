extends Node3D

# Measured displacement of CMU 07_03 after scaling to the target legs.
const WALK_METRES_PER_SECOND := 1.361702519 / 1.1916619
static var libraries := {}
var library: AnimationLibrary
static var fabrics := {}
var outfit := 0
var seated := false
var occluded: ShaderMaterial
var tree := AnimationTree.new()
var skeleton: Skeleton3D
var blend := 0.
var cadence := 1.
var walk_speed := WALK_METRES_PER_SECOND

func _ready() -> void:
	var rig := (load("res://assets/citizens/%d.glb"%outfit) as PackedScene).instantiate()
	# One shared library per bind pose. Slots 0 and 2 carry the clips.
	var source_slot := 2 if outfit in [2,5] else 0
	if not libraries.has(source_slot):
		var source := (load("res://assets/citizens/%d.glb"%source_slot) as PackedScene).instantiate()
		libraries[source_slot]=source.get_node("AnimationPlayer").get_animation_library("")
		source.free()
	library=libraries[source_slot]
	if outfit!=source_slot:
		var player := AnimationPlayer.new()
		player.name="AnimationPlayer"
		player.add_animation_library("",library)
		rig.add_child(player)
	add_child(rig)
	if seated: rig.position.z=-.09
	skeleton=rig.get_node("Armature/Skeleton3D")
	# Match distance per capture cycle to this skeleton's leg length.
	var leg_length := 0.
	for joint in ["calf_l","foot_l"]:
		leg_length += skeleton.get_bone_rest(skeleton.find_bone(joint)).origin.length()
	walk_speed=WALK_METRES_PER_SECOND*leg_length/.88758841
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
	if outfit: clips=["Idle","Walk"]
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

func move_pose(speed: float, _turn: float, dt: float) -> void:
	if seated:
		tree.advance(dt)
		return
	var target := smoothstep(.01,.8,speed)+smoothstep(2.,4.7,speed)
	blend=move_toward(blend,target,dt*6.)
	tree.set("parameters/blend_position",blend)
	cadence=lerpf(1.,clampf(speed/walk_speed,.65,1.8),minf(blend,1.))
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
