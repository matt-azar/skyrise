class_name HauntedFrontPorchLight
extends Prop
## The lantern over the front door.


func _ready() -> void:
	HauntedFlame.add_to(self, Vector3(0, 0.03, 0), 2.6)
