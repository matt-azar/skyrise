class_name CasinoNeonLetter
extends Prop
## A loose letter from a sign that is gone. Its glass is dark.

@export var letter := "I"
@export var at := Vector3(0, 0.5, 0)
@export var tall := 0.5


func _ready() -> void:
	var glass := CasinoNeonLook.Glass.new()
	var known: Dictionary = CasinoNeonLook.data().letters[letter]
	for flat: Array in known.strokes:
		var line := PackedVector2Array()
		for point: Vector2 in CasinoNeonLook.line_of(flat):
			line.append(Vector2(at.x + (point.x - float(known.wide) / 2.0) * tall, at.y + point.y * tall))
		glass.add(line, at.z + 0.05, Color("ffb45c"), 1048575, 0.0, 0.028, 0.01, 0.16)
	glass.build(self)
	glass.power(0.0)
