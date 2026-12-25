extends Prop
## A pot of porridge on the kitchen hearth.

const SAID: Array[String] = [
	"It is plain porridge, as eaten by the legions.",
	"The porridge is hot.",
	"It needs salt.",
	"There is plenty left.",
]

var tasted := 0

var _spoon: Node3D


func _ready() -> void:
	_spoon = pivot(Vector3(0.04, 1.13, 0))
	var stick := tube([Vector3(0, -0.1, 0), Vector3(0.1, 0.16, 0.02)] as Array[Vector3], 0.008, "rome_timber_moving", _spoon)
	stick.name = "Stick"
	RomeFlame.add(self, Vector3(-0.09, 0.8, 0.1), 0.15)
	RomeFlame.add(self, Vector3(0.1, 0.8, 0.05), 0.12)
	handle("Taste the porridge", Vector3(0.42, 0.36, 0.42), Vector3(0, 1.08, 0), func(_player: Player) -> void:
		Captions.say(self, SAID[tasted % SAID.size()], 3.4)
		tasted += 1
		sound("rome_caesar_stir", Vector3(0, 1.1, 0), -10.0)
		create_tween().tween_property(_spoon, "rotation:y", _spoon.rotation.y + TAU, 1.1).set_trans(Tween.TRANS_SINE))
