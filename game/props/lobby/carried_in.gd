extends Prop
## Models brought in after the light was baked, lit by the probes instead.


func _ready() -> void:
	Blocks.light_from_probes(self)
