class_name LabLifeChimes
extends LabLife
## Six tuned bars on a stand by the habitat. Specimen 9 listens, and sings back.

const HEIGHT := 0.86
const GAP := 0.105

var _bars: Array[Node3D] = []
var _mallet: Node3D


func _ready() -> void:
	for i: int in 6:
		var bar := pivot(Vector3((i - 2.5) * GAP, HEIGHT, 0))
		var long := 0.3 - i * 0.022
		rounded(Vector3(0.062, 0.012, long), 0.004, Vector3.ZERO, "#b9bcbd r0.25 m0.9", bar)
		for side: float in [-1.0, 1.0]:
			ball(0.0055, Vector3(0, 0.007, side * long * 0.3), "#26282a r0.5", bar)
		_bars.append(bar)
		words("CDEGAC"[i], 0.02, Vector3((i - 2.5) * GAP, HEIGHT - 0.03, 0.172), INK, "typed")
		handle("Strike the bar", Vector3(0.095, 0.1, 0.32), bar.position, func(_player: Player) -> void: strike(i))
	_mallet = pivot(Vector3(0.36, HEIGHT + 0.0, 0.02))
	tube([Vector3(0, 0, 0.12), Vector3(0, 0, -0.12)], 0.004, "#b78a55 r0.6", _mallet)
	ball(0.015, Vector3(0, 0, -0.13), "#8a2f2a r0.7", _mallet)


func strike(i: int) -> void:
	var pitch := pow(2.0, LabLifeNine.NOTES[i] / 12.0)
	sound("lab_life_chime", _bars[i].position, -2.0, pitch)
	var bar := _bars[i]
	var tween := create_tween()
	tween.tween_property(bar, ^"position:y", HEIGHT - 0.008, 0.03)
	tween.tween_property(bar, ^"position:y", HEIGHT, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_mallet.position = Vector3(bar.position.x, HEIGHT + 0.03, 0.16)
	_mallet.rotation.x = -0.12
	var back := create_tween()
	back.tween_property(_mallet, ^"rotation:x", 0.25, 0.12)
	back.tween_property(_mallet, ^"transform", Transform3D(Basis.IDENTITY, Vector3(0.36, HEIGHT, 0.02)), 0.5).set_delay(0.7)
	if nine() != null:
		nine().hear_note(i)
