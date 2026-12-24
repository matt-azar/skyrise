extends Prop
## A stone cat. It purrs. It has looked somewhere new on every visit.


func _ready() -> void:
	Blocks.add_shape(self, "Shape", Vector3(0.15, 0.3, 0.26), Vector3(0, 0.15, -0.02))
	var way := Garden.of(self).visits * 47 % 80 - 40
	Ironwork.model_in(self).rotation_degrees.y = way
	handle("Stroke the cat", Vector3(0.24, 0.36, 0.34), Vector3(0, 0.18, -0.02), func(_player: Player) -> void:
		sound("greenhouse_purr", Vector3(0, 0.2, 0), -4.0)
		fact("greenhouse_cat"))
