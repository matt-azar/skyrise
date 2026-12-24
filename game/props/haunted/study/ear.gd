class_name HauntedStudyEar
extends Prop
## Adelaide's ear trumpet, held to the wall of the elevator shaft by a bracket.
## The builders can still be heard in it.

var _site: AudioStreamPlayer3D
var _station: PropStation
var _count := 0


func _ready() -> void:
	_site = loop("loop_haunted_study_site", Vector3(0, 0, 0.3), -40.0, 9.0)
	_station = station("Listen at the wall", "[Esc]  Step back", Vector3(0.24, 0.24, 0.36), Vector3(0, 0, 0.18), Vector3(0.12, 0.02, 0.46), Vector3(-0.3, -0.03, 0.0))
	_station.began.connect(_listen)
	_station.finished.connect(func() -> void:
		var out := create_tween()
		out.tween_property(_site, ^"volume_db", -50.0, 0.7)
		out.tween_callback(_site.stop))


func _listen() -> void:
	_site.volume_db = -40.0
	_site.play()
	create_tween().tween_property(_site, ^"volume_db", 0.0, 1.6)
	var said := HauntedStudy.line("ear", _count)
	_count += 1
	await get_tree().create_timer(3.0, false).timeout
	if is_inside_tree() and _station.in_use():
		Captions.say(self, said, 5.0)
