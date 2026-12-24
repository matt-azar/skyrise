extends Prop
## SILENCE, whenever the microphones are open.

var _face: StandardMaterial3D
var _label: Label3D


func _ready() -> void:
	_face = StandardMaterial3D.new()
	_face.roughness = 0.25
	_face.emission_enabled = true
	_face.emission = Color("ff2a18")
	rounded(Vector3(0.72, 0.17, 0.02), 0.008, Vector3(0, 0.12, 0.075), "chrome").material_override = _face
	_label = words("SILENCE", 0.115, Vector3(0, 0.125, 0.088), Color("ffe8d8"), "bold")
	FloorManager.when_complete(_connect)


func _connect() -> void:
	var air := RadioAir.on(self)
	if air != null:
		air.desk_changed.connect(_show)
	_show()


func is_lit() -> bool:
	return _face.emission_energy_multiplier > 0.5


func _show() -> void:
	var air := RadioAir.on(self)
	var lit := air != null and air.is_open(RadioAir.Channel.MIC)
	_face.albedo_color = Color("c8301c") if lit else Color("4a1c16")
	_face.emission_energy_multiplier = 1.8 if lit else 0.0
	_label.modulate = Color("fff2e4") if lit else Color("8a6a5c")
