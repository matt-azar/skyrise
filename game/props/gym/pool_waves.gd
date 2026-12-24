extends Prop
## The wave machine's lever: calm, swell, storm.

const HEIGHTS: Array[float] = [0.0, 0.045, 0.095]
const NAMES: Array[String] = ["CALM", "SWELL", "STORM"]

var _lever: Node3D


func _ready() -> void:
	words("WAVE MACHINE", 0.055, Vector3(0, 0.76, 0.072), Color("1f57b8"), "round")
	words("Ask Nadia first.", 0.032, Vector3(0, 0.66, 0.072), Color("1c2b4a"), "hand")
	for i: int in 3:
		words(NAMES[i], 0.036, Vector3(0.14, 0.18 + i * 0.13, 0.079), Color("f1ece0"), "round")
	_lever = pivot(Vector3(0, 0.32, 0.05))
	cylinder(0.013, 0.2, Vector3(0, 0, 0.1), "chrome", _lever).rotation.x = PI / 2.0
	ball(0.032, Vector3(0, 0, 0.21), GymClub.ORANGE, _lever)
	handle("Move the lever", Vector3(0.5, 0.45, 0.24), Vector3(0, 0.32, 0.14), _on_used)
	GymPool.hear(self, _show.unbind(1))
	_show()


func _step() -> int:
	return maxi(HEIGHTS.find(float(GymPool.of(self).settings.waves)), 0)


func _on_used(_player: Player) -> void:
	var next := (_step() + 1) % 3
	sound("gym_pool_thunk", Vector3(0, 0.3, 0.1), -2.0)
	GymPool.of(self).put(&"waves", HEIGHTS[next])
	Captions.say(self, ["Calm again.", "Upstairs, something large begins to breathe.", "Storm. Hold on to your kickboard."][next])


func _show() -> void:
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_lever, ^"rotation:x", 0.55 - _step() * 0.55, 0.3)
