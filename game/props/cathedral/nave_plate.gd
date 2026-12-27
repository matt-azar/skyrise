extends Prop
## A name and a verse cut in the front of a pedestal or painted on a board: each line is its
## height in meters and its text.

@export var lines: Array = []
@export var at: Array = [0.0, 0.5, 0.3] ## The middle of the first line.
@export var ink := "2b2620"


func _ready() -> void:
	var place := Vector3(at[0], at[1], at[2])
	for line: Array in lines:
		var size := float(line[0])
		var label := words(line[1], size, place, Color(ink), "serif_bold" if size > 0.03 else "serif")
		label.visibility_range_end = 12.0
		place.y -= size * 1.3
