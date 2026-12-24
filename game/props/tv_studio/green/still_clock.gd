extends Prop
## A wall clock at one minute to six, like all the others here.


func _ready() -> void:
	for i: int in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		box(Vector3(0.006 if i % 3 else 0.012, 0.022, 0.002), Vector3(way.x, way.y, 0) * 0.13 + Vector3(0, 0.02, 0.042), AtticKit.NAVY).rotation.z = way.angle() - PI / 2.0
	for hand: Array in [[179.5, 0.075, 0.011], [354.0, 0.115, 0.007]]:
		var turn := pivot(Vector3(0, 0.02, 0.044))
		turn.rotation.z = -deg_to_rad(hand[0])
		box(Vector3(hand[2], hand[1], 0.002), Vector3(0, float(hand[1]) / 2.0 - 0.01, 0), AtticKit.NAVY, turn)
	cylinder(0.009, 0.006, Vector3(0, 0.02, 0.046), "#c9652a r0.5").rotation.x = PI / 2.0
	AtticKit.fuse(self)
