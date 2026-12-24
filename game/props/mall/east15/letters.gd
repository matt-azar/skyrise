extends Prop
## Big solid letters for over a shop's door, lit from within.

const Kit := preload("res://game/props/mall/east15/kit.gd")

@export var text := "TOYS"
## One color for each letter, over and over.
@export var colors := "#ff8fc0"
@export var font := "round"
@export var height := 0.4
@export var spacing := 1.0
## Letters lean and hop by this much.
@export var bounce := 0.0
@export var glow := 1.5


func _ready() -> void:
	Kit.gather(self)
	var tints := colors.split(",")
	var face := Lettering.font(font)
	var unit := height / 34.0
	var wide := 0.0
	for letter: String in text:
		wide += face.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * unit * spacing
	var lit := Kit.new()
	var shell := Kit.new()
	var x := -wide / 2.0
	for i: int in text.length():
		var step := face.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * unit * spacing
		var side := 1.0 if i % 2 else -1.0
		if text[i] != " ":
			var place := Kit.turned(x + step / 2.0, side * bounce * height, 0.06, Vector3(0, 0, side * bounce * 40.0))
			lit.words(text[i], font, height, 0.03, place, tints[i % tints.size()])
			place.origin.z = 0.02
			shell.words(text[i], font, height * 1.0, 0.05, place, "#2a1228")
		x += step
	part(lit.mesh(0.5, 0.0, glow), Vector3.ZERO)
	part(shell.mesh(), Vector3.ZERO)
