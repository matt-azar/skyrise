extends Prop
## The rope that draws the stage curtain, tied off at a cleat on the wall.

var _rope: Node3D


func _ready() -> void:
	_rope = pivot(Vector3.ZERO)
	for x: float in [-0.05, 0.05]:
		tube([Vector3(x, 0.35, 0.08), Vector3(x, 3.45, 0.08)], 0.014, "#b89a5c r0.9", _rope)
	lathe([Vector2(0.0001, -0.2), Vector2(0.05, -0.2), Vector2(0.045, -0.03), Vector2(0.02, 0)], Vector3(-0.05, 0.95, 0.08), "hotel_velvet_red", _rope)
	handle("Pull the curtain rope", Vector3(0.28, 1.3, 0.2), Vector3(0, 1.25, 0.1), func(_player: Player) -> void:
		var tug := create_tween().set_trans(Tween.TRANS_SINE)
		tug.tween_property(_rope, "position:y", -0.3, 0.5)
		tug.tween_property(_rope, "position:y", 0.0, 0.9)
		get_tree().call_group(HotelStageCurtain.GROUP, &"pull"))
