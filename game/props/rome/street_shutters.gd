class_name RomeStreetShutters
extends Prop
## A pair of wooden shutters on a window. Behind them is only lamplight.

@export var size := Vector2(0.9, 1.0)
@export var open := true
@export var paint := "#4f6250 r0.8"

var _leaves: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var leaf := pivot(Vector3(side * size.x / 2.0, 0, 0.035))
		var wide := size.x / 2.0 - 0.006
		var made := BowlingAssembly.new()
		var slats := maxi(roundi(size.y / 0.085), 4)
		for x: float in [0.025, wide - 0.025]:
			made.box(Vector3(0.05, size.y, 0.028), Vector3(-side * x, size.y / 2.0, 0), paint)
		for y: float in [0.03, size.y - 0.03]:
			made.box(Vector3(wide, 0.06, 0.028), Vector3(-side * wide / 2.0, y, 0), paint)
		for i: int in slats:
			made.box(Vector3(wide - 0.09, 0.075, 0.008), Vector3(-side * wide / 2.0, 0.09 + (size.y - 0.18) * i / (slats - 1.0), 0), paint, Vector3(28, 0, 0))
		part(made.build(), Vector3.ZERO, leaf)
		_leaves.append(leaf)
	_handle = handle("", Vector3(size.x, size.y, 0.14), Vector3(0, size.y / 2.0, 0.05), func(_player: Player) -> void: swing(not open))
	swing(open, true)


func swing(now: bool, instant := false) -> void:
	open = now
	_handle.prompt = "Close the shutters" if now else "Open the shutters"
	for i: int in 2:
		var goal := (2.75 if i == 0 else 2.9) * (-1.0 if i == 0 else 1.0) if now else 0.0
		if instant:
			_leaves[i].rotation.y = goal
		else:
			create_tween().tween_property(_leaves[i], "rotation:y", goal, 0.55 + 0.1 * i).set_trans(Tween.TRANS_SINE)
	if not instant:
		sound("rome_street_shutter", Vector3(0, size.y / 2.0, 0), -8.0, 1.0 if now else 0.92)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	swing(bool(state), true)
