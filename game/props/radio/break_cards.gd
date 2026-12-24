extends Prop
## A deck left on the table, mid-game. Cut it and see.

const SUITS: Array[String] = ["hearts", "spades", "diamonds", "clubs"]
const RANKS: Array[String] = ["ace", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "jack", "queen", "king"]

var _card: Node3D
var _art: BackRoomArt
var _shown := 40
var _cuts := 0


func _ready() -> void:
	_card = pivot(Vector3(0.075, 0.0025, 0))
	_card.rotation.x = -PI / 2.0
	_art = BackRoomArt.add(_card, Vector2i(250, 350), Vector2(0.063, 0.088), Vector3.ZERO, _paint, 0.1)
	handle("Cut the cards", Vector3(0.24, 0.05, 0.13), Vector3(0.03, 0.015, 0), func(_player: Player) -> void: cut())


## The fourth cut is always the same card.
func cut() -> void:
	_cuts += 1
	_shown = 3 + 13 * (_cuts / 4 % 4) if _cuts % 4 == 0 else randi() % 52
	sound("radio_card", Vector3.ZERO, -6.0)
	_card.position = Vector3(0, 0.03, 0)
	_card.rotation = Vector3(-PI / 2.0, 0, 0)
	_art.repaint()
	create_tween().tween_property(_card, "position", Vector3(0.075, 0.0025, 0), 0.25).set_trans(Tween.TRANS_SINE)
	Captions.say(self, "The %s of %s%s." % [RANKS[_shown % 13], SUITS[_shown / 13], ", again" if _cuts % 4 == 0 and _cuts > 4 else ""])


func _paint(canvas: Control) -> void:
	canvas.draw_rect(Rect2(0, 0, 250, 350), Color("f2ecdc"))
	canvas.draw_rect(Rect2(8, 8, 234, 334), Color("c8bfa8"), false, 3)
	var suit := _shown / 13
	var ink := Color("b02c20") if suit % 2 == 0 else Color("201c1a")
	var rank := RANKS[_shown % 13]
	var mark := str(_shown % 13 + 1) if _shown % 13 in range(1, 10) else rank.left(1).to_upper()
	BackRoomArt.write(canvas, mark, Vector2(42, 46), 58, ink, "bold")
	BackRoomArt.write(canvas, mark, Vector2(208, 306), 58, ink, "bold")
	var at := Vector2(125, 175)
	match suit:
		0:
			canvas.draw_circle(at + Vector2(-23, -16), 27, ink)
			canvas.draw_circle(at + Vector2(23, -16), 27, ink)
			canvas.draw_colored_polygon([at + Vector2(-46, -3), at + Vector2(46, -3), at + Vector2(0, 56)], ink)
		1:
			canvas.draw_circle(at + Vector2(-23, 12), 27, ink)
			canvas.draw_circle(at + Vector2(23, 12), 27, ink)
			canvas.draw_colored_polygon([at + Vector2(-46, 0), at + Vector2(46, 0), at + Vector2(0, -58)], ink)
			canvas.draw_colored_polygon([at + Vector2(0, 8), at + Vector2(18, 62), at + Vector2(-18, 62)], ink)
		2:
			canvas.draw_colored_polygon([at + Vector2(0, -60), at + Vector2(42, 0), at + Vector2(0, 60), at + Vector2(-42, 0)], ink)
		3:
			for lobe: Vector2 in [Vector2(-27, 10), Vector2(27, 10), Vector2(0, -30)]:
				canvas.draw_circle(at + lobe, 26, ink)
			canvas.draw_colored_polygon([at + Vector2(0, 0), at + Vector2(18, 62), at + Vector2(-18, 62)], ink)
