extends Prop
## An aneroid barometer in a carved case. Tap the glass and the needle thinks about it.
## A second, brass hand is for marking where it stood. It never settles far from Change.

const WORDS: Array[String] = ["Storm", "Rain", "Change", "Fair", "Very dry"]
const LINES: Array[String] = ["Change. It has said so since the opening.", "It trembles, and settles on Change.", "Fair, for a moment. Then Change.", "Change. Nobody has complained."]

var taps := 0
var marked := 0.0

var _needle: Node3D
var _brass: Node3D
var _tween: Tween


func _ready() -> void:
	remember()
	var face := pivot(Vector3(0, 0.3, 0.05))
	for i: int in 25:
		var turn := deg_to_rad(120.0 - i * 10.0)
		var long := 0.014 if i % 6 == 0 else 0.007
		var tick := box(Vector3(0.0018, long, 0.0008), Vector3(sin(-turn), cos(turn), 0) * (0.118 - long / 2.0), "#2a2018 r0.8", face)
		tick.rotation.z = turn
	for i: int in WORDS.size():
		var turn := deg_to_rad(108.0 - i * 54.0)
		var label := words(WORDS[i], 0.0165, Vector3(sin(-turn), cos(turn), 0.004) * Vector3(0.09, 0.09, 0.2), Color("2a2018"), "serif_italic", face)
		label.rotation.z = turn if absf(turn) < 1.7 else 0.0
	words("Personne", 0.013, Vector3(0, -0.055, 0.001), Color("14565c"), "deco", face)
	_brass = pivot(Vector3(0, 0, 0.004), face)
	box(Vector3(0.0022, 0.1, 0.0008), Vector3(0, 0.042, 0), RestDish.GILT, _brass)
	_needle = pivot(Vector3(0, 0, 0.006), face)
	box(Vector3(0.003, 0.092, 0.0008), Vector3(0, 0.04, 0), "#17232a r0.4", _needle)
	ball(0.0055, Vector3(0, 0, 0.002), RestDish.GILT, _needle)
	cylinder(0.131, 0.0015, Vector3(0, 0, 0.0085), "#dcebe4 r0.03 a0.1", face).rotation.x = PI / 2.0
	handle("Tap the glass", Vector3(0.3, 0.3, 0.1), Vector3(0, 0.3, 0.04), func(_player: Player) -> void: tap())
	_brass.rotation.z = marked
	Blocks.light_from_probes(self)


func tap() -> void:
	sound("hotel_clink", Vector3(0, 0.3, 0.05), -20.0, 0.55)
	marked = _needle.rotation.z
	_brass.rotation.z = marked
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	var swing := -0.55 if taps % 4 == 2 else 0.12
	for i: int in 4:
		_tween.tween_property(_needle, "rotation:z", swing * pow(-0.45, i), 0.28)
	_tween.tween_property(_needle, "rotation:z", randf_range(-0.05, 0.05), 0.4)
	Captions.say(self, LINES[taps % LINES.size()])
	taps += 1


func capture() -> Variant:
	return {"taps": taps, "marked": marked}


func restore(state: Variant) -> void:
	taps = int((state as Dictionary).get("taps", 0))
	marked = float((state as Dictionary).get("marked", 0.0))
	_brass.rotation.z = marked
