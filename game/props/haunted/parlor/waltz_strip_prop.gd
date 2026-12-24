extends Prop
## A strip of Odile's last page by itself, such as one on a wall for the lantern.

@export var index := 0
@export var veiled := false


func _ready() -> void:
	HauntedWaltzStrip.add_to(self, index, Vector3(0, 0, 0.012), Vector3(0, 0, 0.05), veiled)
