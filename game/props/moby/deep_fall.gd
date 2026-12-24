class_name MobyDeepFall
extends Prop
## A whale that died of age and came down here: ribs to walk between, a skull and
## a jaw. Each rib on one side sounds its own note.

const FIRST := -3.1 # The first rib, from the prop's origin
const APART := 0.78
const NOTES: Array[int] = [0, 3, 5, 7, 10, 12, 15, 17, 19]


func _ready() -> void:
	MobyDeep.add(self, "ribs", null, Vector3(12.8, 0, 0))
	MobyDeep.add(self, "skull", null, Vector3(-5.0, 0.02, -0.2), Vector3(2, 22, -4))
	MobyDeep.add(self, "jaw", null, Vector3(0.9, 0.04, 3.05), Vector3(0, 12, 0))
	for i: int in NOTES.size():
		var note := NOTES[i]
		handle("Rap on the rib", Vector3(0.27, 1.1, 0.5), Vector3(FIRST + APART * i + 0.05, 1.2, -1.36), func(_player: Player) -> void:
			sound("moby_deep_rib", Vector3(FIRST + APART * i, 1.3, -1.35), 0.0, pow(2.0, note / 12.0) * 0.5))
