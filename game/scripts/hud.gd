extends CanvasLayer

const Plan = preload("res://scripts/plan.gd")
signal camera_requested
signal car_requested
var car_mode := false
var can_board := false
var car_touches := {}
var district_mode := false
var island := false
var neva := false
var from_bolshoy := false
var path := PackedVector2Array()
var destination: Vector2
var outlines := [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
var chart: Control
var show_ring := false
var ring_center: Vector2
var map_yaw: float = 39
var touch: bool = false
var stick: Vector2
var running: bool = false
var pos: Vector2
var pad: int = -1
var sprint: int = -1
var label_time: float = 0
var canvas: Control = Control.new()
var places_trigger: Button
var ui_scale_override := 0.
var last_canvas_size := Vector2.ZERO

func ui_scale() -> float:
	if ui_scale_override>0.:
		return ui_scale_override
	if canvas.size.x<=0.:
		return 1.
	if OS.has_feature("web"):
		var window := JavaScriptBridge.get_interface("window")
		var css_width := float(window.innerWidth)
		if css_width>0.:
			return canvas.size.x/css_width
	if not touch:
		return 1.
	var window_size := DisplayServer.window_get_size()
	return canvas.size.x/float(window_size.x) if window_size.x>0 else 1.

func safe_inset() -> float:
	var scale := ui_scale()
	return clampf(minf(canvas.size.x,canvas.size.y)/scale*.09,32.,44.)*scale

func walk_center() -> Vector2:
	var scale := ui_scale()
	return Vector2(safe_inset()+92.*scale,canvas.size.y-safe_inset()-98.*scale)

func walk_run_rect() -> Rect2:
	var scale := ui_scale()
	var d := clampf(minf(canvas.size.x,canvas.size.y)/scale*.19,68.,84.)*scale
	return Rect2(Vector2(canvas.size.x-safe_inset()-d,canvas.size.y-safe_inset()-d),Vector2(d,d))

func walk_view_rect() -> Rect2:
	var run := walk_run_rect()
	return Rect2(run.position-Vector2(0,run.size.y+14.),run.size)

func car_button(index: int) -> Rect2:
	var size := canvas.size
	var scale := ui_scale()
	var inset := safe_inset()
	var d := clampf(minf(size.x,size.y)/scale*.19,68.,84.)*scale
	var y := size.y-inset-d
	var column_left := size.x-inset-d*2.-10.*scale
	match index:
		0: return Rect2(Vector2(inset,y),Vector2(d,d))
		1: return Rect2(Vector2(inset+d+10.*scale,y),Vector2(d,d))
		2: return Rect2(Vector2(size.x-inset-d,y),Vector2(d,d))
		3: return Rect2(Vector2(column_left,y),Vector2(d,d))
		4: return Rect2(Vector2(size.x-inset-d,y-d-10.*scale),Vector2(d,d))
		_:
			var top := maxf(inset+8.*scale,100.*scale)
			return Rect2(Vector2(size.x-inset-104.*scale,top),Vector2(104.*scale,58.*scale))

func car_action_at(point: Vector2) -> int:
	for i in 5:
		if car_button(i).has_point(point):
			return i
	return -1

func _ready() -> void:
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(draw_map)
	if district_mode:
		chart=Control.new()
		canvas.add_child(chart)
		chart.position=Vector2(24,24)
		chart.size=Vector2(156,156)
		chart.clip_contents=true
		chart.draw.connect(draw_frame)
		if OS.has_feature("web"):
			enable_places()

# The three playable areas are separate geographic extracts. Jumping between
# extracts is explicit and never triggered by arriving on a bank.
var places: GridContainer

func enable_places() -> void:
	var trigger := Button.new()
	trigger.flat = true
	trigger.focus_mode = Control.FOCUS_NONE
	trigger.position = Vector2(22,22)
	trigger.size = Vector2(408,160)
	trigger.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	trigger.pressed.connect(toggle_places)
	canvas.add_child(trigger)
	places_trigger=trigger
	canvas.resized.connect(adapt_places_layout)
	places = GridContainer.new()
	places.hide()
	canvas.add_child(places)
	for route: String in ["#start/4","#vo/4","#route/4","#neva/4","#route/4/bolshoy","#route/4/motor"]:
		var button := Button.new()
		button.text = {"#start/4":"Невский проспект","#vo/4":"Большой пр. В.О. · квартал","#neva/4":"Дворцовый мост","#route/4":"Стрелка · Казанский","#route/4/bolshoy":"Большой пр. · Казанский","#route/4/motor":"На авто до Казанского"}[route]
		button.custom_minimum_size = Vector2(356,68)
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_size_override("font_size",25)
		button.add_theme_color_override("font_color",Color("f6d29a"))
		for state: String in ["normal","hover","pressed"]:
			var panel := StyleBoxFlat.new()
			panel.bg_color = Color("101b2cee") if state=="normal" else Color("374353")
			button.add_theme_stylebox_override(state,panel)
		button.pressed.connect(go_to.bind(route))
		places.add_child(button)
	adapt_places_layout()

func toggle_places() -> void:
	places.visible = not places.visible

func adapt_places_layout() -> void:
	if places_trigger==null:
		return
	if last_canvas_size!=Vector2.ZERO and not last_canvas_size.is_equal_approx(canvas.size):
		clear_touches()
	last_canvas_size=canvas.size
	var scale := ui_scale()
	places_trigger.position=Vector2(22.,22.)*scale
	places_trigger.size=Vector2(408.,160.)*scale
	if touch and canvas.size.x<600.*scale:
		places_trigger.size.x=maxf(156.*scale,canvas.size.x-safe_inset()-136.*scale)
	if places:
		# Keep all six entries on short landscape screens.
		var compact := canvas.size.y<650.*scale and canvas.size.x>=748.*scale
		places.columns=2 if compact else 1
		places.position=Vector2(22.,160. if compact else 216.)*scale
		for button in places.get_children():
			button.custom_minimum_size=Vector2(356.,68.)*scale
			button.add_theme_font_size_override("font_size",roundi(25.*scale))
		places.reset_size()

func go_to(route: String) -> void:
	places.hide()
	JavaScriptBridge.get_interface("location").hash = route


func act() -> void:
	label_time = 2

func _process(dt: float) -> void:
	label_time -= dt
	canvas.queue_redraw()
	if district_mode:
		chart.queue_redraw()

func _input(e: InputEvent) -> void:
	if places and e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_M: toggle_places()
		if e.keycode==KEY_ESCAPE: places.hide()
	var size: Vector2 = canvas.size
	if e is InputEventScreenTouch:
		touch = true
		if not e.pressed or e.canceled:
			car_touches.erase(e.index)
			if pad==e.index:
				pad=-1
				stick=Vector2.ZERO
			if sprint==e.index:
				sprint=-1
				running=false
			get_viewport().set_input_as_handled()
			return
		elif places and places.visible and places.get_rect().has_point(e.position):
			# Menu buttons take priority over the controls underneath.
			return
		elif (can_board or car_mode) and car_button(5).has_point(e.position):
			car_touches.clear()
			pad=-1
			sprint=-1
			stick=Vector2.ZERO
			running=false
			car_requested.emit()
			get_viewport().set_input_as_handled()
			return
		if car_mode:
			if e.pressed:
				var action := car_action_at(e.position)
				if action>=0:
					car_touches[e.index]=action
					get_viewport().set_input_as_handled()
			return
		if e.pressed:
			var center := walk_center()
			var scale := ui_scale()
			if e.position.distance_to(center)<102.*scale:
				pad = e.index
				stick = ((e.position-center)/(67.*scale)).limit_length()
				get_viewport().set_input_as_handled()
			elif walk_run_rect().has_point(e.position):
				sprint = e.index
				running = true
				get_viewport().set_input_as_handled()
			elif walk_view_rect().has_point(e.position):
				if district_mode:
					camera_requested.emit()
				else:
					act()
				get_viewport().set_input_as_handled()
	if e is InputEventScreenDrag:
		if e.index==pad:
			stick = ((e.position-walk_center())/(67.*ui_scale())).limit_length()
			get_viewport().set_input_as_handled()
		elif car_touches.has(e.index):
			var action: int=car_touches[e.index]
			if not car_button(action).has_point(e.position):
				car_touches.erase(e.index)
			get_viewport().set_input_as_handled()

func car_drive() -> Vector2:
	if not car_mode:
		return Vector2.ZERO
	var actions := car_touches.values()
	return Vector2(float(1 in actions)-float(0 in actions),float(2 in actions)-float(3 in actions))

func car_brake() -> bool:
	return car_mode and 4 in car_touches.values()

func clear_touches() -> void:
	car_touches.clear()
	pad=-1
	sprint=-1
	stick=Vector2.ZERO
	running=false

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		clear_touches()

func draw_map() -> void:
	var ink: Color = Color("101b2cda")
	var gold: Color = Color("f6d29a")
	var font: Font = ThemeDB.fallback_font
	if district_mode:
		if show_ring:
			var radius := clampf(canvas.size.y*.033,24.,44.)
			canvas.draw_arc(ring_center,radius,0,TAU,64,ink,5.,true)
			canvas.draw_arc(ring_center,radius,0,TAU,64,gold,2.6,true)
		canvas.draw_rect(Rect2(22,22,160,160),gold)
		var trip := "Большой · Казанский" if from_bolshoy else "Стрелка · Казанский"
		var title_width := maxf(0.,minf(248.,canvas.size.x-198.-safe_inset()))
		canvas.draw_rect(Rect2(182,22,title_width,37),ink)
		if title_width>40.:
			canvas.draw_string(font,Vector2(190,47),trip if neva else ("Большой пр. В.О." if island else "Петербургъ · 1913"),0,title_width-10.,minf(18.,title_width/10.),gold)
		if places:
			canvas.draw_polyline(PackedVector2Array([Vector2(405,38),Vector2(412,45),Vector2(419,38)]),gold,2.,true)
		canvas.draw_string(font,Vector2(24,204),"© OpenStreetMap contributors · ODbL",0,-1,13,Color.WHITE)
		if not touch:
			canvas.draw_rect(Rect2(22,canvas.size.y-53,710,34),ink)
			canvas.draw_string(font,Vector2(35,canvas.size.y-30),"WASD  Ходьба     Shift  Бег     Q/E  Поворот     Колесо  Масштаб     1–5  Камера",0,-1,16,gold)
		draw_controls(ink,gold,font)
		return
	var c: Vector2 = Vector2(111,117)
	canvas.draw_circle(c,97,ink)
	canvas.draw_circle(c,91,Color("524942"))
	canvas.draw_arc(c,94,0,TAU,96,gold,2,true)
	canvas.draw_set_transform(c,deg_to_rad(map_yaw))
	for y: int in [14,48]:
		for i in range(-3,4):
			canvas.draw_rect(Rect2(Vector2(i*21-9,y),Vector2(18,12)),Color("352e2b"))
	canvas.draw_rect(Rect2(-89,-8,178,16),Color("a59882"))
	for side: int in [-1,1]:
		var start: float = PI if side<0 else PI*1.5
		canvas.draw_arc(Vector2(side*Plan.HALF_PORTICO,Plan.END_Z),Plan.RADIUS,start,start+Plan.SWEEP,24,gold,4)
	canvas.draw_line(Vector2(-18,Plan.PORTICO_Z),Vector2(18,Plan.PORTICO_Z),gold,4)
	canvas.draw_circle(Vector2(0,Plan.CENTRE_Z),9,gold)
	var marker: Vector2 = pos.limit_length(84)
	canvas.draw_circle(marker,7,ink)
	canvas.draw_circle(marker,5,gold)
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_string(font,c+Vector2.DOWN.rotated(deg_to_rad(map_yaw))*85+Vector2(-6,6),"N",0,-1,18,gold)
	canvas.draw_rect(Rect2(217,28,246,66),ink)
	canvas.draw_string(font,Vector2(233,54),"Санкт-Петербургъ, 1913",0,-1,17,gold)
	canvas.draw_string(font,Vector2(233,79),"Невский проспектъ",0,-1,17,Color.WHITE)
	if label_time>0:
		canvas.draw_rect(Rect2(24,230,260,42),ink)
		canvas.draw_string(font,Vector2(36,258),"Казанский соборъ · %d м" % roundi(pos.distance_to(Vector2(0,Plan.CENTRE_Z))),0,-1,18,gold)
	draw_controls(ink,gold,font)

func draw_controls(ink: Color,gold: Color,font: Font) -> void:
	if car_mode or can_board:
		if touch:
			if car_mode:
				for i in 6:
					if i<2:
						draw_touch_button(car_button(i),"",i in car_touches.values(),ink,gold,font)
						draw_arrow(car_button(i),i==0,ink,gold,i in car_touches.values())
					else:
						draw_touch_button(car_button(i),["","","Газ","Назад","Тормоз","Выйти"][i],i in car_touches.values(),ink,gold,font,i==5)
			else:
				draw_touch_button(car_button(5),"Сесть",false,ink,gold,font,true)
		else:
			var text := "W/S · газ/назад   A/D · руль   пробел · тормоз   F · выйти" if car_mode else "F · сесть в автомобиль"
			var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+24.
			var origin := Vector2((canvas.size.x-width)*.5,canvas.size.y-48.)
			canvas.draw_rect(Rect2(origin,Vector2(width,32)),ink)
			canvas.draw_string(font,origin+Vector2(12,22),text,0,-1,16,gold)
	if car_mode:
		return
	if touch:
		var center := walk_center()
		var scale := ui_scale()
		canvas.draw_circle(center,88.*scale,ink)
		canvas.draw_arc(center,87.*scale,0,TAU,64,gold,2.*scale,true)
		canvas.draw_colored_polygon(scaled_points(center,PackedVector2Array([Vector2(0,-76),Vector2(-12,-55),Vector2(12,-55)]),scale),gold)
		canvas.draw_colored_polygon(scaled_points(center,PackedVector2Array([Vector2(0,76),Vector2(-12,55),Vector2(12,55)]),scale),gold)
		canvas.draw_colored_polygon(scaled_points(center,PackedVector2Array([Vector2(-76,0),Vector2(-55,-12),Vector2(-55,12)]),scale),gold)
		canvas.draw_colored_polygon(scaled_points(center,PackedVector2Array([Vector2(76,0),Vector2(55,-12),Vector2(55,12)]),scale),gold)
		canvas.draw_circle(center+stick*67.*scale,26.*scale,gold)
		draw_touch_button(walk_run_rect(),"Бег",running,ink,gold,font)
		draw_touch_button(walk_view_rect(),"Вид",false,ink,gold,font)

func fit_touch_label(font: Font, label: String, width: float, size: int) -> int:
	while size>1 and font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size-=1
	return size

func draw_touch_button(rect: Rect2,label: String,active: bool,ink: Color,gold: Color,font: Font,emphasis: bool=false) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(gold,0.95) if active else ink
	style.border_color = gold
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.draw(canvas.get_canvas_item(),rect)
	var scale := ui_scale()
	var font_size := int((19 if rect.size.x<90.*scale else 17)*scale)
	if emphasis: font_size=int(18.*scale)
	var lines := label.split("\n")
	var width := rect.size.x-8.*scale
	for line in lines:
		font_size=fit_touch_label(font,line,width,font_size)
	var line_height := float(font_size+3.*scale)
	var top := rect.position.y+(rect.size.y-lines.size()*line_height)*.5+font_size
	var color := ink if active else Color.WHITE
	for i in lines.size():
		canvas.draw_string(font,Vector2(rect.position.x+4.*scale,top+i*line_height),lines[i],HORIZONTAL_ALIGNMENT_CENTER,width,font_size,color)

func scaled_points(center: Vector2,offsets: PackedVector2Array,scale: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for offset in offsets:
		points.append(center+offset*scale)
	return points

func draw_arrow(rect: Rect2,left: bool,ink: Color,gold: Color,active: bool) -> void:
	var scale := ui_scale()
	var direction := -1. if left else 1.
	var center := rect.get_center()
	var color := ink if active else Color.WHITE
	var shaft_start := center+Vector2(-10.*direction*scale,0.)
	var shaft_end := center+Vector2(18.*direction*scale,0.)
	canvas.draw_line(shaft_start,shaft_end,color,6.*scale,true)
	var tip := center+Vector2(23.*direction*scale,0.)
	canvas.draw_colored_polygon(scaled_points(tip,PackedVector2Array([Vector2.ZERO,Vector2(-16.*direction*scale,-14.*scale),Vector2(-16.*direction*scale,14.*scale)]),1.),color)

func draw_frame() -> void:
	chart.draw_rect(Rect2(Vector2.ZERO,chart.size),Color("202430ea"))
	var heading := deg_to_rad(map_yaw)
	chart.draw_set_transform(chart.size*.5-pos.rotated(heading),heading)
	for i: int in [2,0,1]:
		if not outlines[i].is_empty():
			chart.draw_multiline(outlines[i],[Color("eadbc4"),Color("72cbed"),Color("766f68")][i],1.45)
	if neva and path.size()>1:
		chart.draw_polyline(path,Color("d89e4a"),2.6,true)
		chart.draw_circle(path[0],4.,Color("ffcc83"))
		chart.draw_circle(path[-1],4.,Color("ffcc83"))
	if not island and not neva: chart.draw_circle(destination,5,Color("e4d7ae"))
	chart.draw_set_transform(Vector2.ZERO)
	chart.draw_circle(chart.size*.5,7,Color("211d1d"))
	chart.draw_circle(chart.size*.5,5,Color("ffb44c"))
