extends Prop
## A kneeling desk. Its seat is the hassock, so the eyes come down low.


func _ready() -> void:
	for node: Node in get_children():
		if node is Seat:
			(node as Seat).prompt = "Kneel"
