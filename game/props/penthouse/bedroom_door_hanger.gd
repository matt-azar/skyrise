extends PenthouseRoom
## A card on a hook by the door, with something to ask for on each side.

const SIDES: Array[Array] = [["PLEASE", "wake me", "at 9:40"], ["NOT YET", "just stepped", "out"]]

var _card: Node3D
var _side := 0


func _ready() -> void:
	remember()
	_card = pivot(Vector3(0, 0, 0.03))
	rounded(Vector3(0.1, 0.24, 0.004), 0.0015, Vector3(0, -0.14, 0), "#e4d8b8 r0.8", _card)
	for side: int in 2:
		var face := pivot(Vector3(0, -0.14, 0), _card)
		face.rotation.y = side * PI
		for step: int in 2:
			for edge: float in [-1.0, 1.0]:
				box(Vector3(0.002, 0.21 - step * 0.02, 0.001), Vector3(edge * (0.042 - step * 0.006), 0, 0.0025), "pent_brass", face)
		words(SIDES[side][0], 0.018, Vector3(0, 0.04, 0.003), Color("7a3a22"), "deco", face)
		words(SIDES[side][1], 0.017, Vector3(0, -0.005, 0.003), Color("24302c"), "script", face)
		words(SIDES[side][2], 0.017, Vector3(0, -0.032, 0.003), Color("24302c"), "script", face)
	tube([Vector3(-0.012, -0.022, 0), Vector3(0, 0.0, 0), Vector3(0.012, -0.022, 0)], 0.0015, "pent_rust", _card)
	handle("Flip the card", Vector3(0.14, 0.28, 0.06), Vector3(0, -0.13, 0.03), func(_player: Player) -> void:
		_side = 1 - _side
		sound(S + "piece_up", Vector3.ZERO, -10.0)
		create_tween().set_trans(Tween.TRANS_BACK).tween_property(_card, "rotation:y", _side * PI, 0.45))


func more() -> Variant:
	return _side


func restore_more(state: Variant) -> void:
	_side = int(state)
	_card.rotation.y = _side * PI
