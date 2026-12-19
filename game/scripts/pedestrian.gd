extends "res://scripts/walker.gd"

enum Style { BOWLER, LADY, ARTISAN, ELDER, BLOUSE }
const FABRICS := ["393344","76384a","45616b","766450","ede0bd"]
const TRIM := ["201f29","e1b779","302e33","453c35","395d58"]
var style: Style

func _ready() -> void:
	player_model=false
	skirt=style in [Style.LADY,Style.BLOUSE]
	beard=style==Style.ELDER
	if beard:
		hair="c6b7a0"
	jacket=FABRICS[style]
	trousers=TRIM[style] if skirt or style==Style.ARTISAN else WOOL
	super()
	if skirt or (not seated and style!=Style.ARTISAN):
		begin(hem)
		var length: float = .808 if skirt else (.44 if beard else .314)
		var width: float = .315 if skirt else .252
		var cloth: String = TRIM[style] if style==Style.BLOUSE else jacket
		profile(0,0,[Vector4(-length,width,width+.025,-.023),
			Vector4(-length+.04,width-.005,width+.02,-.021),
			Vector4(-length*.48,.244,.232,-.016),Vector4(-.075,.214,.17,-.008),
			Vector4(.125,.163 if skirt else .189,.143,0)],cloth,0,.054 if skirt else .019)
		finish()
		hem.position.y=.985
	if seated:
		var seat := preload("res://district/lamps.gd").new()
		add_child(seat)
		seat.begin(seat)
		seat.bench(true)
		seat.finish()

func suit() -> void:
	var trim: String = TRIM[style]
	var waist: float = .151 if skirt else .184
	profile(0,0,[Vector4(-.125,.213,.167,0),Vector4(.045,.19,.152,0),
		Vector4(.129,waist,.136,0),Vector4(.234,waist+.012,.145,.005),
		Vector4(.351,.204,.161,.015),Vector4(.416,.216,.139,0),
		Vector4(.464,.19,.123,0),Vector4(.527,.081,.077,0)],jacket)
	profile(0,0,[Vector4(.076,waist+.032,.169,0),Vector4(.126,waist+.02,.156,0)],trim)
	band(0,0,.49,.104,.561,.086,"f4e6cf",14)
	for side: int in [-1,1]:
		panel(trim,[Vector3(0,.244,.162),Vector3(side*.14,.419,.121),
			Vector3(side*.089,.43,.144),Vector3(side*.115,.463,.123),Vector3(side*.073,.529,.1)])
		panel("ede2cc",[Vector3(0,.345,.183),Vector3(side*.076,.511,.121),Vector3(0,.53,.119)])
		if skirt:
			piece(side*.054,.49,.145,.114,.056,.057,trim,2,side*.31)
	piece(0,.497,.132,.054,.061,.05,"a84736",2)
	for j in 3:
		piece(0,.159+.057*j,.158+j*.005,.022,.022,.019,"cead73",2)

func cap() -> void:
	var trim: String = TRIM[style]
	if style==Style.ARTISAN:
		super()
		return
	var brim: float = .29 if style==Style.LADY else (.227 if skirt or beard else .173)
	if skirt:
		piece(0,.661,-.128,.176,.154,.161,hair,2)
	profile(0,0,[Vector4(.713,.103,.121,0),Vector4(.72,brim,brim+.011,0),
		Vector4(.735,brim,brim+.01,0),Vector4(.739,.117,.13,0)],trim)
	profile(0,0,[Vector4(.731,.126,.136,0),Vector4(.783,.122,.133,0),
		Vector4(.829,.111,.122,0),Vector4(.849,.085,.091,0),
		Vector4(.855 if skirt else .873,.001,.001,0)],jacket if skirt else trim)
	band(0,0,.739,.14,.771,.137,trim if skirt else jacket,18)
	if skirt:
		for j in 5:
			piece(.132,.78+.035*sin(j*1.25),.035*cos(j*1.25),.059,.067,.066,"b25b44",2)
		if style==Style.LADY:
			piece(.164,.865,-.078,.046,.241,.072,"ebd4ab",2,.66,Vector3.RIGHT)
