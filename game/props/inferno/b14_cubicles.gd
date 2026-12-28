extends Prop
## The half doors of five changing cubicles. Some stand open.

const WIDE := 1.04
const TALL := 0.98
const AT := Vector3(0, 1.12, 1.12)

@export var first := 1

var _open: Array[bool] = [false, false, false, false, false]
var _hinges: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	var mesh := _door()
	for i: int in 5:
		var x := -2.4 + i * 1.2
		var hinge := pivot(Vector3(x - WIDE / 2.0, AT.y, AT.z))
		part(mesh, Vector3(WIDE / 2.0, 0, 0), hinge)
		_hinges.append(hinge)
		_handles.append(handle("Open the door", Vector3(WIDE, TALL, 0.08), Vector3(WIDE / 2.0, 0, 0), func(_player: Player) -> void: _swing(i, not _open[i]), hinge))
		var label := words(str(first + i), 0.115, Vector3(x, 2.14, 1.187), Color("2a2a22"), "deco")
		label.visibility_range_end = 16.0
	for i: int in 5:
		_swing(i, (first + i) in [2, 5, 7, 8], true)


func capture() -> Variant:
	return _open.duplicate()


func restore(state: Variant) -> void:
	for i: int in 5:
		_swing(i, bool(state[i]), true)


func _swing(i: int, now: bool, instant := false) -> void:
	_open[i] = now
	_handles[i].prompt = "Close the door" if now else "Open the door"
	var turn := deg_to_rad(-68.0 - 11.0 * ((first + i) % 4)) if now else 0.0
	if instant:
		_hinges[i].rotation.y = turn
		return
	sound("door_open" if now else "door_close", _hinges[i].position, -16.0, 1.5)
	create_tween().tween_property(_hinges[i], "rotation:y", turn, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Louvres of green painted wood in a frame, with a brass bolt.
func _door() -> Mesh:
	var made := BowlingAssembly.new()
	const PAINT := "#1c4634 r0.35"
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.09, TALL, 0.034), Vector3(side * (WIDE / 2.0 - 0.045), 0, 0), PAINT)
		made.box(Vector3(WIDE - 0.18, 0.09, 0.034), Vector3(0, side * (TALL / 2.0 - 0.045), 0), PAINT)
		made.box(Vector3(0.05, 0.07, 0.044), Vector3(-WIDE / 2.0 + 0.03, side * 0.34, 0), "hotel_brass")
	for i: int in 15:
		made.box(Vector3(WIDE - 0.17, 0.058, 0.009), Vector3(0, -TALL / 2.0 + 0.12 + i * 0.053, 0), PAINT, Vector3(43, 0, 0))
	made.box(Vector3(0.1, 0.035, 0.05), Vector3(WIDE / 2.0 - 0.07, 0.06, 0), "hotel_brass")
	return made.build()
