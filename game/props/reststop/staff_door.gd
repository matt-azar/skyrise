extends Prop
## The door to the store's back room. It is locked.


func _ready() -> void:
	words("EMPLOYEES", 0.07, Vector3(0, 1.6, 0.0292), Color(0.8, 0.85, 0.84), "sign")
	box(Vector3(0.84, 0.006, 0.01), Vector3(0, 0.005, 0.024), "#ffe0b0 g1.2")
	handle("Try the door", Vector3(0.9, 1.9, 0.08), Vector3(0, 1.05, 0.05), func(_player: Player) -> void:
		sound("reststop_locked", Vector3(0.35, 1.0, 0.04), -6.0)
		Captions.say(self, "The door is locked."))
