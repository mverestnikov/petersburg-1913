extends "res://geometry.gd"
const DARK := "293838"
const lanterns := true

func lamp(x: float,z: float) -> void:
	var node: Node3D = group(self,Vector3(x,0,z),true)
	solid(node,Vector3(0,3,0),Vector3(.45,6,.45))
	begin(node)
	piece(0,3.35,0,.14,6.7,.14,DARK,1)
	piece(0,.48,0,.42,.96,.42,DARK,1)
	piece(0,4.6,0,1.96,.11,.11,DARK)
	for s: int in [-1,1]:
		piece(s*.89,5.48,0,.7,.21,.7,DARK,1)
		piece(s*.89,5.69,0,.18,.32,.18,DARK,1)
		for j: int in [-1,1]:
			piece(s*.89+j*.27,5,0,.052,.85,.05,DARK)
	finish()
	if lanterns:
		begin(node)
		for s: int in [-1,1]:
			piece(s*.89,5,0,.58,.82,.58,"fff0af",2)
		var m: StandardMaterial3D = paint.duplicate()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		finish().material_override = m
