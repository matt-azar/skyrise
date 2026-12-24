class_name MobyDeepThings
extends Prop
## Sculpted things that only lie there: `ids` from deep_models.glb.

@export var ids := PackedStringArray()


func _ready() -> void:
	for id: String in ids:
		MobyDeep.add(self, id, MobyDeep.thing(0.25))
