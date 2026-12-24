extends Prop
## A big round button that starts the winter window, wherever it is.

@export var window := "MarloweSnow"

var _button: MeshInstance3D


func _ready() -> void:
	cylinder(0.075, 0.02, Vector3(0, 0, 0.01), "brass").rotation.x = PI / 2.0
	_button = cylinder(0.05, 0.03, Vector3(0, 0, 0.03), "#58e0d8 r0.2 g0.5")
	_button.rotation.x = PI / 2.0
	words("SNOW", 0.045, Vector3(0, 0.12, 0.004), Color("f4ead8"), "sign")
	handle("Make it snow", Vector3(0.2, 0.2, 0.1), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		var tween := create_tween()
		tween.tween_property(_button, "position:z", 0.018, 0.07)
		tween.tween_property(_button, "position:z", 0.03, 0.15)
		sound("button", Vector3.ZERO, -8.0)
		var there := get_parent().get_node_or_null(window)
		if there != null:
			there.call(&"start"))
