extends Prop
## An empty plinth, kept for a machine that is being repaired.


func _ready() -> void:
	lamp(Vector3(0, 1.9, 0.2), Color(1.0, 0.88, 0.7), 0.6, 1.7)
	Blocks.light_from_probes(self)
