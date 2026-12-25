extends Prop
## An enamel sign: white letters on cobalt, with a pointing hand if `hand` is "left"
## or "right". The origin is the middle of the sign, on the wall. `hangs` is the
## length of two rods up to the ceiling, for a sign over a corridor with two faces.

@export var text := "WARD"
@export var hand := ""
@export var height := 0.09 ## Of the letters, in meters.
@export var hangs := 0.0

const BLUE := "#17307f r0.22"
const WHITE := "#ece9de r0.22"


func _ready() -> void:
	var font := Lettering.font("sign")
	var lines := text.split("\n")
	var wide := 0.0
	for line: String in lines:
		wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x / 64.0 * height)
	var pointing := height * 2.4 if not hand.is_empty() else 0.0
	var size := Vector2(wide + pointing + height * 1.5, lines.size() * height * 1.3 + height * 0.9)
	var deep := 0.03 if hangs > 0.0 else 0.012
	var middle := 0.0 if hangs > 0.0 else deep / 2.0
	rounded(Vector3(size.x, size.y, deep), 0.005, Vector3(0, 0, middle), WHITE)
	rounded(Vector3(size.x - 0.024, size.y - 0.024, deep + 0.003), 0.005, Vector3(0, 0, middle), BLUE)
	for face: int in (2 if hangs > 0.0 else 1):
		var front := pivot(Vector3(0, 0, middle))
		front.rotation.y = PI * face
		var way := 1.0 if hand == "right" else -1.0
		if face == 1:
			way = -way
		var words_at := -way * pointing / 2.0 if not hand.is_empty() else 0.0
		var label := words(text, height, Vector3(words_at, 0, deep / 2.0 + 0.003), Color("ece9de"), "sign", front)
		label.line_spacing = -2.0
		if not hand.is_empty():
			_point(front, Vector3(way * (size.x / 2.0 - height * 1.5), 0, deep / 2.0 + 0.002), way)
	if hangs > 0.0:
		for side: float in [-1.0, 1.0]:
			cylinder(0.006, hangs, Vector3(side * (size.x / 2.0 - 0.08), size.y / 2.0 + hangs / 2.0, 0), "#b9bcbc r0.28 m0.85")


## A small pointing hand: a cuff, a fist and one long finger.
func _point(front: Node3D, at: Vector3, way: float) -> void:
	var u := height
	for piece: Array in [[Vector2(0.28, 0.8), Vector2(-0.95, 0)], [Vector2(0.8, 0.72), Vector2(-0.35, -0.04)], [Vector2(0.9, 0.2), Vector2(0.45, 0.2)], [Vector2(0.34, 0.2), Vector2(-0.12, 0.42)]]:
		var of: Vector2 = piece[0]
		var where: Vector2 = piece[1]
		rounded(Vector3(of.x * u, of.y * u, 0.003), 0.0012, at + Vector3(way * where.x * u, where.y * u, 0), WHITE, front)
