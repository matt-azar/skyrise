extends HospitalXrayProp
## The high-tension transformer. It hums all night, and louder while the rays are on.

var _hum: AudioStreamPlayer3D
var _spark: MeshInstance3D


func _ready() -> void:
	words("HIGH TENSION\nLOW EXPECTATIONS", 0.034, Vector3(0, 1.105, 0.3195), Color("ece9de"), "sign").line_spacing = 2.0
	_hum = loop("loop_hospital_xray_transformer", Vector3(0, 0.9, 0), -24.0, 6.0)
	_hum.autoplay = true
	_hum.play()
	handle("Knock on it", Vector3(0.8, 0.9, 0.1), Vector3(0, 0.8, 0.32), func(_player: Player) -> void:
		sound("hospital_xray_clunk", Vector3(0, 0.8, 0.3), -8.0, 1.3)
		Captions.say(self, "It hums back, a little flat."))
	Hospital.listen_to(self, "loop_hospital_xray_transformer", "Sixty cycles, and somebody whistling along.")
	FloorManager.when_complete(func() -> void:
		var machine := HospitalXrayMachine.near(self)
		if machine != null:
			machine.began.connect(func() -> void: create_tween().tween_property(_hum, "volume_db", -10.0, 1.0))
			machine.ended.connect(func(_subject: String) -> void: create_tween().tween_property(_hum, "volume_db", -24.0, 1.4)))
