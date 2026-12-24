extends GymLift
## A pull-up bar. At the top there is a view over the stairs and through the glass
## to the pool.

const HANG := Vector3(0, 1.62, 0.02)

var _best := 0


func _ready() -> void:
	noun = "pull-ups"
	out_seconds = 1.05
	build_lift("Hang on the bar", "Hold [Space] to pull up, let go at the top      [Esc]  Drop down", Vector3(0.9, 0.6, 0.4), Vector3(0, 1.75, 0))


## Each one is a little harder than the last.
func zone() -> Vector2:
	var half := lerpf(0.17, 0.06, minf(reps / 15.0, 1.0)) * (1.5 if is_chalked() else 1.0)
	return Vector2(1.0 - half, 1.0 + half)


func eye(share: float) -> Transform3D:
	var at := HANG + Vector3(0, share * 0.8, 0.12 - share * 0.02)
	return looking(at, at + Vector3(0, lerpf(0.02, -0.24, share), -1))


func on_begin() -> void:
	sound("gym_training_pin", Vector3(0, 2.3, 0), -10.0, 0.7)


func on_rep() -> void:
	if reps == 1:
		Captions.say(self, "From up here you can see the pool.")
	elif reps == 10:
		Captions.say(self, "Ten. The bar has stopped being cold.")


func on_end() -> void:
	sound("gym_training_thud", Vector3.ZERO, -10.0, 1.3)
	if reps > _best and reps > 2:
		_best = reps
		Captions.say(self, "%d. Your best on this bar." % reps)
