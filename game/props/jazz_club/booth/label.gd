class_name LullBoothLabel
extends Control
## The round paper label in the middle of a disc, as it is typed and written on.

const PIXELS := 448
const INK := Color("241b18")

var title := ""
var tune := ""
var credit := ""
var number := 0
## The one for a record whose every part was the player's.
var gold := false
## The mark after the last letter while the title is being written.
var caret := false


func _init() -> void:
	size = Vector2.ONE * PIXELS


func _draw() -> void:
	var middle := size / 2.0
	var whole := PIXELS / 2.0
	draw_circle(middle, whole, Color("d9a441") if gold else Color("e9dcbd"), true, -1.0, true)
	if number > 0 or caret:
		var band := Color("7a4a12") if gold else Color("c5694a")
		draw_arc(middle, whole - 13.0, 0.0, TAU, 96, band, 8.0, true)
		draw_arc(middle, whole - 25.0, 0.0, TAU, 96, band, 2.0, true)
		_write("THE LULL", "deco", 58, 122.0, band.darkened(0.25))
		_write(title + ("|" if caret else ""), "hand", 58, 200.0, Color("22336e"))
		_write(tune, "typed", 22, 296.0, INK)
		_write(credit, "typed", 19, 326.0, INK)
		_write("No. %d" % number if number > 0 else "", "typed", 18, 366.0, INK)
		_write("78 R.P.M.   1:47", "typed", 14, 396.0, INK)
	draw_circle(middle, 9.0, Color("0b0b0d"), true, -1.0, true)


func _write(text: String, font: String, points: int, base: float, ink: Color) -> void:
	if text.is_empty():
		return
	var face := Lettering.font(font)
	var half := PIXELS / 2.0 - 34.0
	var away := base - PIXELS / 2.0
	var room := 2.0 * sqrt(maxf(half * half - away * away, 400.0))
	while points > 11 and face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room:
		points -= 2
	var wide := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_string(face, Vector2((PIXELS - wide) / 2.0, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)
