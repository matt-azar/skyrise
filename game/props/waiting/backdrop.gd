extends Prop
## A blue paper wall with heights ruled on it, and two painted feet.


func _ready() -> void:
	var lines: Array = []
	for i: int in 13:
		var y := 1.2192 + i * 0.0762 # From four feet, every three inches.
		var is_foot := i % 4 == 0
		lines.append([Blocks.box_mesh(Vector3(1.5 if is_foot else 1.3, 0.009 if is_foot else 0.004, 0.002), "#2f4a52 r0.9"), WaitingKit.at(0, y, 0.022)])
		if is_foot:
			for side: float in [-0.86, 0.86]:
				words("%d'" % (4 + i / 4), 0.11, Vector3(side, y, 0.024), Color("2f4a52"), "sign")
	part(WaitingKit.join(lines), Vector3.ZERO)
	var feet: Array = []
	for side: float in [-1.0, 1.0]:
		var place := WaitingKit.at(side * 0.12, 0.004, 1.05, Vector3(0, side * 0.12, 0))
		feet.append([Blocks.cylinder_mesh(Vector3(0.1, 0.002, 0.1), "#c9a23a r0.8"), place * WaitingKit.at(0, 0, 0.09)])
		feet.append([Blocks.box_mesh(Vector3(0.085, 0.002, 0.13), "#c9a23a r0.8"), place * WaitingKit.at(0, 0, 0.03)])
		feet.append([Blocks.cylinder_mesh(Vector3(0.08, 0.002, 0.08), "#c9a23a r0.8"), place * WaitingKit.at(0, 0, -0.075)])
	part(WaitingKit.join(feet), Vector3.ZERO)
