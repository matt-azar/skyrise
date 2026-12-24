extends Prop
## Lettering for a sign whose board is made of boxes: rows of [words, letter
## height, x, y, z, color, font].

@export var rows: Array = []


func _ready() -> void:
	for row: Array in rows:
		words(row[0], row[1], Vector3(row[2], row[3], row[4]), Color(String(row[5])), row[6] if row.size() > 6 else "bold")
