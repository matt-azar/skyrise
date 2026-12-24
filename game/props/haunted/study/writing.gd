class_name HauntedStudyWriting
extends HauntedProp
## Writing, and handprints, that only a spirit lantern's green light shows. The origin is
## on the wall, or on whatever it is written on, and it faces +Z.

@export_multiline var text := ""
@export var height := 0.09
@export var prints := 0
@export var reach := 4.2


func _ready() -> void:
	var under := pivot(Vector3.ZERO)
	var label := words(text, height, Vector3(0, 0, 0.004), Color("a8f0c0"), "hand", under)
	label.line_spacing = -10
	label.render_priority = 1
	for i: int in prints:
		_print(under, Vector3(-0.5 + i * 0.42 + sin(i * 3.0) * 0.1, -0.5 - 0.14 * (i % 2), 0.004), 1.0 if i % 2 else -1.0)
	HauntedVeil.over(under, reach)


func _print(parent: Node3D, at: Vector3, side: float) -> void:
	var hand := pivot(at, parent)
	hand.rotation.z = side * 0.25
	var glow := "#7fd8a0 g0.7 a0.5"
	var palm := ball(0.5, Vector3.ZERO, glow, hand)
	palm.scale = Vector3(0.075, 0.085, 0.003)
	for i: int in 5:
		var angle := (i - 2) * 0.27 + (0.5 * side if i == (4 if side > 0.0 else 0) else 0.0)
		var long := [0.05, 0.068, 0.075, 0.068, 0.05][i] as float
		var finger := ball(0.5, Vector3(-sin(angle) * -0.07, cos(angle) * 0.075, 0), glow, hand)
		finger.scale = Vector3(0.017, long, 0.003)
		finger.rotation.z = -angle
