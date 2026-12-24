class_name WhiteRoomAsker
extends Prop
## A machine that asks one question about rooms at a time. The player pushes yes
## or no, it thinks, and the makers' note is written again to agree.

const KEPT := "makers_answers" # In WhiteRoom.memory: question id to "yes" or "no".
const THINK_SECONDS := 1.4

var number := 0

var _question: Label3D
var _note: Label3D
var _lamp: MeshInstance3D
var _thinking := false
var _answered := false
var _reel: Node3D
var _next: Interactable
var _room: WhiteRoom


func _ready() -> void:
	remember()
	_room = WhiteRoom.of(self)
	# The question, on a lit pane.
	var pane := pivot(Vector3(0, 1.5, 0.215))
	box(Vector3(0.78, 0.34, 0.01), Vector3.ZERO, "#d9c27a r0.5 g0.55", pane)
	_question = _text(0.052, Vector3(0, 0, 0.008), WhiteRoomKit.INK, "sign", 0.7, pane)
	_lamp = part(_bulb("#4b3a26 r0.4"), Vector3(0.33, 1.72, 0.215))
	# Two buttons.
	for side: int in [-1, 1]:
		var said := "yes" if side < 0 else "no"
		var button := pivot(Vector3(side * 0.2, 1.05, 0.27))
		button.rotation.x = 0.5
		cylinder(0.075, 0.03, Vector3.ZERO, WhiteRoomKit.DARK, button)
		var cap := cylinder(0.06, 0.045, Vector3(0, 0.015, 0), "#b9d4a6 r0.4 g0.12" if side < 0 else "#d9a08e r0.4 g0.12", button)
		var label := words(said.to_upper(), 0.035, Vector3(0, 0.0385, 0), WhiteRoomKit.INK, "sign", button)
		label.rotation.x = -PI / 2.0
		handle("Say " + said, Vector3(0.2, 0.14, 0.18), Vector3.ZERO, func(_player: Player) -> void:
			var press := create_tween()
			press.tween_property(cap, "position:y", 0.002, 0.05)
			press.tween_property(cap, "position:y", 0.015, 0.12)
			sound("button", Vector3(side * 0.2, 1.05, 0.27), -6.0)
			answer(said), button).name = said.capitalize()
	# The makers' note, on a roll of paper that comes out below.
	_reel = pivot(Vector3(0, 0.74, 0.262))
	_reel.rotation.x = -0.22
	box(Vector3(0.62, 0.3, 0.003), Vector3.ZERO, "#e9e4d2 r0.9 g0.1", _reel)
	cylinder(0.02, 0.64, Vector3(0, 0.155, -0.012), WhiteRoomKit.PALE, _reel).rotation.z = PI / 2.0
	_note = _text(0.05, Vector3(0, 0, 0.003), Color("25356b"), "hand", 0.56, _reel)
	var crank := pivot(Vector3(0.47, 1.05, 0.05))
	cylinder(0.02, 0.05, Vector3(0.0, 0, 0), WhiteRoomKit.PALE, crank).rotation.z = PI / 2.0
	tube([Vector3(0.02, 0, 0), Vector3(0.02, 0.12, 0), Vector3(0.09, 0.12, 0)], 0.008, WhiteRoomKit.PALE, crank)
	ball(0.022, Vector3(0.1, 0.12, 0), WhiteRoomKit.GOLD, crank)
	_next = handle("Turn to the next question", Vector3(0.16, 0.36, 0.3), Vector3(0.5, 1.07, 0.08), func(_player: Player) -> void:
		if not _thinking:
			crank.create_tween().tween_property(crank, "rotation:x", crank.rotation.x + TAU, 0.6).set_trans(Tween.TRANS_SINE)
			sound("white_room_behind_dial", Vector3(0.45, 1.05, 0), -8.0, 0.8)
			turn_to(number + 1))
	_next.name = "Next"
	turn_to(0)


func capture() -> Variant:
	return number


func restore(state: Variant) -> void:
	turn_to(int(state))


func turn_to(to: int) -> void:
	var asked: Array = WhiteRoomKit.data().questions
	number = posmod(to, asked.size())
	_question.text = asked[number].ask
	var said := _said()
	_answered = not said.is_empty()
	_note.text = asked[number][said] if _answered else "We could not decide."


func _said() -> String:
	return (_room.memory.get(KEPT, {}) as Dictionary).get(WhiteRoomKit.data().questions[number].id, "") if _room != null else ""


## Writes the makers' note again to agree with the player.
func answer(said: String) -> void:
	if _thinking:
		return
	_thinking = true
	_lamp.mesh = _bulb("#ffb861 g2.2")
	_note.text = ""
	sound("white_room_behind_think", Vector3(0, 1.3, 0.1), -8.0)
	await get_tree().create_timer(THINK_SECONDS, false).timeout
	var question: Dictionary = WhiteRoomKit.data().questions[number]
	var paper := create_tween().set_trans(Tween.TRANS_SINE)
	paper.tween_property(_reel, "position:y", 0.74, 0.35).from(0.82)
	sound("page", Vector3(0, 0.75, 0.25), -10.0, 0.9)
	_note.text = question[said]
	_lamp.mesh = _bulb("#4b3a26 r0.4")
	_thinking = false
	_answered = true
	fact("white_room_asked:" + String(question.id))
	if _room != null:
		var answers: Dictionary = _room.memory.get(KEPT, {})
		answers[question.id] = said
		_room.memory[KEPT] = answers
		_room.tell(&"makers_answer", {"id": question.id, "said": said})


func _text(height: float, at: Vector3, color: Color, font: String, width: float, on: Node3D) -> Label3D:
	var label := words("", height, at, color, font, on)
	label.width = width / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.visibility_range_end = 9.0
	return label


func _bulb(paint: String) -> Mesh:
	return Shapes.sphere(Vector3(0.035, 0.035, 0.02), Blocks.material(paint), 12)
