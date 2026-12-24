class_name LibStacksTube
extends Prop
## A speaking tube to the desk. Blowing into it sounds the whistle at the other end.


func _ready() -> void:
	handle("Blow into the tube", Vector3(0.2, 0.36, 0.2), Vector3(0, 1.52, 0.08), func(_player: Player) -> void:
		sound("lib_stacks_tube", Vector3(0, 1.55, 0.1), -8.0))
