extends Prop
## Two small monitors on a desk: what is going out, and what waits behind it.


func _ready() -> void:
	for data: Array in [[&"program", -0.36], [&"continuity", 0.36]]:
		var screen := TvScreen.make(data[0], Vector2(0.6, 0.3375))
		screen.position = Vector3(data[1], 0.232, 0.143)
		add_child(screen)
