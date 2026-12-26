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
var places: VBoxContainer

func enable_places() -> void:
	var trigger := Button.new()
	trigger.flat = true
	trigger.focus_mode = Control.FOCUS_NONE
	trigger.position = Vector2(22,22)
	trigger.size = Vector2(408,160)
	trigger.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	trigger.pressed.connect(toggle_places)
	canvas.add_child(trigger)
	places = VBoxContainer.new()
	places.position = Vector2(22,216)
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

func toggle_places() -> void:
	places.visible = not places.visible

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
	var center: Vector2 = Vector2(148,size.y-144)
	if e is InputEventScreenTouch:
		touch = true
		if not e.pressed:
			car_touches.erase(e.index)
		elif (can_board or car_mode) and car_button(4).has_point(e.position):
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
				for i in 4:
					if car_button(i).has_point(e.position):
						car_touches[e.index]=i
			return
		if e.pressed:
			if e.position.distance_to(center)<116:
				pad = e.index
				stick = ((e.position-center)/78).limit_length()
			elif e.position.distance_to(size-Vector2(120,124))<68:
				sprint = e.index
				running = true
			elif e.position.distance_to(size-Vector2(253,197))<56:
				if district_mode:
					camera_requested.emit()
				else:
					act()
		else:
			if pad==e.index:
				pad = -1
				stick = Vector2.ZERO
			if sprint==e.index:
				sprint = -1
				running = false
	if e is InputEventScreenDrag and e.index==pad:
		stick = ((e.position-center)/78).limit_length()

func car_button(index: int) -> Rect2:
	var x := canvas.size.x
	var y := canvas.size.y
	var positions := [Vector2(16,y-70),Vector2(94,y-70),Vector2(x-170,y-70),
		Vector2(x-92,y-70),Vector2(x*.5-56,y-70)]
	return Rect2(positions[index],Vector2(112 if index==4 else 74,54))

func car_drive() -> Vector2:
	if not car_mode:
		return Vector2.ZERO
	var actions := car_touches.values()
	return Vector2(float(1 in actions)-float(0 in actions),float(2 in actions)-float(3 in actions))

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
		canvas.draw_rect(Rect2(182,22,248,37),ink)
		var trip := "Большой · Казанский" if from_bolshoy else "Стрелка · Казанский"
		canvas.draw_string(font,Vector2(196,47),trip if neva else ("Большой пр. В.О." if island else "Петербургъ  ·  1913"),0,-1,18,gold)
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
			for i in range(0 if car_mode else 4,5):
				var rect := car_button(i)
				var text: String = ["←","→","Газ","Назад","Выйти" if car_mode else "Сесть"][i]
				canvas.draw_rect(rect,gold if i in car_touches.values() else ink)
				canvas.draw_string(font,rect.position+Vector2(0,34),text,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,17,Color.WHITE)
		else:
			var text := "W/S · газ/назад   A/D · руль   пробел · тормоз   F · выйти" if car_mode else "F · сесть в автомобиль"
			var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+24.
			var origin := Vector2((canvas.size.x-width)*.5,canvas.size.y-48.)
			canvas.draw_rect(Rect2(origin,Vector2(width,32)),ink)
			canvas.draw_string(font,origin+Vector2(12,22),text,0,-1,16,gold)
	if car_mode:
		return
	if touch:
		var center: Vector2 = Vector2(148,canvas.size.y-144)
		canvas.draw_circle(center,96,ink)
		canvas.draw_circle(center+stick*78,32,gold)
		for i in 2:
			var p: Vector2 = canvas.size-(Vector2(120,124) if i==0 else Vector2(253,197))
			canvas.draw_circle(p,62-i*10,ink)
			canvas.draw_string(font,p+Vector2(-55,9),"Бег" if i==0 else ("Вид" if district_mode else "E"),HORIZONTAL_ALIGNMENT_CENTER,110,26,gold)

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
