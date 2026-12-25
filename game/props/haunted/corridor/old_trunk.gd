extends HauntedProp
## A traveling trunk that stays shut.

@export var hide := Color("5a4028")


func _ready() -> void:
	dye(self, "hide", hide)
