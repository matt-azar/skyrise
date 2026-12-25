class_name CathedralRoofWind
extends Prop
## The wind along the roof walk, and in the attic behind it. It plays only for whoever is up there.

@export var spots: Array[Vector3] = []
@export var noise := "loop_cathedral_roof_wind"
@export var loudness := -7.0
@export var extent := Vector3(20.5, 4.0, 2.2) ## Half the size of where it can be heard.

var _speakers: Array[AudioStreamPlayer3D] = []


func _ready() -> void:
	for i: int in spots.size():
		var speaker := loop(noise, spots[i], loudness, 24.0)
		speaker.pitch_scale = 1.0 - 0.07 * i
		_speakers.append(speaker)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_listen)
	add_child(timer)


func _listen() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var at := to_local(camera.global_position).abs()
	var here := at.x < extent.x and at.y < extent.y and at.z < extent.z
	for speaker: AudioStreamPlayer3D in _speakers:
		if speaker.playing != here:
			speaker.playing = here
