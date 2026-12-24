extends Prop
## A cup of coffee on a café table. It can be sipped.


func _ready() -> void:
	cylinder(0.0315, 0.001, Vector3(0, 0.036, 0), "#2a150b r0.08")
	handle("Take a sip", Vector3(0.14, 0.09, 0.14), Vector3(0, 0.045, 0), func(_player: Player) -> void:
		sound("slurp", Vector3.ZERO, -18.0, 1.1))
