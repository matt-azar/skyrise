extends Prop
## The ringers' biscuit tin.

const SAYINGS: Array[String] = ["Ginger. Hard enough to need the tea.", "One left for Tolliver. He counts.", "Shortbread, at the bottom, under the paper."]

var _lid: Node3D
var _is_open := false
var _eaten := 0


func _ready() -> void:
	_lid = pivot(Vector3(0, 0.115, -0.085))
	rounded(Vector3(0.25, 0.022, 0.18), 0.008, Vector3(0, 0.008, 0.085), "#1f3f94 r0.4 m0.3", _lid)
	box(Vector3(0.11, 0.002, 0.07), Vector3(0, 0.02, 0.085), "#c79a45 r0.35 m0.9", _lid)
	for i: int in 5:
		cylinder(0.03, 0.012, Vector3(-0.07 + 0.035 * i, 0.075 + 0.004 * (i % 2), 0.02 * (i % 3 - 1)), "#9c6a35 r0.95").rotation.x = 0.15 * (i % 2)
	handle("Open the biscuit tin", Vector3(0.28, 0.16, 0.2), Vector3(0, 0.08, 0), _use)


func _use(_player: Player) -> void:
	var handle_here := find_children("*", "Interactable", true, false)[0] as Interactable
	if _is_open:
		Captions.say(self, SAYINGS[_eaten % SAYINGS.size()])
		_eaten += 1
	sound("cathedral_bells_pawl", Vector3(0, 0.1, 0), -16.0, 1.6)
	_is_open = not _is_open
	handle_here.prompt = "Take a biscuit" if _is_open else "Open the biscuit tin"
	create_tween().tween_property(_lid, ^"rotation:x", -1.9 if _is_open else 0.0, 0.35).set_trans(Tween.TRANS_SINE)
