extends SceneTree

var failures := 0

func check(ok: bool,label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1

func touch(hud: CanvasLayer, id: int, point: Vector2, pressed: bool, canceled: bool=false) -> void:
	var event := InputEventScreenTouch.new()
	event.index=id
	event.position=point
	event.pressed=pressed
	event.canceled=canceled
	hud._input(event)

func drag(hud: CanvasLayer,id: int,point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index=id
	event.position=point
	hud._input(event)

func run() -> void:
	var hud := preload("res://scripts/hud.gd").new()
	hud.touch=true
	hud.district_mode=true
	hud.ui_scale_override=1.
	root.add_child(hud)
	if hud.places==null:
		hud.enable_places()
	hud.canvas.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	check(hud.places!=null and hud.places.get_child_count()==6,"Six routes including the motor journey are present")
	var nav_targets_ok := true
	for button in hud.places.get_children():
		nav_targets_ok=nav_targets_ok and button.custom_minimum_size.x>=44. and button.custom_minimum_size.y>=44.
	check(nav_targets_ok,"Route menu buttons have >=44px CSS hit areas")
	hud.toggle_places()
	check(hud.places.visible,"Route menu opens")
	hud.toggle_places()
	check(not hud.places.visible,"Route menu closes")
	var requested := [0]
	hud.car_requested.connect(func(): requested[0]+=1)
	for dimensions in [Vector2(375,667),Vector2(390,844),Vector2(844,390),Vector2(768,1024),Vector2(1024,768)]:
		hud.canvas.size=dimensions
		var valid := true
		for index in 6:
			var rect: Rect2=hud.car_button(index)
			valid=valid and rect.size.x>=44. and rect.size.y>=44.
			valid=valid and rect.position.x>=0. and rect.position.y>=0.
			valid=valid and rect.end.x<=dimensions.x and rect.end.y<=dimensions.y
		check(valid,"Car controls fit %dx%d with >=44px hit areas" % [int(dimensions.x),int(dimensions.y)])
		var inset: float=hud.safe_inset()
		var left_edge := hud.car_button(0).position.x
		var right_edge := hud.car_button(2).end.x
		check(left_edge>=inset-.1 and right_edge<=dimensions.x-inset+.1,
			"Car controls keep screen-edge inset %dx%d (%.1f, %.1f, inset %.1f)" % [int(dimensions.x),int(dimensions.y),left_edge,right_edge,inset])
		var controls_disjoint := true
		for left_index in 5:
			for right_index in range(left_index+1,6):
				if hud.car_button(left_index).intersects(hud.car_button(right_index)):
					controls_disjoint=false
		check(controls_disjoint,"Car touch targets do not overlap %dx%d" % [int(dimensions.x),int(dimensions.y)])
		var guide_width := minf(330.,dimensions.x)
		var guide := Rect2(Vector2(dimensions.x-guide_width-22.,22.),Vector2(guide_width,70.))
		check(not hud.car_button(5).intersects(guide),"Board/exit button clears route guidance %dx%d" % [int(dimensions.x),int(dimensions.y)])
		var navigation_trigger := Rect2(Vector2(22.,22.),Vector2(minf(408.,dimensions.x-22.),160.))
		if dimensions.x<600.:
			navigation_trigger.size.x=maxf(156.,dimensions.x-inset-136.)
		check(not hud.car_button(5).intersects(navigation_trigger),"Board/exit button clears route navigation target %dx%d" % [int(dimensions.x),int(dimensions.y)])
		var navigation_menu := Rect2(hud.places.position,hud.places.get_combined_minimum_size())
		check(navigation_menu.end.y<=dimensions.y,"All six menu entries fit vertically %dx%d" % [int(dimensions.x),int(dimensions.y)])
		var width := hud.car_button(4).size.x-8.
		var font := ThemeDB.fallback_font
		var size := hud.fit_touch_label(font,"Тормоз",width,19)
		check(font.get_string_size("Тормоз",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=width,"Brake label fits in full %dx%d" % [int(dimensions.x),int(dimensions.y)])
		check(not hud.car_button(5).intersects(navigation_menu),"Board/exit button clears open navigation menu %dx%d" % [int(dimensions.x),int(dimensions.y)])
		var held: Rect2=hud.car_button(2)
		var steer: Rect2=hud.car_button(0)
		hud.car_mode=true
		touch(hud,11,held.get_center(),true)
		touch(hud,12,steer.get_center(),true)
		check(hud.car_drive()==Vector2(-1,1),"Gas and steering work on two simultaneous fingers")
		touch(hud,11,held.get_center(),false)
		check(hud.car_drive()==Vector2(-1,0),"Releasing gas preserves the other finger's steering")
		drag(hud,12,Vector2(dimensions.x*.5,dimensions.y*.5))
		check(hud.car_drive()==Vector2.ZERO,"Dragging a held finger outside releases its control")
		var reverse: Rect2=hud.car_button(3)
		touch(hud,13,reverse.get_center(),true)
		check(hud.car_drive().y==-1. and not hud.car_brake(),"Reverse is distinct from brake")
		touch(hud,13,reverse.get_center(),false,true)
		check(hud.car_drive()==Vector2.ZERO,"Cancelled touch releases the held control")
		var brake: Rect2=hud.car_button(4)
		touch(hud,14,brake.get_center(),true)
		check(hud.car_drive()==Vector2.ZERO and hud.car_brake(),"Dedicated brake acts without reversing")
		touch(hud,14,brake.get_center(),false)
		touch(hud,18,hud.car_button(2).get_center(),true)
		touch(hud,19,hud.car_button(0).get_center(),true)
		check(hud.car_drive()==Vector2(-1,1),"Inputs are held before orientation change")
		hud.canvas.size=Vector2(dimensions.y,dimensions.x)
		check(hud.car_drive()==Vector2.ZERO and hud.car_touches.is_empty(),"Orientation change clears held car inputs")
		hud.canvas.size=dimensions
	var exit: Rect2=hud.car_button(5)
	touch(hud,15,exit.get_center(),true)
	check(requested[0]==1 and hud.car_touches.is_empty(),"Exit action clears held touches once")
	touch(hud,17,hud.car_button(2).get_center(),true)
	hud._notification(NOTIFICATION_APPLICATION_PAUSED)
	check(hud.car_touches.is_empty(),"Backgrounding clears car input")
	hud.car_mode=false
	var views := [0]
	hud.camera_requested.connect(func(): views[0]+=1)
	for viewport in [Vector2(390,844),Vector2(844,390),Vector2(768,1024),Vector2(1024,768)]:
		var scale := maxf(1280./viewport.x,720./viewport.y)
		hud.ui_scale_override=scale
		hud.canvas.size=(viewport*scale).round()
		check_walk(hud,views)
	hud.district_mode=false
	touch(hud,25,hud.canvas.size-Vector2(253,197),true)
	check(hud.label_time==2.,"Walk action outside district")
	quit(failures)

func check_walk(hud,views: Array) -> void:
	var size: Vector2=hud.canvas.size
	var center := Vector2(148,size.y-144)
	var run := size-Vector2(120,124)
	var view := size-Vector2(253,197)
	var before: int=views[0]
	touch(hud,21,center+Vector2(116,0),true)
	touch(hud,22,run+Vector2(0,68),true)
	touch(hud,23,view-Vector2(56,0),true)
	check(hud.pad==-1 and not hud.running and views[0]==before,"Walk radii exclude 116, 68 and 56")
	for id in [21,22,23]:
		touch(hud,id,center,false)
	touch(hud,21,center+Vector2(115,0),true)
	touch(hud,22,run+Vector2(0,67),true)
	touch(hud,23,view-Vector2(55,0),true)
	check(hud.stick==Vector2.RIGHT and hud.running and views[0]==before+1,"Walk, sprint and view inside original radii")
	touch(hud,23,view,false)
	drag(hud,21,center+Vector2(0,-39))
	drag(hud,22,center)
	check(hud.stick==Vector2(0,-.5) and hud.running,"Walk drag has 78-unit throw and follows its own finger")
	drag(hud,21,center+Vector2(180,0))
	touch(hud,22,run,false,true)
	check(hud.stick==Vector2.RIGHT and not hud.running,"Walk drag stays captured outside pad after sprint release")
	touch(hud,21,center,false)
	check(hud.pad==-1 and hud.stick==Vector2.ZERO,"Walk release recentres stick")
	touch(hud,21,center+Vector2(39,0),true)
	touch(hud,22,run,true)
	check(hud.stick==Vector2(.5,0) and hud.running,"Walk press and sprint work together")
	touch(hud,21,center,false)
	check(hud.stick==Vector2.ZERO and hud.running,"Walk release preserves sprint")
	touch(hud,22,run,false)

func _initialize() -> void:
	call_deferred("run")
