extends Prop
## Three stands of score cards. After every dive they flip by themselves.

const TURN := 0.09
const PLACES: Array[float] = [-0.85, 0.0, 0.85]

var _cards: Array[Label3D] = []
var _flaps: Array[Node3D] = []
var _marks: Array[float] = [0.0, 0.0, 0.0]


func _ready() -> void:
	words("JUDGES", 0.05, Vector3(0, 0.455, 0.209), Color("1f57b8"), "round")
	words("LAPWING ATHLETIC CLUB", 0.11, Vector3(0, 0.345, 0.207), Color("f1ece0"), "round")
	for i: int in 3:
		var flap := pivot(Vector3(PLACES[i], 1.075, 0.12))
		box(Vector3(0.37, 0.29, 0.006), Vector3(0, -0.15, 0), "#f6f1e2 r0.8", flap)
		box(Vector3(0.37, 0.004, 0.0065), Vector3(0, -0.15, 0), GymClub.INK, flap)
		_cards.append(words("0.0", 0.24, Vector3(0, -0.15, 0.005), Color("1c2b4a"), "bold", flap))
		_flaps.append(flap)
		handle("Turn the card", Vector3(0.4, 0.36, 0.12), Vector3(PLACES[i], 0.93, 0.12), _on_card.bind(i))
	GymPool.of(self).judged.connect(_on_judged)


func _on_judged(marks: Array[float], name_of_dive: String) -> void:
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return
	for i: int in 3:
		_flip(i, marks[i], 0.35 * i + randf_range(0.0, 0.2))
	var line := "%s:  %.1f   %.1f   %.1f" % [name_of_dive, marks[0], marks[1], marks[2]]
	if name_of_dive == GymPoolDive.FLOP:
		line += "\nYou landed flat. Enter the water head first or feet first."
	Captions.say(self, line, 5.0)


func _on_card(_player: Player, i: int) -> void:
	_flip(i, fmod(_marks[i] + 0.5, 10.5), 0.0)


## Flips through a few cards on the way to the right one.
func _flip(i: int, mark: float, wait: float) -> void:
	_marks[i] = mark
	var tween := create_tween()
	tween.tween_interval(wait + 0.01)
	var turns := 3 if wait > 0.0 else 1
	for step: int in turns:
		var shown := mark if step == turns - 1 else randi_range(0, 20) / 2.0
		tween.tween_property(_flaps[i], ^"rotation:x", -1.5, TURN)
		tween.tween_callback(func() -> void:
			_cards[i].text = "%.1f" % shown if shown < 10.0 else "10"
			sound("gym_pool_flip", Vector3(PLACES[i], 1.0, 0.1), -6.0, randf_range(0.93, 1.08)))
		tween.tween_property(_flaps[i], ^"rotation:x", 0.0, TURN)
