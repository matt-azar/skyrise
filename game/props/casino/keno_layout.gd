class_name CasinoKenoLayout
extends Control
## The betting cloth of the derby, printed anew before each race: a column for each horse
## and a row each for win, place and show.

const PIXELS := Vector2i(1840, 380)
const SIZE := Vector2(2.3, 0.475)
const HEAD := 110.0
const LEFT := 130.0

var names: Array[String] = []
var looks: Array[Dictionary] = []
var prices: Array[Array] = [] # By kind, then by horse.
var chosen := Vector2i(-1, -1) # Horse, kind.
var result: Array[int] = []


## The middle of a square, from the middle of the cloth in metres.
static func square(horse: int, kind: int) -> Vector3:
	var wide := (PIXELS.x - LEFT) / 7.0
	var tall := (PIXELS.y - HEAD) / 3.0
	var at := Vector2(LEFT + wide * (horse + 0.5), HEAD + tall * (kind + 0.5))
	return Vector3((at.x / PIXELS.x - 0.5) * SIZE.x, 0, (at.y / PIXELS.y - 0.5) * SIZE.y)


func _draw() -> void:
	var gold := Color("d9b25a")
	draw_rect(Rect2(Vector2.ZERO, size), Color("123c33"))
	var wide := (PIXELS.x - LEFT) / 7.0
	var tall := (PIXELS.y - HEAD) / 3.0
	for kind: int in 3:
		CasinoKenoKit.write(self, CasinoKenoRace.KINDS[kind].to_upper(), Vector2(LEFT / 2.0, HEAD + tall * (kind + 0.5)), 36, "sign", gold, LEFT - 14)
	for horse: int in names.size():
		var x := LEFT + wide * horse
		var silks := CasinoKenoHorse.SILKS[int(looks[horse].silks)]
		var on := Color("1a1613") if silks.get_luminance() > 0.35 else Color("fff4d8")
		draw_rect(Rect2(x + 5, 8, 62, HEAD - 18), silks)
		draw_rect(Rect2(x + 5, 8, 62, HEAD - 18), gold, false, 2.0)
		CasinoKenoKit.write(self, str(horse + 1), Vector2(x + 36, HEAD / 2.0 - 1), 58, "sign", on)
		CasinoKenoKit.write(self, names[horse].to_upper(), Vector2(x + 72 + (wide - 78) / 2.0, HEAD / 2.0), 30, "sign", Color("f6e7bd"), wide - 84)
		for kind: int in 3:
			var spot := Rect2(x, HEAD + tall * kind, wide, tall).grow(-3)
			if chosen == Vector2i(horse, kind):
				draw_rect(spot, Color(0.95, 0.7, 0.25, 0.42))
			if result.size() > kind and result.slice(0, kind + 1).has(horse):
				draw_rect(spot, Color(0.85, 0.25, 0.16, 0.4))
			draw_rect(spot, gold if chosen != Vector2i(horse, kind) else Color("fff0b8"), false, 5.0 if chosen == Vector2i(horse, kind) else 2.0)
			if not prices.is_empty():
				CasinoKenoKit.write(self, CasinoKenoRace.written(prices[kind][horse]), spot.position + Vector2(spot.size.x * 0.27, spot.size.y / 2.0), 46, "sign_light", Color("fff2cc"), spot.size.x * 0.5)
