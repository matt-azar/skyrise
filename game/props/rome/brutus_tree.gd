extends Prop
## A tree of the orchard, or ivy on its wall.

@export var grows := "pear"


func _ready() -> void:
	RomeBrutusModels.add(self, grows, Vector3.ZERO, Flora.material(0.25))
