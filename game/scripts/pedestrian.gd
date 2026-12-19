extends "res://scripts/walker.gd"

enum Style { BOWLER, LADY, ARTISAN, ELDER, BLOUSE }
const FABRICS := ["393344","76384a","45616b","766450","ede0bd"]
const TRIM := ["201f29","e1b779","302e33","453c35","395d58"]
var style: Style
var seated: bool

func _ready() -> void:
	var coat: String = FABRICS[style]
	var trim: String = TRIM[style]
	var skirt: bool = style in [Style.LADY,Style.BLOUSE]
	var worker: bool = style==Style.ARTISAN
	ball.radial_segments=8
	ball.rings=3
	add_child(chest)
	begin(chest)
	profile(0,0,[Vector4(-.1,.21,.17,0),Vector4(.12,.16 if skirt else .2,.145,0),
		Vector4(.38,.215,.16,.012),Vector4(.48,.2,.125,0),Vector4(.54,.075,.075,0)],coat)
	if skirt:
		profile(0,0,[Vector4(-.79,.31,.34,-.03),Vector4(-.74,.31,.34,-.03),
			Vector4(-.08,.23,.19,0),Vector4(.13,.167,.15,0)],trim if style==Style.BLOUSE else coat)
	elif not worker and not seated:
		profile(0,0,[Vector4(-.32,.245,.21,0),Vector4(.06,.202,.16,0)],coat)
	band(0,0,.065,.187 if skirt else .213,.116,.184 if skirt else .211,trim,10)
	for side: int in [-1,1]:
		beam(Vector3(side*.1,.5,.1),Vector3(0,.29,.175),.045,trim)
	piece(0,.5,.135,.11,.08,.065,"a44732" if worker else "eee2cc",2)
	for j in 3:
		piece(0,.16+.055*j,.17,.025,.025,.02,"cead73",2)
	piece(0,.64,.025,.22,.265,.235,SKIN,2)
	piece(0,.64,.144,.038,.049,.04,SKIN,2)
	for side: int in [-1,1]:
		piece(side*.043,.665,.134,.019,.016,.018,"34222a",2)
	piece(0,.682,-.045,.24,.21,.2,"d1bda3" if style==Style.ELDER else LEATHER,2)
	if worker:
		cap()
	elif skirt:
		piece(0,.65,-.13,.185,.17,.16,LEATHER,2)
		var brim: float = .61 if style==Style.LADY else .46
		piece(0,.726,0,brim,.036,brim,trim,1)
		piece(0,.79,0,.32,.14,.32,coat,1)
		piece(.16,.82,0,.13,.12,.13,"b25b44",2)
		if style==Style.LADY:
			beam(Vector3(.15,.81,0),Vector3(.24,1.,-.1),.05,"efe1be")
	else:
		piece(0,.614,.138,.125,.035,.038,LEATHER,2)
		if style==Style.ELDER:
			piece(0,.555,.112,.166,.183,.105,"d1bda3",2)
		piece(0,.724,0,.43 if style==Style.ELDER else .35,.03,.38,trim,1)
		piece(0,.75,0,.28,.26,.29,trim,2)
		band(0,0,.736,.145,.779,.141,coat,12)
	finish()
	for side: int in [-1,1]:
		var leg: Node3D = group(self,Vector3(side*.098,.943,0))
		hips.append(leg)
		begin(leg)
		if seated:
			piece(0,0,.21,.16,.17,.57,WOOL,2)
			leg.position.y=.615
		else:
			piece(0,-.224,0,.164,.55,.18,WOOL,2)
		var forward: float = .43 if seated else 0.
		var knee: float = 0. if seated else -.43
		piece(0,knee-.19,forward,.15,.46,.16,LEATHER if worker else WOOL,1)
		piece(0,knee-.45,forward+.06,.167,.126,.31,LEATHER,2)
		finish()
		var arm: Node3D = group(chest,Vector3(side*.228,.425,0))
		shoulders.append(arm)
		begin(arm)
		piece(0,-.233,.024,.15,.61,.173,coat,2,-.12,Vector3.RIGHT)
		piece(0,-.542,.07,.105,.15,.11,SKIN,2)
		if side==1 and style==Style.LADY:
			piece(0,-.68,.07,.14,.22,.245,LEATHER)
		finish()
	if seated:
		var seat := preload("res://district/lamps.gd").new()
		add_child(seat)
		seat.begin(seat)
		seat.bench(true)
		seat.finish()
	animate(0.,0.)

func animate(step: float,weight: float) -> void:
	var swing: float = sin(step)*weight
	chest.position.y=(.615 if seated else .943)+.028*swing*swing+.006*sin(clock*2.)
	chest.rotation.x=.14 if style==Style.ELDER else .025
	chest.rotation.y=.09*swing+.05*sin(clock)
	for i in 2:
		var stride_angle: float = swing*(.36 if i else -.36)
		hips[i].rotation.x=-stride_angle
		shoulders[i].rotation.x=-.74 if seated else stride_angle-.06
