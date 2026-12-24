extends Prop
## The booth's folding door. Shut, the light in the roof comes on and the night
## steps back a little.

const WIDE := 0.84

var shut := false

var _leaves: Array[Node3D] = []
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var parent: Node3D = pivot(Vector3(-WIDE / 2.0, 0, 0.46))
	for i: int in 2:
		var leaf := pivot(Vector3.ZERO if i == 0 else Vector3(WIDE / 2.0, 0, 0), parent)
		_leaves.append(leaf)
		for x: float in [0.015, WIDE / 2.0 - 0.015]:
			box(Vector3(0.03, 2.0, 0.025), Vector3(x, 1.08, 0), "#aab4b6 r0.35 m0.8", leaf)
		for y: float in [0.1, 0.75, 2.06]:
			box(Vector3(WIDE / 2.0, 0.04, 0.025), Vector3(WIDE / 4.0, y, 0), "#aab4b6 r0.35 m0.8", leaf)
		box(Vector3(WIDE / 2.0 - 0.05, 1.9, 0.006), Vector3(WIDE / 4.0, 1.08, 0), "glass", leaf).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent = leaf
	_light = lamp(Vector3(0, 2.05, 0), Color("dff6f4"), 1.2, 3.2)
	RestStop.add_halo(self, Vector3(0, 2.0, 0), 1.8, Color(0.6, 0.85, 0.85, 0.35))
	_handle = handle("", Vector3(0.12, 1.2, 0.5), Vector3(-WIDE / 2.0 + 0.02, 1.1, 0.62), func(_player: Player) -> void:
		shut = not shut
		sound("reststop_fold", Vector3(0, 1, 0.45), -8.0)
		_show(false))
	_show(true)


func capture() -> Variant:
	return shut


func restore(state: Variant) -> void:
	shut = bool(state)
	_show(true)


func _show(instant: bool) -> void:
	_handle.prompt = "Open the booth" if shut else "Close the booth"
	var move := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var seconds := 0.01 if instant else 0.6
	move.tween_property(_leaves[0], "rotation:y", 0.0 if shut else -1.42, seconds)
	move.tween_property(_leaves[1], "rotation:y", 0.0 if shut else 2.84, seconds)
	move.tween_property(_light, "light_energy", 1.9 if shut else 1.0, seconds)
