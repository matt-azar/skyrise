class_name MobyHoldPip
extends Prop
## Pip's bunk, the smallest, up in the bow. The origin is on the
## mattress, under his pillow, and the bunk runs along +Z.


func _ready() -> void:
	var berth := MobyHoldBerth.new()
	berth.name = "Berth"
	berth.bed = Vector3(0.6, 0.3, 1.5)
	add_child(berth)
	var kit := MobyHoldKit.new()
	kit.box(Vector3(0.6, 0.09, 1.5), Vector3(0, -0.05, 0.45), "#7f755f", 0.035)
	kit.box(Vector3(0.36, 0.08, 0.2), Vector3(0, 0.02, -0.14), "linen", 0.035)
	kit.box(Vector3(0.62, 0.035, 0.85), Vector3(0.0, 0.005, 0.74), "red", 0.016)
	kit.box(Vector3(0.6, 0.02, 0.09), Vector3(0.0, 0.02, 0.36), "mustard", 0.008)
	# A little tin star on a thread, over the pillow.
	kit.rod([Vector3(0.2, 0.75, -0.1), Vector3(0.2, 0.5, -0.1)], 0.0012, "linen", 4)
	var star: Array[Vector2] = []
	for i: int in 10:
		star.append(Vector2.from_angle(TAU * i / 10.0 + PI / 2.0) * (0.035 if i % 2 == 0 else 0.015))
	kit.plate(star, 0.002, Vector3(0.2, 0.466, -0.1), "tin", Vector3(0, 35, 0))
	add_child(kit.node(12.0))
