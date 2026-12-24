class_name MobyDeepShell
extends Prop
## A triton's shell on a rock. On land you hear the sea in them.


func _ready() -> void:
	MobyDeep.add(self, "rock_3", null, Vector3(0, 0.1, 0), Vector3(0, 40, 0))
	MobyDeep.add(self, "shell", MobyDeep.thing(0.4), Vector3(0, 0.62, 0), Vector3(0, -20, 6))
	handle("Listen to the shell", Vector3(0.55, 0.4, 0.4), Vector3(0, 0.78, 0), func(_player: Player) -> void:
		sound("moby_deep_shell", Vector3(0, 0.8, 0), 0.0)
		Captions.say(self, "You can hear the street.", 5.0))
