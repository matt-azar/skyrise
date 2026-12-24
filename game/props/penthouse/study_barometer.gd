extends Prop
## A barometer. Each tap moves it on toward company, and then it thinks again.

const MARKS: Array[String] = ["STORM", "RAIN", "CHANGE", "FAIR", "COMPANY"]

var _needle: Node3D
var _step := 2
var _tween: Tween


func _ready() -> void:
	for i: int in MARKS.size():
		var angle := _angle(i)
		var mark := words(MARKS[i], 0.0135, Vector3(sin(angle), cos(angle), 0) * 0.098 + Vector3(0, 0, 0.0345), Color("7a2a22") if i == 4 else Color("2a2622"), "serif_bold")
		mark.rotation.z = -angle
	_needle = pivot(Vector3(0, 0, 0.038))
	box(Vector3(0.0035, 0.1, 0.0012), Vector3(0, 0.032, 0), "#161616 r0.4", _needle)
	cylinder(0.008, 0.004, Vector3.ZERO, "pent_brass", _needle).rotation.x = PI / 2.0
	_needle.rotation.z = -_angle(_step)
	handle("Tap the glass", Vector3(0.32, 0.36, 0.06), Vector3(0, 0, 0.03), _on_tap)


static func _angle(i: int) -> float:
	return deg_to_rad(-104.0 + i * 52.0)


func _on_tap(_player: Player) -> void:
	_step = mini(_step + 1, MARKS.size() - 1)
	sound("penthouse_study_tap", Vector3(0, 0, 0.04), -6.0)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_needle, "rotation:z", -_angle(_step), 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if _step == MARKS.size() - 1:
		Captions.say(self, "Company.")
	_tween.tween_interval(7.0)
	_tween.tween_property(_needle, "rotation:z", -_angle(2), 9.0).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void: _step = 2)
