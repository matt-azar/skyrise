extends Prop
## The words over the hall of mirrors, on both sides.


func _ready() -> void:
	for side: int in 2:
		var face := pivot(Vector3(0, 2.86, 0.046 if side == 0 else -0.046))
		face.rotation.y = PI * side
		var label := words("HALL OF MIRRORS", 0.21, Vector3(0, 0.17, 0), Color("e2d2aa"), "sign", face)
		label.pixel_size *= minf(1.0, 2.5 / label.get_aabb().size.x)
		label.double_sided = false
		var small := words("YOU WON'T KNOW YOURSELF", 0.07, Vector3(0, 0.02, 0), Color("c9a05a"), "sign_light", face)
		small.double_sided = false
