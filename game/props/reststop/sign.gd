extends Prop
## A painted board with words: road signs, prices, notices.

@export var text := "72"
@export var wide := 0.6
@export var tall := 0.4
@export var paint := "#0a4a38 r0.45"
@export var ink := "#dfe8e4"
@export var letters := 0.14
@export var font := "sign"
## Height of the board's lower edge when it stands on posts. 0 hangs it.
@export var posts := 0.0
## How bright the words are. Road signs throw back a little of any light.
@export var bright := 0.45
@export var border := true
@export var two_sided := false


func _ready() -> void:
	var board := Vector2(wide, tall)
	var middle := Vector3(0, posts + board.y / 2.0, 0)
	if posts > 0.0:
		var feet: Array[float] = [0.0]
		if board.x > 1.2:
			feet = [-board.x * 0.34, board.x * 0.34]
		for x: float in feet:
			box(Vector3(0.09, posts + board.y * 0.9, 0.05), Vector3(x, (posts + board.y * 0.9) / 2.0, -0.04), "#4a5052 r0.6 m0.5")
	if border:
		rounded(Vector3(board.x, board.y, 0.02), 0.01, middle, _dim(Color(ink), bright * 0.8), self)
	rounded(Vector3(board.x - 0.05, board.y - 0.05, 0.026) if border else Vector3(board.x, board.y, 0.026), 0.01, middle, paint)
	for side: float in ([1.0, -1.0] if two_sided else [1.0]):
		var face := pivot(middle)
		face.rotation.y = 0.0 if side > 0.0 else PI
		var tint := Color(ink) * bright
		tint.a = 1.0
		var label := words(text, letters, Vector3(0, 0, 0.0145), tint, font, face)
		label.double_sided = false
		label.line_spacing = -4.0


static func _dim(color: Color, amount: float) -> String:
	return "#%s r0.5" % (color * amount).to_html(false)
