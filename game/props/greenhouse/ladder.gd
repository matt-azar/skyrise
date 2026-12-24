extends Prop
## A stepladder to stand on, for a better view.


func _ready() -> void:
	var top := Seat.new()
	top.name = "Top"
	top.position = Vector3(0, 1.66, -0.02)
	top.size = Vector3(0.6, 1.5, 1.05)
	add_child(top)
	top.prompt = "Climb the ladder"
	top.used.connect(func(_player: Player) -> void:
		for i: int in 3:
			get_tree().create_timer(0.16 * i).timeout.connect(func() -> void:
				if is_inside_tree():
					sound("step_hard_%d" % (i * 2), Vector3(0, 0.4 + i * 0.3, 0.2), -6.0, 0.8)))
