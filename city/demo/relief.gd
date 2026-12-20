extends RefCounted

# A wall receives a small, single-channel contact map when the district loads.
# Every stamp comes from a placed module's projected bounds, including the
# detailed mouldings. Keep the shading even when those details switch LOD.
class Front:
	var frame: Transform3D
	var width: float
	var height: float
	var offset := Vector2.ZERO
	var stamps: Array[Rect2] = []
	var depths := PackedFloat32Array()

	func _init(transform: Transform3D, w: float, h: float) -> void:
		frame=transform
		width=w
		height=h

	# The generator splits long walls into bays from right to left, but a
	# single wall triangle may span all of them. Use one continuous chart.
	func extend(transform: Transform3D, w: float, h: float) -> bool:
		if frame.basis.z.dot(transform.basis.z)<.999999 or height!=h:
			return false
		var join := frame.origin-frame.basis.x*(width*.5)
		if join.distance_to(transform.origin+transform.basis.x*(w*.5))>.002:
			return false
		frame.origin-=frame.basis.x*(w*.5)
		width+=w
		return true

const GUTTER := 4
var fronts: Array[Front] = []
var current: Front
var right: float
var placements := {}
var density := 8.
var scale_uv := Vector2.ONE
var projector: Front

func start(frame: Transform3D,width: float,height: float) -> void:
	if not current or not current.extend(frame,width,height):
		current=Front.new(frame,width,height)
		fronts.append(current)
	# Positions relative to the right end stay valid if the chart grows.
	right=current.width-width*.5

func place(kind: String,x: float,y: float,sx: float,sy: float) -> void:
	if kind in ["base","stone","pier","drainpipe","stack","crown","sky","lantern"]:
		return
	if not placements.has(kind):
		placements[kind]=[]
	placements[kind].append([current,Vector2(x-right,y),Vector2(sx,sy)])

func model(kind: String,box: AABB) -> void:
	if not placements.has(kind):
		return
	var face := Rect2(box.position.x,box.position.y,box.size.x,box.size.y)
	var depth := clampf(maxf(box.end.z,-box.position.z),.14,.91)
	for item: Array in placements[kind]:
		var chart: Front=item[0]
		var position: Vector2=item[1]
		var size: Vector2=item[2]
		position.x+=chart.width
		chart.stamps.append(Rect2(position+face.position*size,face.size*size))
		chart.depths.append(depth)

# Shelf packing by height. Each front gets blank gutters so neighbouring
# facades cannot bleed into a window when viewed at a grazing angle.
func pack() -> Vector2i:
	var cursor := Vector2i(GUTTER,GUTTER)
	var row := 0
	var used := 0
	for chart: Front in fronts:
		var w := ceili(chart.width*density)+2*GUTTER
		var h := ceili(chart.height*density)+2*GUTTER
		if cursor.x+w>2048:
			cursor.x=GUTTER
			cursor.y+=row
			row=0
		chart.offset=Vector2(cursor+Vector2i(GUTTER,GUTTER))
		row=maxi(row,h)
		cursor.x+=w
		used=maxi(used,cursor.x)
	return Vector2i(maxi(used,8),cursor.y+row+GUTTER)

func texture() -> ImageTexture:
	placements.clear()
	fronts.sort_custom(func(a: Front,b: Front) -> bool: return a.height>b.height)
	var size := pack()
	while maxi(size.x,size.y)>2048 and density>1.:
		density-=1.
		size=pack()
	var image := Image.create(size.x,size.y,false,Image.FORMAT_R8)
	scale_uv=Vector2.ONE/Vector2(size)
	for chart: Front in fronts:
		var bounds := Rect2(Vector2.ZERO,Vector2(chart.width,chart.height))
		# Draw diffuse skirts first, contact cores last. Broad projecting
		# ledges obscure more of the sky below them than above.
		for band in 4:
			var tone := Color([.105,.28,.56,.91][band],0,0)
			for i in chart.stamps.size():
				var spread := (.075+chart.depths[i]*.66)*(1.-band*.28)
				var rect := chart.stamps[i].grow_individual(spread,spread*1.65,spread,spread*.54).intersection(bounds)
				if not rect.has_area(): continue
				var a := Vector2i((chart.offset+rect.position*density).round())
				var b := Vector2i((chart.offset+rect.end*density).round())
				image.fill_rect(Rect2i(a,b-a),tone)
		chart.stamps.clear()
		chart.depths.clear()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func uv(point: Vector3,normal: Vector3,first: bool) -> Vector2:
	# Select the same chart for all three corners, including portal cuts.
	if first:
		projector=null
		for chart: Front in fronts:
			if chart.frame.basis.z.dot(normal)<.9995: continue
			var delta := point-chart.frame.origin
			# Modules sit 4 cm proud of the source wall.
			if absf(delta.dot(chart.frame.basis.z)+.04)>.041: continue
			if absf(delta.dot(chart.frame.basis.x))>chart.width*.5+.04: continue
			projector=chart
			break
	if not projector: return Vector2.ZERO
	var local := (point-projector.frame.origin).dot(projector.frame.basis.x)+projector.width*.5
	var p := Vector2(clampf(local,0.,projector.width),clampf(point.y,0.,projector.height))
	return (projector.offset+p*density)*scale_uv
