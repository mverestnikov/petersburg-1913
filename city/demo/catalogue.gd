extends "res://main.gd"

const MODULES := preload("res://modules.gd")
const WIDTHS := [29.,30.,26.,30.,31.,29.]
const FLOORS := [3,5,5,4,4,5]
var caption := Label.new()

func _ready() -> void:
	span=280
	var library := MODULES.new()
	add_child(library)
	library.begin(self)
	library.piece(0,-.17,0,260,.32,75,"aaa09b")
	for i in 6:
		var width: float = WIDTHS[i]
		var floors: int = FLOORS[i]
		var h := floors*3.8
		var x := (i-3)*34.
		library.piece(x,h/2.,-7,width,h,14,MODULES.PALETTE[i])
		library.piece(x,.16,-6.98,width+.06,.32,14.04,"8c857c")
		# Show a return facade on the exposed gable.
		var flank := Transform3D(Basis(Vector3.UP,PI/2),Vector3(x+width/2.,0,-7))
		library.compose(flank,14,h,floors,i if i!=5 else 1,1)
		library.piece(x,.06,2,width+.5,.13,5,"c7b49e")
		for side in [-1,1]:
			library.piece(x,h+1.46,-7+side*3.5,width+.22,.29,7.83,"656c73d2",0,side*.4,Vector3.RIGHT)
		library.compose(Transform3D(Basis.IDENTITY,Vector3(x,0,0)),width,h,floors,i,3,1 if i==5 else 0)
	library.finish().material_override=library.surface
	library.flush()
	lighting()
	add_child(camera)
	add_child(caption)
	caption.add_theme_stylebox_override("normal",panel())
	caption.position=Vector2(24,646)
	view(1)
	print("City ready")

func view(index: int) -> void:
	var i := clampi(index-1,0,5)
	var x := (i-3)*34.
	camera.position=Vector3(x+8,1.71,28.5 if i==5 else 23.8)
	camera.fov=57
	camera.look_at(Vector3(x,11.76 if i==5 else 1.86*FLOORS[i],0))
	caption.text="   %02d    /    %s   " % [i+1,MODULES.NAMES[i]]
