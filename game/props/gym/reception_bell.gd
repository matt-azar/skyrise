extends Prop
## The desk bell. It works. Nobody comes.

const REPLIES: Array[String] = ["", "", "Somewhere below, a locker shuts.", "", "\"With you in a moment,\" says a card taped underneath.", ""]

var _rings := 0
var _top: Node3D


func _ready() -> void:
	_top = pivot(Vector3(0, 0.03, 0))
	lathe([Vector2(0.046, -0.014), Vector2(0.047, -0.012), Vector2(0.042, 0.008), Vector2(0.026, 0.024), Vector2(0, 0.029)], Vector3.ZERO, GymReception.CHROME, _top)
	cylinder(0.006, 0.014, Vector3(0, 0.034, 0), GymClub.ORANGE, _top)
	handle("Ring the bell", Vector3(0.12, 0.09, 0.12), Vector3(0, 0.045, 0), func(_player: Player) -> void: ring())


func ring() -> void:
	sound("gym_reception_bell", Vector3(0, 0.05, 0), -8.0, randf_range(0.99, 1.01))
	var tween := create_tween()
	tween.tween_property(_top, "position:y", 0.026, 0.04)
	tween.tween_property(_top, "position:y", 0.03, 0.1)
	var reply := REPLIES[_rings % REPLIES.size()]
	_rings += 1
	if not reply.is_empty():
		await get_tree().create_timer(1.4, false).timeout
		Captions.say(self, reply)
