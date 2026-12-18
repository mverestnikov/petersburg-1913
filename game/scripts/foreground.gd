extends RefCounted

# Per-instance selection for tiled street props. All instances of a model
# share its triangle query and texture. Only blockers need another draw.
class Model:
	var mesh: Mesh
	var triangles: TriangleMesh
	var box: AABB
	var pillar: bool
	var arrays: Array

	func _init(source: Mesh,is_pillar: bool) -> void:
		pillar=is_pillar
		mesh=source
		box=source.get_aabb()
		triangles=source.generate_triangle_mesh()
		arrays=source.surface_get_arrays(0)

	func blocks(a: Vector3,b: Vector3,atlas: Image) -> bool:
		if box.intersects_segment(a,b)==null: return false
		if pillar:
			# The near plane can cross a shaft, leaving no front-facing hit.
			return box.has_point(a) or not triangles.intersect_segment(a,b).is_empty()
		var forward := a.direction_to(b)
		for step in 24:
			var hit := triangles.intersect_segment(a,b)
			if hit.is_empty(): return false
			var index: int=hit.face_index*3
			var ids: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
			var i := ids[index]
			var colors: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
			if colors[i].a>=.55: return true
			# Test actual leaf coverage, skipping transparent card corners.
			var j := ids[index+1]
			var k := ids[index+2]
			var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
			var weights := Geometry3D.get_triangle_barycentric_coords(hit.position,vertices[i],vertices[j],vertices[k])
			var texel := (uv[i]*weights.x+uv[j]*weights.y+uv[k]*weights.z)*Vector2(atlas.get_size())
			if atlas.get_pixelv(Vector2i(texel)).a>=.34: return true
			a=hit.position+forward*.002
			if (b-a).dot(forward)<=0.: return false
		return false

class Prop:
	var batch: MultiMeshInstance3D
	var index: int
	var model: Model
	var world: Transform3D
	var inverse: Transform3D
	var bounds: AABB
	var overlay: MeshInstance3D
	var amount := 0.
	var hold := 0.

	func _init(node: MultiMeshInstance3D,id: int,local: Transform3D,source: Model) -> void:
		batch=node
		index=id
		model=source
		world=batch.global_transform*local
		inverse=world.affine_inverse()
		bounds=world*model.box

	func fade(value: float) -> void:
		amount=value
		if amount<=0.:
			batch.multimesh.set_instance_custom_data(index,Color(0,0,0,0))
			overlay.queue_free()
			overlay=null
			return
		if not overlay:
			overlay=MeshInstance3D.new()
			overlay.mesh=model.mesh
			overlay.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := ShaderMaterial.new()
			if model.pillar:
				mat.shader=preload("res://scripts/faded_column.gdshader")
			else:
				mat.shader=preload("res://scripts/faded_prop.gdshader")
				var source := model.mesh.surface_get_material(0) as ShaderMaterial
				for key in ["foliage","posters","masonry"]:
					mat.set_shader_parameter(key,source.get_shader_parameter(key))
			overlay.material_override=mat
			batch.add_child(overlay)
			overlay.global_transform=world
			batch.multimesh.set_instance_custom_data(index,Color(1,0,0,0))
		(overlay.material_override as ShaderMaterial).set_shader_parameter("opacity",1.-(.80 if model.pillar else .67)*smoothstep(0.,1.,amount))

var props: Array[Prop]=[]
var atlas: Image=preload("res://district/foliage.png").get_image()

func setup(batches: Dictionary[MultiMeshInstance3D, Array]) -> void:
	var models := {}
	for batch in batches:
		var mesh := batch.multimesh.mesh
		if not models.has(mesh): models[mesh]=Model.new(mesh,batch.material_override != null and batch.material_override.get_shader_parameter("cathedral")==true)
		for i in batch.multimesh.instance_count:
			props.append(Prop.new(batch,i,batches[batch][i],models[mesh]))

func update(eye: Vector3,feet: Vector3,dt: float) -> void:
	var area := AABB(eye,Vector3.ZERO).expand(feet).expand(feet+Vector3.UP*1.78)
	for prop in props:
		if prop.bounds.intersects(area):
			var a := prop.inverse*eye
			for h: float in [1.24,1.63,.8,.36]:
				if prop.model.blocks(a,prop.inverse*(feet+Vector3.UP*h),atlas):
					prop.hold=.09
					break
		if prop.hold>0.:
			prop.hold-=dt
			prop.fade(minf(1.,prop.amount+dt*6.))
		elif prop.amount>0.:
			prop.fade(maxf(0.,prop.amount-dt*4.))
