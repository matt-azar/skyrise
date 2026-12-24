class_name SuburbLabel
extends Prop
## Words on a sign, a wall or the back of the sky.

## Each line is [text, height, x, y, z] and then, if wanted, color and font.
@export var lines: Array = []


func _ready() -> void:
	for line: Array in lines:
		words(String(line[0]), float(line[1]), Vector3(line[2], line[3], line[4]), Color(String(line[5]) if line.size() > 5 else "#1d1d1f"), String(line[6]) if line.size() > 6 else "sign")
