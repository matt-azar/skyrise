extends Prop
## The teachers' steel desk. Its three drawers open. Whoever sits at it is at -Z.

const X := 0.51
const Z := -0.32
const FEET: Array[float] = [0.525, 0.36, 0.125]
const TALL: Array[float] = [0.155, 0.155, 0.225]
const PULL := 0.3

var opened: Array[bool] = [false, false, false]

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in FEET.size():
		_drawers.append(pivot(Vector3(X, FEET[i], Z)))
		part(SchoolKit.shape("desks/desks", "Drawer%d" % (i + 1)), Vector3.ZERO, _drawers[i])
		_handles.append(handle("Open drawer", Vector3(0.36, TALL[i] - 0.01, 0.04), Vector3(0, TALL[i] / 2.0, 0), func(_player: Player) -> void: slide(i, not opened[i]), _drawers[i]))


func capture() -> Variant:
	return opened


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), opened.size()):
		slide(i, bool(state[i]), true)


func slide(which: int, out: bool, instant := false) -> void:
	opened[which] = out
	_handles[which].prompt = "Close drawer" if out else "Open drawer"
	var to := Z - (PULL if out else 0.0)
	if instant:
		_drawers[which].position.z = to
		return
	sound("school_wood_drawer", _drawers[which].position, -13.0, randf_range(0.8, 0.9))
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_drawers[which], "position:z", to, 0.35)
