extends Prop
## The lounger that is always warm.

const REMARKS: Array[String] = ["The lounger is warm. The towel is damp.", "Still warm.", "Warm, and a little more reclined than you left it.", "Somebody keeps this one for you."]

var _times := 0


func _ready() -> void:
	var towel := rounded(Vector3(0.5, 0.012, 0.95), 0.005, Vector3(0, 0.397, 0.32), "#f08a6c r0.95")
	towel.rotation.y = 0.06
	rounded(Vector3(0.505, 0.0125, 0.06), 0.005, Vector3(0, 0, 0.3), "#ecdcb6 r0.95", towel)
	var glasses := pivot(Vector3(0.2, 0.41, 0.62)) # Left behind
	for side: float in [-1.0, 1.0]:
		ball(0.022, Vector3(side * 0.03, 0.012, 0), "#17130f r0.15", glasses).scale = Vector3(1.0, 0.7, 0.25)
		tube([Vector3(side * 0.05, 0.012, 0), Vector3(side * 0.05, 0.006, -0.11)] as Array[Vector3], 0.0025, "#c8452f r0.3", glasses)
	tube([Vector3(-0.05, 0.018, 0), Vector3(0.05, 0.018, 0)] as Array[Vector3], 0.003, "#c8452f r0.3", glasses)
	var seat := get_node_or_null(^"Seat1") as Seat
	if seat != null:
		seat.used.connect(func(_player: Player) -> void:
			Captions.say(self, REMARKS[mini(_times, REMARKS.size() - 1)], 3.5)
			_times += 1)
