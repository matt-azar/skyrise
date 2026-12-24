extends Prop
## The great bronze mortar of 1889, with its pestle hung from a bent beam. Nobody
## has ground anything in it for years, but it rings like a bell.

const RIM := Vector3(0, 0.98, 0)
const TUNE: Array[int] = [0, 3, 7, 5, 0, 7, 10, 12]

var _pestle: Node3D
var _beam: Node3D
var _rung := 0
var _tween: Tween


func _ready() -> void:
	_beam = pivot(Vector3(0, 1.95, -0.34))
	part(HospitalPharmacy.joined({HospitalPharmacy.WOOD: [[Shapes.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.06, 0.12), Vector3(0, 0.05, 0.25), Vector3(0, 0.0, 0.34)]), 0.017, null, 9), Vector3.ZERO]]}), Vector3.ZERO, _beam)
	_pestle = pivot(Vector3(0, 0.74, 0))
	part(HospitalPharmacy.joined({
		"#7a5a2c r0.3 m0.85": [[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.035, 0.01), Vector2(0.044, 0.04), Vector2(0.03, 0.09), Vector2(0.017, 0.14), Vector2(0.015, 0.5), Vector2(0.024, 0.52), Vector2(0.015, 0.54), Vector2(0.015, 0.62), Vector2(0, 0.63)]), null, 18), Vector3.ZERO]],
		"#c8b890 r0.9": [[Shapes.tube(PackedVector3Array([Vector3(0, 0.62, 0), Vector3(0, 1.21, 0)]), 0.005, null, 6), Vector3.ZERO]],
	}), Vector3.ZERO, _pestle)
	var made := handle("Ring the great mortar", Vector3(0.42, 0.75, 0.42), Vector3(0, 1.08, 0), _ring)
	Hospital.listen_to(made, "loop_hospital_pharmacy_glass", "It is still ringing from 1889, very quietly.")


func _ring(_player: Player) -> void:
	if _tween != null and _tween.is_running():
		return
	_tween = create_tween()
	_tween.tween_method(_lower, 0.0, 0.14, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void:
		sound("hospital_pharmacy_bronze", RIM, 0.0, pow(2.0, TUNE[_rung % TUNE.size()] / 12.0))
		_rung += 1
		if _rung == TUNE.size():
			Captions.say(self, "They used to ring it to say that the medicine was ready."))
	_tween.tween_method(_lower, 0.14, 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _lower(by: float) -> void:
	_pestle.position.y = 0.74 - by
	_beam.rotation.x = by * 1.9
