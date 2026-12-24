extends "res://game/props/lobby/mop_bucket.gd"
## Mr. Abel's bucket and mop. What it wipes, stays wiped until nobody is looking.


func _stroke(by: Player, held: Held) -> void:
	var worked: bool = not held.data.get("busy", false) and int(held.data.wet) > 0
	super(by, held)
	if worked and by.is_inside_tree():
		var at := by.global_position + Basis(Vector3.UP, by.yaw) * Vector3(0, 0, -1.15)
		by.get_tree().call_group(GymBaths.WET, &"mopped", at)
