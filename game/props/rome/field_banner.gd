extends Prop
## A standard left standing in the field, or leaning where somebody dropped it.

@export var side := 0
@export var tall := 2.9
@export var wide := 0.72
@export var torn := 0.14
## Degrees it has sunk over.
@export var lean := 0.0


func _ready() -> void:
	var pole := RomeField.standard(self, self, side, tall, wide, torn)
	pole.rotation.z = deg_to_rad(lean)
	Blocks.add_shape(self, "Pole", Vector3(0.1, 1.8, 0.1), Vector3(0, 0.9, 0))
