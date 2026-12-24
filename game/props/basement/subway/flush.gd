extends Prop
## A toilet with a seat of oak and a cistern on the wall.

var _full := true


func _ready() -> void:
	var seat := Seat.new()
	seat.position = Vector3(0, 0.44, 0.4)
	seat.size = Vector3(0.44, 0.9, 0.5)
	add_child(seat)
	handle("Pull the chain", Vector3(0.16, 0.7, 0.16), Vector3(0.2, 1.35, 0.2), func(_player: Player) -> void:
		if not _full:
			sound("subway_ratchet", Vector3(0, 1.9, 0.1), -16.0, 0.6)
			return
		_full = false
		sound("flush", Vector3(0, 0.6, 0.3), -4.0)
		await get_tree().create_timer(9.0).timeout
		_full = true)
