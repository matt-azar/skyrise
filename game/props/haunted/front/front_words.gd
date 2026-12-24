class_name HauntedFrontWords
extends Prop
## Painted or carved words, one line below another. Facing +Z, with the middle
## of the first line at the origin. `veiled` ones only show by spirit light.

@export var lines: Array = []
## Letter height of each line, in meters. The last one goes on for the rest.
@export var heights: Array = [0.12]
@export var color := "c9a258"
@export var font := "serif_bold"
@export var veiled := false
@export var reach := 4.2


func _ready() -> void:
	var y := 0.0
	var all := pivot(Vector3.ZERO)
	for i: int in lines.size():
		var tall := float(heights[mini(i, heights.size() - 1)])
		if i > 0:
			y -= tall * 0.72
		var label := words(String(lines[i]), tall, Vector3(0, y, 0), Color(color), font, all)
		label.shaded = not veiled
		label.double_sided = false
		if veiled:
			label.modulate = Color(0.62, 1.0, 0.82) if color == "c9a258" else Color(color)
		y -= tall * 0.72
	if veiled:
		HauntedVeil.over(all, reach)
