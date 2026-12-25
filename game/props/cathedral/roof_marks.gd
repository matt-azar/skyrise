class_name CathedralRoofMarks
extends Prop
## Marks on timber and stone: words given as [text, height, x, y, z, turn x, turn y, turn z] in
## degrees, joined into one mesh. The carpenters cut their numbers in the oak before they climbed.

@export var marks: Array = []
@export var paint := "#1d120b r0.95"
@export var font := "serif_bold"
@export var seen_from := 16.0


func _ready() -> void:
	var made := BowlingAssembly.new()
	for one: Array in marks:
		made.text(String(one[0]), float(one[1]), Vector3(float(one[2]), float(one[3]), float(one[4])), paint, font, Vector3(float(one[5]), float(one[6]), float(one[7])))
	part(made.build(), Vector3.ZERO).visibility_range_end = seen_from
