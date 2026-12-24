extends Prop
## Her name and port on the stern, and her name again on a board by the gangway.


func _ready() -> void:
	var faded := Color("b7a77f")
	for line: Array in [["PEQUOD", 0.32, 0.79], ["NANTUCKET", 0.15, 0.50]]:
		var label := words(line[0], line[1], Vector3(-17.626 - 0.225 * (line[2] - 0.72), line[2], 0), faded, "serif_bold")
		label.rotation = Vector3(0.221, -PI / 2.0, 0)
		label.rotation_order = EULER_ORDER_YXZ
	rounded(Vector3(2.0, 0.27, 0.035), 0.012, Vector3(-4.9, 0.71, -4.075), "#2a241e r0.7").rotation.x = 0.06
	for end: float in [-1.0, 1.0]:
		ball(0.05, Vector3(-4.9 + end * 1.0, 0.71, -4.09), "#cfc3a4 r0.5")
	var board := words("PEQUOD", 0.235, Vector3(-4.9, 0.70, -4.10), faded, "serif_bold")
	board.rotation = Vector3(-0.06, PI, 0)
