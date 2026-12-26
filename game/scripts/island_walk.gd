extends Node3D

const District = preload("res://district/main.gd")
var island := District.new()
var record: Dictionary
var points := PackedVector2Array()
var motor := PackedVector2Array()
var motor_labels: Dictionary
var motor_stops: Dictionary
var labels: Dictionary
var stops: Dictionary
var link := District.new()

func _ready() -> void:
	record = JSON.parse_string(FileAccess.get_file_as_string("res://district/island_walk.json.bin"))
	for p: Array in record.points:
		points.append(Vector2(p[0],p[1]))
	for p: Array in record.motor:
		motor.append(Vector2(p[0],p[1]))
	for key: String in record.motor_stops:
		var index: int = record.motor_stops[key][0]
		motor_stops[key] = index
		motor_labels[index] = record.motor_stops[key][1]
	for key: String in record.stops:
		var index: int = record.stops[key][0]
		stops[key] = index
		labels[index] = record.stops[key][1]
	island.attached_crop = true
	island.playable = true
	island.prefix = "vo_"
	island.position = Vector3(record.offset[0],0,record.offset[1])
	add_child(island)
	link.attached_crop = true
	link.playable = true
	link.prefix = "link_"
	link.position = Vector3(record.center[0],0,record.center[1])
	add_child(link)
