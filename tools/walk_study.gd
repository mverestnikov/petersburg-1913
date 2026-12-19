# Run with --resolution 1080x540 --fixed-fps 60 --script ../tools/walk_study.gd -- /tmp/steps
extends SceneTree

func _initialize() -> void:
	await process_frame
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var folder := OS.get_cmdline_user_args()[0]
	var world := Node3D.new()
	root.add_child(world)
	var actor := preload("res://scripts/citizen.gd").new()
	world.add_child(actor)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-52,35,0)
	sun.light_energy=.78
	sun.shadow_enabled=true
	sun.shadow_opacity=.55
	world.add_child(sun)
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("c4d2df")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.57
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size=Vector2(45,45)
	var mat := ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
 vec2 d=abs(fract(pos.xz*2.+.5)-.5)/fwidth(pos.xz*2.);
 ALBEDO=mix(vec3(.22,.25,.28),vec3(.36,.39,.42),smoothstep(.0,1.3,min(d.x,d.y)));
}
"""
	floor_mesh.material=mat
	var ground := MeshInstance3D.new()
	ground.mesh=floor_mesh
	world.add_child(ground)
	var cameras: Array[Camera3D]=[]
	for side in [Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]:
		var panel := SubViewportContainer.new()
		panel.position.x=cameras.size()*360
		root.add_child(panel)
		var view := SubViewport.new()
		view.size=Vector2i(360,540)
		view.world_3d=root.world_3d
		view.msaa_3d=Viewport.MSAA_2X
		panel.add_child(view)
		var cam := Camera3D.new()
		view.add_child(cam)
		cam.environment=env
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		cam.size=2.19
		cam.position=side*5.+Vector3.UP*1.35
		cam.look_at(Vector3.UP*.92)
		cameras.append(cam)
	actor.tree.set("parameters/blend_position",1.)
	actor.tree.advance(0.)
	for frame in 143:
		if frame:
			actor.tree.advance(1./60)
		actor.position.z=frame*actor.WALK_METRES_PER_SECOND/60
		for cam in cameras:
			cam.position.z=actor.position.z+cam.basis.z.z*5.
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder+"/%03d.png"%frame)
	quit()
