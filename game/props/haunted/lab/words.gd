class_name HauntedLabWords
extends Prop
## Painted, carved or hidden words. `hidden` ones only show in spirit light.
## In floor data, put a line break in `text` as "|".

@export var text := ""
@export var height := 0.1
@export var color := "1c1610"
@export var face := "serif_bold"
@export var hidden := false


func _ready() -> void:
	var holder := pivot(Vector3.ZERO)
	var label := words(text.replace("|", "\n"), height, Vector3.ZERO, Color(color), face, holder)
	label.line_spacing = -8.0
	if hidden:
		label.shaded = false
		HauntedVeil.over(holder)
	else:
		label.shaded = true
	label.visibility_range_end = 20.0
