class_name HauntedGalvanometer
extends Prop
## Two brass grips and a needle that says what is holding them.

const READINGS: Array[String] = ["GONE", "COLD", "TEPID", "MORTAL", "LIVELY"]

var _needle: Node3D
var _tween: Tween


func _ready() -> void:
	_needle = pivot(Vector3(0, 0.17, 0.082))
	box(Vector3(0.004, 0.115, 0.002), Vector3(0, 0.045, 0), "#8a1c1c r0.4", _needle)
	cylinder(0.01, 0.008, Vector3.ZERO, "haunted_brass", _needle).rotation.x = PI / 2.0
	for i: int in READINGS.size():
		var angle := deg_to_rad(66.0 - i * 33.0)
		var label := words(READINGS[i], 0.0165, Vector3(-sin(angle) * 0.132, 0.17 + cos(angle) * 0.132, 0.08), Color("1c1610"), "serif_bold")
		label.rotation.z = angle
	_needle.rotation.z = deg_to_rad(66.0)
	handle("Hold the brass grips", Vector3(0.5, 0.4, 0.3), Vector3(0, 0.2, 0.05), _hold)


func _hold(_by: Player) -> void:
	var spirit := HauntedLantern.shining_on(self, global_position) > 0.0
	var machine := HauntedLab.machine(self)
	var goal := 3
	var said := "Mortal. It seems surprised."
	if spirit:
		goal = 0
		said = "The needle looks at the lantern, and lies down."
	elif machine != null and machine.done:
		goal = 4
		said = "Lively. So is something else in the room."
	elif machine != null and machine.ghost.is_here():
		goal = 1
		said = "Cold. A second pair of hands is on the grips."
	sound("haunted_lab_spark", Vector3(0, 0.1, 0.1), -20.0, 1.5)
	Captions.say(self, said)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_needle, ^"rotation:z", deg_to_rad(66.0 - goal * 33.0), 1.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(3.0)
	_tween.tween_property(_needle, ^"rotation:z", deg_to_rad(66.0), 1.2).set_trans(Tween.TRANS_SINE)
