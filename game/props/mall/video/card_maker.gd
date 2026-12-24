extends "res://game/props/mall/video/shop.gd"
## Makes membership cards. Three questions, one of them fair.

const Tapes := preload("res://game/props/mall/video/tapes.gd")
const QUESTIONS: Array[Array] = [
	["What kind of viewer are you?", ["Casual", "Serious", "Just looking"]],
	["Where do you sit?", ["The front", "The back", "On the floor"]],
	["Do you promise to rewind?", ["Yes", "Mostly", "Rewind what?"]],
]
const RANKS: Array[Array] = [["CASUAL VIEWER", "SERIOUS VIEWER", "BROWSER"], ["FRONT ROW", "BACK ROW", "CARPET"], ["TRUSTED", "WATCHED", "REPORTED"]]

var _station: PropStation
var _screen: SubViewport
var _asked := -1
var _answers: Array[int] = []
var _light: MeshInstance3D


func _ready() -> void:
	_screen = canvas(Vector2i(320, 200), Vector2(0.24, 0.15), Vector3(0, 0.165, 0.118), _paint, 1.1)
	(get_node(^"Sheet") as Node3D).rotation.x = -0.2
	_light = box(Vector3(0.016, 0.016, 0.006), Vector3(0.15, 0.06, 0.136), "#8ad84a r0.4 g1.5")
	_station = station("Become a member", "[1] [2] [3]  Answer", Vector3(0.4, 0.3, 0.1), Vector3(0, 0.15, 0.13), Vector3(0, 0.36, 0.55), Vector3(0, 0.14, 0.1))
	_station.began.connect(func() -> void: _ask(0))
	_station.finished.connect(func() -> void:
		_asked = -1
		if is_inside_tree():
			Captions.offer(self, [])
			repaint(_screen))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var pick := Captions.picked(event)
		if _asked >= 0 and pick >= 0 and pick < 3:
			_answers.append(pick)
			sound("button", Vector3(0, 0.1, 0.1), -8.0)
			_ask(_asked + 1))


func _ask(number: int) -> void:
	if number == 0:
		_answers.clear()
	_asked = number
	repaint(_screen)
	if number < QUESTIONS.size():
		Captions.offer(self, QUESTIONS[number][1])
		return
	Captions.offer(self, [])
	_asked = -1
	var player := _station.player
	sound("printer", Vector3(0, 0.1, 0.1), -6.0)
	await wait(1.4)
	var card := _card()
	if _station.in_use():
		_station.leave()
	Hands.of(player).take(card)
	Facts.put("mall.video.member", true)
	Captions.say(self, "Still warm. The picture on it is of the chair behind you." if _answers[2] == 2 else "Still warm. Good at one store, for life.", 4.5)


func _paint(on: CanvasItem) -> void:
	on.draw_rect(Rect2(0, 0, 320, 200), Color("06140c"))
	var ink := Color("62f08a")
	if _asked >= 0 and _asked < QUESTIONS.size():
		Art.write(on, "MEMBER FORM  %d/3" % (_asked + 1), "terminal", 26, Vector2(160, 34), ink)
		Art.paragraph(on, QUESTIONS[_asked][0], "terminal", 32, Rect2(16, 66, 288, 120), Color("b8ffca"))
	else:
		Art.write(on, "KINDLY REWIND", "terminal", 44, Vector2(160, 66), ink)
		Art.write(on, "MEMBERS: 1", "terminal", 30, Vector2(160, 116), ink)
		Art.write(on, "YOU MAKE 2", "terminal", 30, Vector2(160, 150), Color("2f8a50"))


func _card() -> Held:
	var card := Held.new(&"member_card", "Member card", Vector3(0.09, 0.004, 0.058))
	card.pose = Transform3D(Basis(Vector3.UP, -0.2) * Basis(Vector3.RIGHT, 1.35), Vector3(0.13, -0.12, -0.3))
	Blocks.add_mesh(card, "Card", Blocks.box_mesh(Vector3(0.09, 0.0016, 0.058), "#f4ecd8 r0.2"), Vector3(0, 0.001, 0))
	var answers := _answers.duplicate()
	var number := randi_range(2, 999)
	canvas(Vector2i(540, 348), Vector2(0.09, 0.058), Vector3(0, 0.002, 0), func(on: CanvasItem) -> void:
		on.draw_rect(Rect2(0, 0, 540, 348), Color("f4ecd8"))
		on.draw_rect(Rect2(0, 0, 540, 78), Color("4a2246"))
		Art.write(on, "KINDLY REWIND VIDEO", "bold", 54, Vector2(270, 40), Color("ff8fc0"), 500)
		on.draw_rect(Rect2(28, 100, 150, 190), Color("b8b0a0"))
		Art.star(on, "chair", Vector2(103, 200), 62, Art.look("sepia"))
		for i: int in 3:
			Art.paragraph(on, RANKS[i][answers[i]], "bold", 44, Rect2(205, 98 + i * 52, 320, 50), Color("2a2030"), false)
		Art.write(on, "MEMBER  000%03d" % number, "terminal", 40, Vector2(350, 280), Color("c84a78"), 300)
		Art.write(on, "Valid until closing.", "serif", 26, Vector2(270, 324), Color("6a6068")), 0.3, card)
	(card.get_node(^"Sheet") as Node3D).rotation.x = -PI / 2.0
	return card
