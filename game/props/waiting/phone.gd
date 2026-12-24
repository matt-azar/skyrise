class_name WaitingPhone
extends Prop
## A wall telephone. It always holds, there is always music, and pressing a
## window's number gets you that window. When window five has a question for the
## player, all of them ring.

const BODY := Vector3(0, 0.45, 0.095)
const REST := Vector3(-0.155, 0.36, 0.075)
const HOLDS := 4

@export var number := 1

var is_lifted := false
var is_ringing := false

var _station: PropStation
var _handset: Node3D
var _music: AudioStreamPlayer3D
var _bell: AudioStreamPlayer3D
var _voice: Voice
var _light: MeshInstance3D
var _lines: Array = []
var _then := Callable()
var _answers: Array = []
var _on_answer := Callable()
var _quiet := 4.0
var _said := 0


func _ready() -> void:
	add_to_group(&"waiting_phones")
	var dark := "#2a2520 r0.35"
	_handset = pivot(REST)
	part(WaitingKit.join([[Blocks.rounded_mesh(Vector3(0.034, 0.2, 0.03), 0.012, dark), WaitingKit.at(0, 0.1, 0.02)],
		[Blocks.rounded_mesh(Vector3(0.05, 0.055, 0.045), 0.015, dark), WaitingKit.at(0, 0.18, 0.005)],
		[Blocks.rounded_mesh(Vector3(0.05, 0.055, 0.045), 0.015, dark), WaitingKit.at(0, 0.02, 0.005)]]), Vector3.ZERO, _handset)
	var keys: Array = []
	for i: int in 12:
		var at := Vector3((i % 3 - 1) * 0.036, 0.475 - (i / 3) * 0.033, 0.095)
		keys.append([Blocks.rounded_mesh(Vector3(0.027, 0.023, 0.012), 0.004, "#efe7d0 r0.4"), WaitingKit.at(at.x, at.y, at.z)])
		words("123456789*0#"[i], 0.013, at + Vector3(0, 0, 0.0065), WaitingKit.INK, "sign")
	keys.append([Blocks.rounded_mesh(Vector3(0.05, 0.03, 0.06), 0.008, "#b5a883 r0.4"), WaitingKit.at(-0.155, 0.5, 0.05)])
	part(WaitingKit.join(keys), Vector3.ZERO)
	words("FOR WINDOWS, PRESS 1-8", 0.0085, Vector3(0, 0.558, 0.0935), WaitingKit.INK, "sign")
	_light = box(Vector3(0.05, 0.012, 0.006), Vector3(0, 0.535, 0.093), "#6a3a20 r0.4")
	_station = station("Pick up the telephone", "", Vector3(0.46, 0.4, 0.2), Vector3(0, 0.46, 0.13), Vector3(0.0, 0.52, 0.52), Vector3(-0.02, 0.44, 0))
	_station.field_of_view = 45.0
	_station.hint = "[1]-[8]  A window      [Esc]  Hang up"
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(_on_pressed)
	_music = loop("loop_waiting_hold", BODY, -15.0, 5.0)
	_music.unit_size = 1.0
	_bell = loop("loop_phone_ring", BODY, -7.0, 30.0)
	_voice = Voice.add_to(self, BODY, -4.0)
	_voice.earshot = 2.5
	_voice.said.connect(func(_id: String) -> void: _next())
	FloorManager.when_complete(_join)


func _join() -> void:
	var bureau := WaitingBureau.of(self)
	if bureau != null:
		bureau.changed.connect(_show)
		_show()


func _show() -> void:
	var bureau := WaitingBureau.of(self)
	var rings := bureau.step() == "phone" and not is_lifted and not bureau.is_ending
	if rings == is_ringing:
		return
	is_ringing = rings
	_bell.playing = rings and number in [2, 4] # One bell in each room is plenty.
	_station.prompt = "Answer the telephone" if rings else "Pick up the telephone"
	_light.set_surface_override_material(0, Blocks.material("#ffb23e r0.4 g2" if rings else "#6a3a20 r0.4"))


func _lift() -> void:
	is_lifted = true
	var bureau := WaitingBureau.of(self)
	var called := bureau != null and bureau.step() == "phone"
	_show()
	for other: Node in get_tree().get_nodes_in_group(&"waiting_phones"):
		other.call(&"_show")
	sound("phone_lift", BODY, -8.0)
	create_tween().tween_property(_handset, "transform", Transform3D(Basis.from_euler(Vector3(0.2, 0.9, -0.35)), Vector3(-0.23, 0.45, 0.36)), 0.35).set_trans(Tween.TRANS_SINE)
	if called:
		_talk(["w5_phone_hello", "w5_phone_ask"], _offer.bind(["Yes", "I suppose so", "Who else is there?"], _first_answer))
	else:
		_music.play()
		_quiet = 2.5


func _hang_up() -> void:
	is_lifted = false
	_lines = []
	_then = Callable()
	if not is_inside_tree():
		return
	if not _answers.is_empty():
		_answers = []
		Captions.offer(self, [])
	_voice.quiet()
	_music.stop()
	sound("phone_hang", BODY, -7.0)
	create_tween().tween_property(_handset, "transform", Transform3D(Basis.IDENTITY, REST), 0.3).set_trans(Tween.TRANS_SINE)
	_show()


func _process(delta: float) -> void:
	if not _music.playing:
		return
	_music.volume_db = -24.0 if _voice.is_speaking() else -15.0
	if _voice.is_speaking():
		return
	_quiet -= delta
	if _quiet <= 0.0:
		_quiet = 11.0
		_talk(["hold_%d" % (_said % HOLDS)])
		_said += 1


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked < 0:
		return
	if not _answers.is_empty():
		if picked < _answers.size():
			_answers = []
			Captions.offer(self, [])
			_on_answer.call(picked)
		return
	sound("phone_%d" % (picked + 1), BODY, -10.0)
	if picked >= 8 or not _music.playing:
		return
	var lines: Array = WaitingKit.data().clerks[picked].idle
	_quiet = 9.0
	if lines.is_empty():
		_voice.quiet()
		Captions.say(self, "(Typing. Then a hand over the receiver. Then typing.)")
		sound("waiting_typing_far", BODY, -14.0)
	else:
		_talk([lines[_said % lines.size()]])
		_said += 1


func _talk(lines: Array, then := Callable()) -> void:
	_lines = lines.duplicate()
	_then = then
	_voice.quiet()
	_next()


func _next() -> void:
	if _lines.is_empty():
		var then := _then
		_then = Callable()
		if then.is_valid():
			then.call()
		return
	_voice.speak("waiting/" + String(_lines.pop_front()))


func _offer(answers: Array, then: Callable) -> void:
	_answers = answers
	_on_answer = then
	Captions.offer(self, answers)


func _first_answer(picked: int) -> void:
	_talk([["w5_phone_yes", "w5_phone_suppose", "w5_phone_who"][picked], "w5_phone_ask2"],
			_offer.bind(["Waiting", "Just sitting", "Is there a difference?"], _second_answer))


func _second_answer(picked: int) -> void:
	var bureau := WaitingBureau.of(self)
	if bureau.step() == "phone":
		bureau.go("fee")
	_talk([["w5_phone_waiting", "w5_phone_sitting", "w5_phone_same"][picked], "w5_phone_bye"], func() -> void:
		sound("phone_hang", BODY, -14.0)
		_music.play())
