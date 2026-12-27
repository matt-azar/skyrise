extends Prop
## The seismometer under its silver skirt. It feels everything, and tells the drum in the laboratory.


func _ready() -> void:
	handle("Tap the seismometer", Vector3(0.45, 0.45, 0.45), Vector3(0, 0.24, 0), func(_player: Player) -> void:
		sound("clink", Vector3(0, 0.4, 0), -8.0, 0.6)
		var base := MoonBase.of(self)
		if base != null:
			base.tell(&"thump", {"at": global_position, "size": 0.12}))
	MoonBase.outdoors(self)
