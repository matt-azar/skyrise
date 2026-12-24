extends "res://game/props/mall/video/shop.gd"
## Employee of the Month. The frame has been waiting for somebody.

const COUNT := "mall.video.rewound"
const GOAL := 5

var _sheet: SubViewport
var _shown := -1


func _ready() -> void:
	boxes([[Vector3(0.5, 0.64, 0.02), Vector3(0, 0, 0.01), "#b8862c r0.35 m0.6"]])
	_sheet = canvas(Vector2i(450, 590), Vector2(0.45, 0.59), Vector3(0, 0, 0.0215), _paint, 0.2)
	handle("Look at the frame", Vector3(0.52, 0.66, 0.08), Vector3(0, 0, 0.04), func(_player: Player) -> void:
		var count := int(Facts.value(COUNT, 0))
		Captions.say(self, "It is you. It is not a very recent picture." if count >= GOAL
				else "Nobody yet. Five rewound tapes through the slot would do it. %d so far." % count))


func _process(_delta: float) -> void:
	var count := int(Facts.value(COUNT, 0))
	if count != _shown and is_near(12.0):
		_shown = count
		repaint(_sheet)


func _paint(on: CanvasItem) -> void:
	var done := int(Facts.value(COUNT, 0)) >= GOAL
	on.draw_rect(Rect2(0, 0, 450, 590), Color("f4ecd8"))
	Art.write(on, "EMPLOYEE", "bold", 72, Vector2(225, 50), Color("4a2246"), 400)
	Art.write(on, "OF THE MONTH", "sign", 34, Vector2(225, 100), Color("c84a78"), 400)
	var photo := Rect2(75, 135, 300, 320)
	Art.shade(on, photo, Color("58a0a8") if done else Color("b8b0a0"), Color("d8e8e0") if done else Color("d0c8b8"))
	var ink := Color("2a2030") if done else Color("9a9284")
	Art.oval(on, Vector2(225, 270), Vector2(62, 76), ink)
	Art.oval(on, Vector2(225, 455), Vector2(125, 100), ink)
	on.draw_rect(Rect2(0, 455, 450, 135), Color("f4ecd8"))
	if done:
		Art.star(on, "badge", Vector2(330, 420), 48, Art.look("candy"))
		Art.write(on, "YOU", "bold", 74, Vector2(225, 505), Color("c84a78"))
		Art.write(on, "for kindness to the next person", "hand", 32, Vector2(225, 556), Color("4a2246"), 400)
	else:
		Art.write(on, "VACANT", "bold", 60, Vector2(225, 505), Color("9a9284"))
		Art.write(on, "it could be anyone", "hand", 32, Vector2(225, 556), Color("9a9284"), 400)
