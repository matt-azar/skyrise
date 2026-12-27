extends Prop
## Half of the altar rail, with three cushions to kneel on.


func _ready() -> void:
	for node: Node in get_children():
		if node is Seat:
			(node as Seat).prompt = "Kneel"
