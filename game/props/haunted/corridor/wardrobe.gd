extends HauntedProp
## The lodger's wardrobe. One dress, four hangers, and a hat box.

var is_open := false

var _leaves: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var leaf := pivot(Vector3(side * 0.545, 1.06, 0.272))
		rounded(Vector3(0.54, 1.88, 0.022), 0.004, Vector3(-side * 0.272, 0, 0), "haunted_wood", leaf)
		for row: Array in [[0.42, 0.88], [-0.5, 0.72]]:
			rounded(Vector3(0.4, row[1], 0.01), 0.004, Vector3(-side * 0.272, row[0], 0.012), "#3a2616 r0.55", leaf)
		ball(0.014, Vector3(-side * 0.5, 0, 0.026), "haunted_brass", leaf)
		_handles.append(handle("", Vector3(0.54, 1.88, 0.05), Vector3(-side * 0.272, 0, 0), func(_player: Player) -> void: _swing(not is_open), leaf))
		_leaves.append(leaf)
	handle("Look in the hat box", Vector3(0.34, 0.24, 0.3), Vector3(0.28, 0.24, 0.02), func(_player: Player) -> void:
		Captions.say(self, "No hat. A paper crown, a skate key, and a receipt from the Merrows: \"One, made to measure. Will collect.\""))
	_swing(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	for i: int in 2:
		_handles[i].prompt = "Close the wardrobe" if now else "Open the wardrobe"
		var angle := (-1.9 if i == 0 else 1.9) if now else 0.0
		if instant:
			_leaves[i].rotation.y = angle
		else:
			create_tween().tween_property(_leaves[i], "rotation:y", angle, 0.7).set_trans(Tween.TRANS_SINE)
	if not instant:
		sound("creak", Vector3(0, 1, 0.3), -12.0, 0.9)
