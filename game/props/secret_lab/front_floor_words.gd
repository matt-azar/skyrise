extends Prop
## The colored lines on the floor are the prop's boxes. This letters them.

## [words, x, z, yaw in degrees, color]
@export var labels: Array = []


func _ready() -> void:
	for about: Array in labels:
		var label := words(String(about[0]), 0.16, Vector3(float(about[1]), 0.006, float(about[2])), Color(String(about[4])), "sign")
		label.rotation = Vector3(-PI / 2.0, deg_to_rad(float(about[3])), 0)
		label.rotation_order = EULER_ORDER_YXZ
		label.visibility_range_end = 14.0
