class_name RestCellarChalk
extends Prop
## Words chalked or painted on something flat, facing +Z.

@export_multiline var text := ""
@export var height := 0.1
@export var color := "#e9e6da"
@export var font := "hand"
@export var tilt := 0.0


func _ready() -> void:
	var made := words(text, height, Vector3(0, 0, 0.004), Color(color), font)
	made.rotation.z = deg_to_rad(tilt)
	made.modulate.a = 0.85
	made.visibility_range_end = 16.0
