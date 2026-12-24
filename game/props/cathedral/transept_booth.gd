class_name CathedralTranseptBooth
extends Prop
## The listening booth. Whoever sits on the left is heard, by somebody kind. Whoever sits on
## the right hears somebody shy. Nobody is ever found on the other side, but the cushion is warm.

enum { SPEAK, LISTEN }

const PLACES: Array[float] = [-0.625, 0.625] ## x of the two seats.
const SETTLE := 2.2 ## Seconds before anybody comes.

var heard := 0 ## How many shy things have been told.
var side := -1 ## Where the player sits, or -1.
var warm := -1 ## Which cushion somebody has just left.

var _seats: Array[Seat] = []
var _voice: Voice
var _light: OmniLight3D
var _curtains: Array[MeshInstance3D] = []
var _drawn: Array[bool] = [false, false]
var _step := 0
var _answers: Array = []
var _visit := 0 # Counts sittings, so an old one's timers fall silent.


func _ready() -> void:
	remember()
	for node: Node in get_children():
		if node is Seat:
			_seats.append(node as Seat)
			(node as Seat).used.connect(func(_player: Player) -> void: _sit(0 if (node as Seat).position.x < 0.0 else 1))
	_voice = Voice.add_to(self, Vector3(0.4, 1.2, 0.4), -6.0)
	_voice.said.connect(func(_id: String) -> void: _offer())
	_light = lamp(Vector3(0.3, 1.5, 0.45), Color("ffb56b"), 0.45, 1.6)
	_light.hide()
	for i: int in 2:
		_build_curtain(i)
	set_process(false)
	set_process_unhandled_input(false)


func _build_curtain(i: int) -> void:
	var points := PackedVector2Array()
	for k: int in 33: # Pleats, drawn out along x and seen from above.
		points.append(Vector2(k / 32.0, 0.022 * sin(k * PI / 2.0)))
	for k: int in range(32, -1, -1):
		points.append(Vector2(k / 32.0, 0.022 * sin(k * PI / 2.0) + 0.006))
	tube([Vector3(PLACES[i] - 0.55, 2.13, 0.86), Vector3(PLACES[i] + 0.55, 2.13, 0.86)], 0.008, CathedralTransept.BRASS)
	var cloth := part(Shapes.prism(points, 1.86, Blocks.material("cathedral_transept_blue")), Vector3(PLACES[i] - 0.54, 1.19, 0.86))
	cloth.rotation.x = PI / 2.0
	_curtains.append(cloth)
	_hang(0.16, i)
	var pull := handle("Draw the curtain", Vector3(0.2, 1.7, 0.1), Vector3(PLACES[i] - 0.46, 1.1, 0.86), func(_player: Player) -> void:
		_drawn[i] = not _drawn[i]
		sound("cathedral_transept_curtain", Vector3(PLACES[i], 1.4, 0.86), -6.0)
		create_tween().set_trans(Tween.TRANS_SINE).tween_method(_hang.bind(i), 0.92 if not _drawn[i] else 0.16, 0.92 if _drawn[i] else 0.16, 0.8))
	pull.name = "Curtain%d" % i


func _hang(share: float, i: int) -> void:
	_curtains[i].scale.x = share * 1.09


func _sit(where: int) -> void:
	side = where
	_step = 0
	_visit += 1
	var visit := _visit
	set_process(true)
	set_process_unhandled_input(true)
	if warm == where:
		warm = -1
		Captions.say(self, "The cushion is still warm.", 3.0)
	await get_tree().create_timer(SETTLE, false).timeout
	if visit != _visit or side < 0:
		return
	_voice.position.x = -PLACES[side] * 0.6
	_light.position.x = -PLACES[side] * 0.5
	sound("cathedral_transept_settle", Vector3(-PLACES[side], 0.7, 0.4), -2.0)
	_light.show()
	await get_tree().create_timer(1.6, false).timeout
	if visit == _visit and side >= 0:
		_ask()


func _talk() -> Dictionary:
	var data := CathedralTransept.data()
	if side == SPEAK:
		var rounds: Array = data.speak
		return rounds[_step] if _step < rounds.size() else {}
	var told: Array = data.listen
	return told[heard % told.size()] if _step == 0 else {}


func _ask() -> void:
	var talk := _talk()
	if talk.is_empty():
		_answers = []
		warm = 1 - side
		_light.hide()
		return
	_answers = talk.answers
	_voice.speak("cathedral_transept/" + String(talk.ask))


## After a question the answers appear. After a reply comes the next question.
func _offer() -> void:
	if side < 0:
		return
	if _answers.is_empty():
		_ask()
	else:
		Captions.offer(self, _answers.map(func(answer: Array) -> String: return answer[0]))


func answer(which: int) -> void:
	if which < 0 or which >= _answers.size():
		return
	var reply: String = _answers[which][1]
	_answers = []
	_step += 1
	Captions.offer(self, [])
	if side == LISTEN:
		heard += 1
	fact("cathedral_booth")
	_voice.speak("cathedral_transept/" + reply)


func _unhandled_input(event: InputEvent) -> void:
	if Captions.is_asking(self) and not _answers.is_empty():
		var which := Captions.picked(event)
		if which >= 0 and which < _answers.size():
			get_viewport().set_input_as_handled()
			answer(which)


func _process(_delta: float) -> void:
	for seat: Seat in _seats:
		if seat.sitter != null:
			return
	# They have got up.
	if _light.visible:
		warm = 1 - side
	side = -1
	_visit += 1
	_light.hide()
	if _voice.is_speaking() or not _answers.is_empty():
		_voice.quiet()
	_answers = []
	set_process(false)
	set_process_unhandled_input(false)


func capture() -> Dictionary:
	return {"heard": heard, "drawn": _drawn}


func restore(state: Dictionary) -> void:
	heard = int(state.get("heard", 0))
	var drawn: Array = state.get("drawn", [false, false])
	for i: int in 2:
		_drawn[i] = bool(drawn[i])
		_hang(0.92 if _drawn[i] else 0.16, i)
