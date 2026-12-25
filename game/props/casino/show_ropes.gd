class_name CasinoShowRopes
extends Prop
## The pin rail in the wing: a rope for everything that flies. The front is at +Z.

const LINES: Array[Array] = [["CURTAIN", 0], ["SCENERY", 2], ["GOWNS", 3], ["COMET", 5]]

var _ropes: Array[Node3D] = []


func _ready() -> void:
	for i: int in LINES.size():
		var x := -0.75 + i * 0.5
		var rope := pivot(Vector3(x, 0, 0.1))
		tube([Vector3(0, 1.0, 0.03), Vector3(0, 3.6, -0.02)], 0.014, "#c9b083 r0.9", rope)
		tube([Vector3(0.05, 1.0, 0.03), Vector3(0.05, 3.6, -0.02)], 0.014, "#b89c6c r0.9", rope)
		_ropes.append(rope)
		words(String(LINES[i][0]), 0.05, Vector3(x, 0.8, 0.125), Color("ecdcb6"), "sign")
		handle("Pull the %s rope" % String(LINES[i][0]).to_lower(), Vector3(0.34, 1.0, 0.2), Vector3(x, 1.35, 0.14), func(_player: Player) -> void: pull(i))


func pull(line: int) -> void:
	var stage := CasinoShowStage.of(self)
	sound("rome_heavens_rope", Vector3(-0.75 + line * 0.5, 1.3, 0.1), -4.0)
	var tween := create_tween()
	tween.tween_property(_ropes[line], "position:y", -0.22, 0.25)
	tween.tween_property(_ropes[line], "position:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	if stage.is_on():
		Captions.say(self, "The ropes are tied off during the show.")
	else:
		stage.nudge(int(LINES[line][1]))
