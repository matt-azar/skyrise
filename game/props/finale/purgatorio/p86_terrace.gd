class_name P86Terrace
extends Prop
## Who stands before the fire: the angel that sends people in, one with his hands clasped,
## and his guide. And what grows in the cracks.


func _ready() -> void:
	var scene := P86Scene.of(self)
	var marble := FinaleFigures.stone(Color("#e6ddd0"), 0.55, 0.0, 0.2)
	marble.set_shader_parameter(&"rim", 0.22)
	marble.set_shader_parameter(&"seen", Vector2(1.0, 0.6))
	marble.set_shader_parameter(&"shine", 0.10)
	for row: Array in [["p86_angel", -9.6, 2.1, 35.0, 1.12], ["p86_dante", -11.9, -1.45, 82.0, 1.0], ["p86_virgil", -10.7, -2.55, 140.0, 1.0]]:
		var one := FinaleFigures.one(row[0], marble)
		var x: float = row[1]
		one.position = Vector3(x, 0.02, P86Scene.arc(x) + float(row[2]))
		one.rotation.y = deg_to_rad(row[3])
		one.scale = Vector3.ONE * float(row[4])
		scene.night.add_child(one)
		Blocks.add_shape(self, String(row[0]), Vector3(0.55, 1.9, 0.55), one.position + Vector3.UP * 0.95)
