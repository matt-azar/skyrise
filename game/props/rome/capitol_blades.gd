class_name RomeCapitolBlades
extends Prop
## Seven daggers in a row on the top step, once the Senate has risen.

var here := false

var _row: MultiMeshInstance3D
var _look: Interactable


func _ready() -> void:
	var places: Array[Transform3D] = []
	for i: int in 7:
		var lying := Basis.from_euler(Vector3(PI / 2.0, 0.05 * sin(i * 3.7), 0), EULER_ORDER_YXZ)
		places.append(Transform3D(lying, Vector3(-0.78 + i * 0.26, 0.013, 0.02 * cos(i * 2.2))))
	_row = RomeCapitol.daggers(places)
	add_child(_row)
	_look = handle("Count the daggers", Vector3(1.8, 0.16, 0.4), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		sound("rome_capitol_dagger", Vector3.ZERO, -12.0)
		Captions.say(self, "Seven, wiped, and laid in order. The last was put down more gently than the rest.", 5.0))
	remember()
	_show(false)


func lay_out() -> void:
	_show(true)


## Takes them away as soon as nobody is looking.
func clear_away() -> void:
	if not here:
		return
	var rome := Rome.of(self)
	if rome == null:
		_show(false)
	else:
		rome.when_unseen(self, Vector3(0, 0.1, 0), _show.bind(false))


func _show(now: bool) -> void:
	here = now
	_row.visible = now
	RomeCapitol.allow(_look, now)


func capture() -> Dictionary:
	return {"here": here}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("here", here)))
