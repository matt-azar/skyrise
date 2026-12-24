extends Prop
## The island of light over the pumps, and its hum.

const NAME := "TERN"


func _ready() -> void:
	for side: float in [1.0, -1.0]:
		var face := pivot(Vector3.ZERO)
		face.rotation.y = 0.0 if side > 0.0 else PI
		words(NAME, 0.36, Vector3(-3.9, 4.63, 2.63), Color(0.05, 0.42, 0.42), "round", face).visibility_range_end = 0.0
		for x: float in [-3.2, 0.0, 3.2]:
			RestStop.add_halo(self, Vector3(x, 4.2, side * 1.1), 3.4, Color(0.75, 0.88, 0.92, 0.17))
	loop("loop_reststop_canopy", Vector3(0, 4.2, 0), -12.0, 14.0).play()
