extends Prop
## The seismometer under its silver skirt. It feels everything, and tells the drum in the laboratory.


func _ready() -> void:
	words("DO NOT TAP", 0.03, Vector3(0, 0.31, 0.213), Color("2a2d2e"), "sign")
	handle("Tap it", Vector3(0.45, 0.45, 0.45), Vector3(0, 0.24, 0), func(_player: Player) -> void:
		sound("clink", Vector3(0, 0.4, 0), -8.0, 0.6)
		var base := MoonBase.of(self)
		if base != null:
			base.tell(&"thump", {"at": global_position, "size": 0.12})
		Captions.say(self, "Somewhere in the laboratory, a pen jumps."))
	MoonBase.outdoors(self)
