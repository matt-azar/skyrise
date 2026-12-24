extends Prop
## The clock over the bar. It ticks, and it is a quarter to two, or a little after.


func _ready() -> void:
	const NIGHT := "#101119 r0.25"
	const COPPER := "#c77a55 r0.3 m0.9"
	var still := pivot(Vector3.ZERO)
	still.rotation.x = PI / 2.0
	lathe([Vector2(0, 0), Vector2(0.27, 0), Vector2(0.27, 0.03), Vector2(0.255, 0.05), Vector2(0.24, 0.05), Vector2(0.235, 0.034), Vector2(0, 0.034)], Vector3.ZERO, COPPER, still)
	lathe([Vector2(0, 0.0345), Vector2(0.236, 0.0345)], Vector3.ZERO, "#efe2c6 r0.5 g0.25", still)
	BarMesh.merge(still)
	var marks := pivot(Vector3(0, 0, 0.0355))
	for i: int in 12:
		var angle := i * TAU / 12.0
		var ray := box(Vector3(0.018 if i % 3 == 0 else 0.008, 0.05 if i % 3 == 0 else 0.032, 0.002), Vector3(sin(angle), cos(angle), 0) * 0.2, NIGHT, marks)
		ray.rotation.z = -angle
	var minutes := 47.0
	for hand: Array in [[(1.0 + minutes / 60.0) / 12.0, 0.115, 0.016, 0.004], [minutes / 60.0, 0.175, 0.01, 0.008]]:
		var angle := float(hand[0]) * TAU
		var arm := box(Vector3(hand[2], float(hand[1]) + 0.03, 0.002), Vector3(sin(angle), cos(angle), 0) * (float(hand[1]) / 2.0 - 0.015) + Vector3(0, 0, hand[3]), NIGHT, marks)
		arm.rotation.z = -angle
	cylinder(0.013, 0.008, Vector3(0, 0, 0.008), COPPER, marks).rotation.x = PI / 2.0
	BarMesh.merge(marks)
