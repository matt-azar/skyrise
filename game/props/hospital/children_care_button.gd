class_name HospitalChildrenCareButton
extends HospitalChildrenCare
## The bear has lost an eye. Eight buttons lie in a tray, and one of them is his.

const COUNT := 8
const RIGHT := 0
const PLACE: Array[int] = [5, 2, 0, 3, 1, 6, 4, 7] # Which button lies where in the tray.
const TRAY_Z := 0.265
const EYE_AT := Vector3(0.032, 0.275, 0.083)

var chosen := 3 ## Place in the tray.
var is_busy := false

var _buttons: Array[Node3D] = []
var _needle: Node3D
var _thread: MeshInstance3D


func begin() -> void:
	part(Blocks.rounded_mesh(Vector3(0.5, 0.014, 0.075), 0.005, "#e6dfcc r0.25"), Vector3(0, 0.007, TRAY_Z))
	part(Blocks.box_mesh(Vector3(0.476, 0.003, 0.055), "#17307f r0.95"), Vector3(0, 0.0145, TRAY_Z))
	for i: int in COUNT:
		var holder := Node3D.new()
		add_child(holder)
		HospitalChildrenProp.model("buttons", holder, ["button_%d" % PLACE[i]])
		holder.transform = _rest(i)
		_buttons.append(holder)
	_needle = Node3D.new()
	add_child(_needle)
	part(Blocks.cylinder_mesh(Vector3(0.0022, 0.05, 0.0022), "#d5d8da r0.2 m0.9"), Vector3(0, 0.025, 0), _needle)
	_needle.hide()
	_thread = bar(0.0007, "#efe4c8 r0.9")
	_thread.hide()
	_choose(chosen)


func hint() -> String:
	return "Mouse or [A] [D]  Choose a button      Click or [E]  Try it"


func aimed(from: Vector3, way: Vector3) -> void:
	if is_busy:
		return
	var at := from + way * ((0.02 - from.y) / minf(way.y, -0.02))
	if absf(at.z - TRAY_Z) < 0.08:
		_choose(clampi(roundi(at.x / 0.057 + 3.5), 0, COUNT - 1))


func step(way: int) -> void:
	if not is_busy:
		_choose(posmod(chosen + way, COUNT))


func press(down: bool, _by_hand: bool) -> void:
	if down and not is_busy:
		try_on(PLACE[chosen])


## Holds one of the eight against his face.
func try_on(which: int) -> void:
	is_busy = true
	var place := PLACE.find(which)
	var button := _buttons[place]
	var there := Transform3D(Basis.looking_at(-Vector3(0.25, 0.12, 1).normalized()), EYE_AT)
	sound(P + "tock", Vector3(0, 0, TRAY_Z), -16.0, 1.8)
	var there_and_back := create_tween()
	there_and_back.tween_property(button, "transform", there, 0.45).set_trans(Tween.TRANS_SINE)
	await there_and_back.finished
	button.hide()
	toy.put_button(which)
	if which == RIGHT:
		await _sew()
		finish(String(HospitalChildrenToy.about("bear").fits))
		return
	say(String((HospitalChildrenToy.about("bear").tries as Array)[which]))
	var head := toy.parts["head"]
	var shake := create_tween()
	for turn: float in [0.22, -0.22, 0.16, 0.0]:
		shake.tween_property(head, "rotation:y", turn, 0.22).set_trans(Tween.TRANS_SINE)
	shake.tween_interval(0.9)
	await shake.finished
	toy.put_button(-1)
	button.show()
	var home := create_tween()
	home.tween_property(button, "transform", _rest(place), 0.35).set_trans(Tween.TRANS_SINE)
	await home.finished
	is_busy = false
	_choose(chosen)


func _sew() -> void:
	_needle.show()
	_thread.show()
	var tween := create_tween()
	for i: int in 4:
		var out := EYE_AT + Vector3(0.05 - 0.03 * (i % 2), 0.02 + 0.03 * (i % 2), 0.09)
		tween.tween_method(_pull, EYE_AT, out, 0.24).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(sound.bind(P + "thread", EYE_AT, -8.0, 1.0 + i * 0.05))
		tween.tween_method(_pull, out, EYE_AT, 0.16)
	await tween.finished
	_needle.hide()
	_thread.hide()
	sound(P + "snip", EYE_AT, -8.0)


func _pull(at: Vector3) -> void:
	_needle.transform = Transform3D(Basis(Quaternion(Vector3.UP, Vector3(0.45, 0.25, 0.9).normalized())), at)
	stretch(_thread, EYE_AT, at)


func _rest(place: int) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.25).scaled(Vector3.ONE * 1.45), Vector3((place - 3.5) * 0.057, 0.021, TRAY_Z))


func _choose(place: int) -> void:
	if place != chosen:
		sound("click", Vector3(0, 0, TRAY_Z), -26.0, 1.6)
	chosen = place
	for i: int in COUNT:
		_buttons[i].transform = _rest(i)
		if i == chosen:
			_buttons[i].position += Vector3(0, 0.02, 0.008)
			_buttons[i].rotation.x = -0.75
			_buttons[i].scale = Vector3.ONE * 1.7
