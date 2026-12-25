class_name HauntedSheeted
extends Prop
## Something tall under a dust sheet. It is a hat stand.


func _ready() -> void:
	handle("Lift the sheet", Vector3(0.6, 1.5, 0.6), Vector3(0, 0.9, 0), _on_used)


func _on_used(_player: Player) -> void:
	sound("rustle", Vector3(0, 1.2, 0), -8.0, 0.7)
	Captions.say(self, "It is a hat stand.")
