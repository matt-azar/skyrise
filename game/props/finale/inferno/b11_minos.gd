class_name B11Minos
extends Prop
## Minos, who winds his tail round himself as often as there are circles to go down. He sits on
## the throne that is carved with the ruins, and is more than twice as large as a man.

const SIZE := 2.9


func _ready() -> void:
	var stone := FinaleFigures.stone(Color("#7d736c"), 0.6, 0.0, 0.3)
	stone.set_shader_parameter(&"seen", Vector2(0.35, 0.8))
	stone.set_shader_parameter(&"rim", 0.1)
	var figure := FinaleFigures.one("b11_minos", stone)
	figure.scale = Vector3.ONE * SIZE
	figure.position.y = -0.05
	add_child(figure)
	var solid := StaticBody3D.new()
	add_child(solid)
	Blocks.add_shape(solid, "Shape", Vector3(2.4, 4.0, 2.6), Vector3(0, 2.0, 0.3))
