extends "res://game/props/hotel/shoe_machine.gd"
## The club's shoe-shine machine: the same works, in the club's colors.


func _ready() -> void:
	super()
	for child: Node in get_children():
		var label := child as Label3D
		if label == null:
			continue
		label.font = Lettering.font("round")
		label.modulate = Color("f1ece0")
		if label.text.length() > 6:
			label.text = "SHINE"
			label.pixel_size *= 2.2
