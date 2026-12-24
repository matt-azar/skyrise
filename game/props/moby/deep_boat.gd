class_name MobyDeepBoat
extends Prop
## A whaleboat stove by a whale. Its seats still face the right way. The tub
## beside it has its line run out.

const LEAN := Vector3(13.0, 0, 2.5)


func _ready() -> void:
	MobyDeep.add(self, "boat", null, Vector3(0, 0.02, 0), LEAN)
	MobyDeep.add(self, "oar", null, Vector3(-2.7, 0.1, 1.25), Vector3(0, 14, 0))
	MobyDeep.add(self, "oar", null, Vector3(0.6, 0.86, -0.5), Vector3(0, 158, 11))
