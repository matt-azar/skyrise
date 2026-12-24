class_name HospitalChildrenCareCoat
extends HospitalChildrenCare
## The draft stopper has caught a draft. Measure him, all of him, and find a coat.

const NOSE := -0.415
const TAIL := 0.375
const NAMES: Array[String] = ["LONG", "LONGER", "LONGEST"]
const PAINTS: Array[String] = ["#b8892a r0.95", "#7a221a r0.95", "#1f3f94 r0.95"]

var is_measured := false
var chosen := 1

var _tape: MeshInstance3D
var _case: MeshInstance3D
var _number: Label3D
var _reach := 0.0
var _folded: Array[Node3D] = []
var _is_busy := false


func begin() -> void:
	_tape = part(Blocks.box_mesh(Vector3(1, 0.012, 0.0012), "#e9c648 r0.6"))
	_case = part(Blocks.rounded_mesh(Vector3(0.036, 0.034, 0.016), 0.012, "#22459c r0.25"))
	_number = table.words("", 0.026, Vector3.ZERO, HospitalChildrenProp.INK, "typed", self)
	_number.outline_size = 16
	_number.outline_modulate = Color("f3e8cc")
	for i: int in 3:
		var pile := Node3D.new()
		add_child(pile)
		pile.position = Vector3((i - 1) * 0.17, 0, 0.27)
		for fold: int in 2 + i:
			part(Blocks.rounded_mesh(Vector3(0.12, 0.013, 0.07), 0.006, PAINTS[i]), Vector3(0, 0.007 + fold * 0.0125, 0), pile)
		var label := table.words(NAMES[i], 0.015, Vector3(0, 0.02, 0.041), Color("f3e8cc"), "sign", pile)
		label.outline_size = 10
		label.outline_modulate = HospitalChildrenProp.INK
		pile.hide()
		_folded.append(pile)
	_pull(NOSE + 0.02)


func hint() -> String:
	return "Mouse or [A] [D]  Choose a coat      Click or [E]  Try it on" if is_measured else "Move the mouse from nose to tail, or press [E]  Measure him"


func aimed(from: Vector3, way: Vector3) -> void:
	if not is_measured:
		if not _is_busy:
			_pull(maxf(_reach, clampf(aim.x, NOSE + 0.02, TAIL)))
	elif not _is_busy:
		var at := from + way * ((0.03 - from.y) / minf(way.y, -0.02))
		if absf(at.z - 0.27) < 0.09:
			_choose(clampi(roundi(at.x / 0.17) + 1, 0, 2))


func step(way: int) -> void:
	if is_measured and not _is_busy:
		_choose(posmod(chosen + way, 3))


func slide(stick: Vector2, delta: float) -> void:
	if not is_measured:
		super(stick, delta)


func press(down: bool, _by_hand: bool) -> void:
	if not down or _is_busy:
		return
	if is_measured:
		try_on(chosen)
	else:
		measure()


## Runs the tape along the rest of him.
func measure() -> void:
	_is_busy = true
	var tween := create_tween()
	tween.tween_method(_pull, _reach, TAIL, 1.2 * (TAIL - _reach) / (TAIL - NOSE) + 0.05)
	await tween.finished
	_is_busy = false


func try_on(which: int) -> void:
	_is_busy = true
	_choose(which)
	_folded[which].hide()
	for i: int in 3:
		toy.parts["coat_%d" % i].visible = i == which
	sound(P + "cloth", Vector3.ZERO, -4.0, 1.1 - which * 0.1)
	if which == 2:
		await get_tree().create_timer(0.9, false).timeout
		sound(P + "woof", Vector3(NOSE, 0.1, 0), -4.0)
		finish(String(HospitalChildrenToy.about("dog").fits))
		return
	say(String((HospitalChildrenToy.about("dog").tries as Array)[which]))
	await get_tree().create_timer(2.0, false).timeout
	toy.parts["coat_%d" % which].hide()
	_folded[which].show()
	_is_busy = false


func _pull(to: float) -> void:
	if int(to * 20.0) != int(_reach * 20.0):
		sound(P + "tape", Vector3(to, 0.1, 0.08), -14.0, 0.9 + (to - NOSE) * 0.4)
	_reach = to
	_tape.scale = Vector3(maxf(to - NOSE, 0.001), 1, 1)
	_tape.position = Vector3((to + NOSE) / 2.0, 0.075, 0.078)
	_case.position = Vector3(to + 0.016, 0.075, 0.08)
	_number.position = Vector3(to, 0.115, 0.085)
	_number.text = "%d in" % roundi((to - NOSE) / 0.0254)
	if to >= TAIL - 0.001 and not is_measured:
		is_measured = true
		say("Thirty-one inches. He asks that it be written down as thirty.")
		for pile: Node3D in _folded:
			pile.show()
		_choose(1)
		renew_hint()


func _choose(which: int) -> void:
	chosen = which
	for i: int in 3:
		_folded[i].position.y = 0.022 if i == which else 0.0
