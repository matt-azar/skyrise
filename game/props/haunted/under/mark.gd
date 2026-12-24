class_name HauntedMark
extends Prop
## Something painted, chalked or grown on a wall: a stencil from
## art/textures/haunted_under, words, or both. It faces +Z.

@export var picture := ""
@export var wide := 0.4
@export var high := 0.4
@export var color := "d8d0c0"
@export var text := ""
@export var letter := 0.09
@export var font := "hand"
## Turned clockwise, in degrees.
@export var tilt := 0.0
## Only the spirit lantern shows it.
@export var veiled := false
@export var reach := 4.2


func _ready() -> void:
	var tint := Color(color)
	var holder := pivot(Vector3(0, 0, 0.004))
	holder.rotation.z = -deg_to_rad(tilt)
	if not picture.is_empty():
		HauntedUnder.stencil(self, picture, Vector2(wide, high), Vector3.ZERO, tint, holder, 1.0 if veiled else 0.0)
	if not text.is_empty():
		var made := words(text, letter, Vector3(0, 0, 0.002), tint, font, holder)
		made.shaded = not veiled
		made.visibility_range_end = 14.0
	if veiled:
		HauntedVeil.over(holder, reach)
