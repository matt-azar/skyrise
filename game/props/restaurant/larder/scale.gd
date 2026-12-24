extends Prop
## A brass kitchen scale with a dial. It weighs whatever is in the player's hands.

var _pan: Node3D
var _needle: Node3D
var _shown := 0.0


func _ready() -> void:
	_pan = pivot(Vector3(0, 0.27, 0))
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.115, 0.02), Vector2(0.125, 0.035), Vector2(0.121, 0.036), Vector2(0.05, 0.007), Vector2(0, 0.006)], Vector3.ZERO, "#b08a45 r0.3 m0.85", _pan)
	cylinder(0.01, 0.06, Vector3(0, -0.03, 0), "#b08a45 r0.3 m0.85", _pan)
	cylinder(0.082, 0.004, Vector3(0, 0.135, 0.069), "#efe6cf r0.6").rotation.x = PI / 2.0
	for i: int in 20:
		var a := TAU * i / 20.0
		box(Vector3(0.002, 0.012 if i % 5 == 0 else 0.007, 0.001), Vector3(sin(a) * 0.07, 0.135 + cos(a) * 0.07, 0.0715), "#1d1a18 r0.8").rotation.z = -a
	for i: int in 4:
		var a := TAU * i / 4.0
		words(str(i * 500), 0.013, Vector3(sin(a) * 0.052, 0.135 + cos(a) * 0.052, 0.0718), Color("1d1a18"), "serif")
	_needle = pivot(Vector3(0, 0.135, 0.073))
	box(Vector3(0.0035, 0.075, 0.0015), Vector3(0, 0.024, 0), "#14565c r0.4", _needle)
	cylinder(0.006, 0.003, Vector3.ZERO, "#b08a45 r0.3 m0.85", _needle).rotation.x = PI / 2.0
	handle("Weigh something", Vector3(0.28, 0.34, 0.24), Vector3(0, 0.17, 0), func(player: Player) -> void: weigh(Hands.of(player).item))
	Blocks.light_from_probes(self)


func weigh(held: Held) -> float:
	var grams := 9.0 # What nothing weighs.
	if held != null:
		grams = held.mass * 620.0 + 9.0
	sound("hotel_scale", Vector3(0, 0.27, 0), -10.0)
	Captions.say(self, "There is nothing on it. It says nine grams." if held == null else "%s: %d grams. Nine of them were there before." % [held.title, roundi(grams)])
	var tween := create_tween()
	tween.tween_method(_point, _shown, grams * 1.15, 0.22).set_trans(Tween.TRANS_SINE)
	tween.tween_method(_point, grams * 1.15, grams * 0.95, 0.18)
	tween.tween_method(_point, grams * 0.95, grams, 0.14)
	tween.tween_interval(2.5)
	tween.tween_method(_point, grams, 0.0, 0.4)
	return grams


func _point(grams: float) -> void:
	_shown = grams
	_needle.rotation.z = -TAU * grams / 2000.0
	_pan.position.y = 0.27 - minf(grams, 2000.0) * 0.00001
