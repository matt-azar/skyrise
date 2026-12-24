extends "res://game/props/mall/video/shop.gd"
## The booking terminal. It asks three questions, thinks, and prints a ticket.

const Places := preload("res://game/props/mall/video/travel/places.gd")

var _station: PropStation
var _sheet: SubViewport
var _voice: Voice
var _asked := -1
var _answers: Array[int] = []
var _place: Dictionary = {}
var _typed := 0.0
var _screen_text := ""
var _printing: MeshInstance3D


func _ready() -> void:
	_sheet = canvas(Vector2i(480, 360), Vector2(0.32, 0.24), Vector3(0, 1.0, 0.021), _paint, 1.1)
	(get_node(^"Sheet") as Node3D).rotation.x = -0.09
	_voice = Voice.add_to(self, Vector3(0, 1.0, 0), -3.0)
	_printing = box(Vector3(0.1, 0.002, 0.16), Vector3(-0.52, 0.9, 0.05), "#f6ecd4 r0.6")
	_printing.hide()
	_station = station("Book a trip", "[1] [2] [3]  Answer", Vector3(0.6, 0.5, 0.16), Vector3(0, 0.98, 0.12), Vector3(0.0, 1.16, 0.62), Vector3(0, 0.98, 0))
	_station.began.connect(func() -> void:
		_answers.clear()
		_place = {}
		_ask(0))
	_station.finished.connect(func() -> void:
		_asked = -1
		if is_inside_tree():
			Captions.offer(self, [])
			_type("ELSEWHERE TRAVEL\n\nWHERE TO?\n\nTOUCH A KEY TO START"))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var pick := Captions.picked(event)
		if _asked >= 0 and pick >= 0 and pick < (Places.data().questions[_asked].answers as Array).size():
			_answers.append(pick)
			sound("button", Vector3(0, 0.8, 0.2), -8.0)
			_ask(_asked + 1))
	_type("ELSEWHERE TRAVEL\n\nWHERE TO?\n\nTOUCH A KEY TO START")


func _ask(number: int) -> void:
	_asked = number
	var questions: Array = Places.data().questions
	if number < questions.size():
		_type("QUESTION %d OF 3\n\n%s" % [number + 1, String(questions[number].ask).to_upper()])
		_voice.speak("mall_video/" + String(questions[number].say))
		Captions.offer(self, questions[number].answers)
		return
	_asked = -1
	Captions.offer(self, [])
	_place = Places.choose(_answers[0], _answers[1], _answers[2])
	_type("SEARCHING...\n\n%d PLACES CHECKED\n\n1 FOUND" % (Places.all().size() * 100 + 17))
	sound("mall_v_keys", Vector3(0, 0.8, 0.1), -8.0)
	await wait(1.8)
	_type("%s\n\n%s\n\nGATE %s   %s\n\nPRINTING" % [_place.name, String(_place.line).to_upper(), _place.gate, _place.hours])
	_voice.speak("mall_video/" + ("here" if _place.id == "skyrise" else "booked"))
	sound("printer", Vector3(-0.5, 0.85, 0), -5.0)
	_printing.show()
	_printing.position.z = -0.08
	create_tween().tween_property(_printing, "position:z", 0.1, 1.3)
	await wait(2.0)
	_printing.hide()
	var player := visitor()
	if _station.in_use():
		_station.leave()
	if player == null or not is_near(4.0):
		return
	Hands.of(player).take(Places.ticket(_place.id, self))
	Facts.put("mall.travel.booked", _place.id)
	if _place.id == "skyrise":
		for board: Node in get_tree().get_nodes_in_group(&"mall_flap_board"):
			board.call(&"arrive_here")


func _type(text: String) -> void:
	_screen_text = text
	_typed = 0.0


func _process(delta: float) -> void:
	if _typed >= _screen_text.length() or not is_near(7.0):
		return
	_typed = minf(_typed + delta * 45.0, _screen_text.length())
	repaint(_sheet)


func _paint(on: CanvasItem) -> void:
	on.draw_rect(Rect2(0, 0, 480, 360), Color("0a1210"))
	Art.paragraph(on, _screen_text.left(int(_typed)) + ("_" if _typed < _screen_text.length() else ""), "terminal", 38, Rect2(28, 26, 430, 320), Color("ffc860"), false)
