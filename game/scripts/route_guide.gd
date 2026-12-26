extends Control

# Distances are measured along the walk, including the turns at the bridge.
const INK := Color("101b2cda")
const GOLD := Color("f6d29a")
const TURN_BACK := 4.0
const ARRIVAL := 3.0
const DETOUR := 10.0

var _path := Curve2D.new()
var _stops := PackedFloat32Array()
var _names := PackedStringArray()
var route := PackedVector2Array()
var _exits := PackedVector2Array()
var _return_names := PackedStringArray()
var _return_exits := PackedVector2Array()
var _arrived := false
var _direction := 0
var _furthest := 0.0
var _bearing := Vector2.ZERO
var _title := ""
var _detail := ""

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func configure(points: PackedVector2Array, labels: Dictionary, exits := PackedVector2Array(),
		return_labels := {}, return_exits := PackedVector2Array()) -> void:
	route = points
	_exits = exits
	_return_exits = return_exits
	_return_names.clear()
	_arrived = false
	_path.clear_points()
	_stops.clear()
	_names.clear()
	_direction = 0
	_title = ""
	var distance := 0.0
	for i in points.size():
		if i > 0:
			distance += points[i-1].distance_to(points[i])
		if i == 0 or points[i-1] != points[i]:
			_path.add_point(points[i])
		if labels.has(i) or i == 0 or i == points.size()-1:
			_stops.append(distance)
			_names.append(labels.get(i, "Старт" if i == 0 else "Финиш"))
			_return_names.append(return_labels.get(i,_names[-1]))
	queue_redraw()

func update_walk(pos: Vector2, map_yaw: float, driving := false) -> void:
	if _path.point_count < 2:
		return
	var length := _path.get_baked_length()
	var along := _path.get_closest_offset(pos)
	var nearest := _path.sample_baked(along)
	var offset := pos.distance_to(nearest)
	if _direction == 0:
		_direction = -1 if along > length - ARRIVAL else 1
		_furthest = along
	elif _arrived and not _exits.is_empty() and offset <= DETOUR:
		# Start the return trip only after visiting the destination.
		var backtrack := length-along if _direction>0 else along
		if backtrack>TURN_BACK:
			_direction *= -1
			_arrived = false
	elif offset <= DETOUR and _exits.is_empty():
		# The motor itinerary has a fixed destination. Reversing out of a
		# turn or walking back to a car must not change it.
		var advance := (along-_furthest)*_direction
		if advance <= -TURN_BACK:
			_direction *= -1
			_furthest = along
		elif advance > 0.0:
			_furthest = along

	if driving:
		# Coasting from 8 m/s takes 10 m. Keep the prompt until the
		# driver is on foot, including after passing the stop marker.
		var exits := _exits if _direction>0 else _return_exits
		for stop in exits:
			if pos.distance_to(stop)<14.:
				_title = "Отпустите газ"
				_detail = "Остановитесь и выйдите"
				_bearing = Vector2.ZERO
				queue_redraw()
				return
	var names := _names if _direction>0 else _return_names
	var remaining := length-along if _direction > 0 else along
	var finish := _names.size()-1 if _direction > 0 else 0
	if offset > DETOUR:
		_title = "К маршруту"
		_detail = "До пути %d м" % ceili(offset)
		_bearing = pos.direction_to(nearest)
	elif remaining <= ARRIVAL and offset <= ARRIVAL:
		_arrived = true
		_title = names[finish]
		_detail = "Вы на месте"
		_bearing = Vector2.ZERO
	else:
		# Skip the stop within reach and point to the following one.
		var next := mini(_stops.bsearch(along+ARRIVAL,false),finish)
		if _direction < 0:
			next = maxi(_stops.bsearch(along-ARRIVAL)-1,0)
		_title = names[next]
		var lookahead := 12. if driving else 6.
		var ahead := _path.sample_baked(clampf(along+lookahead*_direction,0.,length))
		_bearing = pos.direction_to(ahead)
		_detail = "До цели %d м" % ceili(maxf(remaining,offset))
		if next != finish:
			_detail = "%d м   ·   " % ceili(absf(_stops[next]-along)) + _detail.to_lower()
	_bearing = _bearing.rotated(deg_to_rad(map_yaw))
	queue_redraw()

func _draw() -> void:
	if _title.is_empty():
		return
	var font := ThemeDB.fallback_font
	var width := clampf(font.get_string_size(_title,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+82.,330.,size.x-436.)
	var corner := Vector2(size.x-width-22.,22.)
	draw_rect(Rect2(corner,Vector2(width,70.)),INK)
	draw_string(font,corner+Vector2(66,29),_title,HORIZONTAL_ALIGNMENT_LEFT,width-76.,21,GOLD)
	draw_string(font,corner+Vector2(66,54),_detail,HORIZONTAL_ALIGNMENT_LEFT,width-76.,17,Color.WHITE)
	var centre := corner+Vector2(34,35)
	draw_arc(centre,20.,0.,TAU,48,GOLD,1.4,true)
	if _bearing.is_zero_approx():
		draw_polyline(PackedVector2Array([centre+Vector2(-10,0),centre+Vector2(-3,7),centre+Vector2(10,-7)]),GOLD,3.,true)
	else:
		draw_set_transform(centre,Vector2.UP.angle_to(_bearing))
		draw_colored_polygon(PackedVector2Array([Vector2(0,-14),Vector2(10,10),Vector2(0,5),Vector2(-10,10)]),GOLD)
