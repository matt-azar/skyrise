extends Prop
## A speaking tube with a whistle in it. It goes to wherever Gaspard is, and what he says
## depends on how the evening is going.

var _voice: Voice
var _whistle: Node3D
var _called := false


func _ready() -> void:
	_whistle = pivot(Vector3(0, 0, 0.115))
	lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.034, 0.012), Vector2(0.014, 0.018), Vector2(0.018, 0.034), Vector2(0, 0.04)], Vector3.ZERO, "#c9c8c2 r0.22 m0.95", _whistle).rotation.x = PI / 2.0
	words("GASPARD", 0.036, Vector3(0, -0.113, 0.011), Color("e4d8bb"), "deco")
	_voice = Voice.add_to(self, Vector3(0, 0, 0.12), 0.0)
	handle("Pull out the whistle and listen", Vector3(0.16, 0.18, 0.16), Vector3(0, 0, 0.08), func(_player: Player) -> void: listen())
	var home := Personne.of(self)
	if home != null:
		home.served.connect(func(course: String, _quality: float) -> void:
			if course in ["oysters", "sorbet"]:
				_call())
	Blocks.light_from_probes(self)


## It whistles once after something from this room has been eaten.
func _call() -> void:
	_called = true
	sound("gym_reception_whistle", Vector3(0, 0, 0.12), -10.0)


func listen() -> void:
	var tween := create_tween()
	tween.tween_property(_whistle, "position", Vector3(0.07, -0.09, 0.13), 0.25)
	tween.tween_interval(6.0)
	tween.tween_property(_whistle, "position", Vector3(0, 0, 0.115), 0.25)
	sound("moby_cabin_cork", Vector3(0, 0, 0.1), -10.0)
	_voice.speak("restaurant_larder/" + what_he_says())
	_called = false


func what_he_says() -> String:
	var home := Personne.of(self)
	if home == null:
		return "tube_first"
	if home.has_star():
		return "tube_star"
	if home.has_served("oysters") and home.has_served("sorbet"):
		return "tube_both"
	return "tube_oysters" if home.has_served("oysters") else "tube_first"
