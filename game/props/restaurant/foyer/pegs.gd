class_name RestFoyerPegs
extends Prop
## Nine numbered hooks for guests who come every night. M. Personne has No. 7. It
## holds an empty hanger. Whatever the player leaves with Madame Rose
## hangs on No. 9.

const GROUP := &"rest_foyer_pegs"
const ON := {
	2: "This is a knitted scarf.",
	4: "The handle of this cane is a silver duck's head.",
	5: "This is a bowler hat.",
	8: "This is an apron. The name Ivy is stitched inside the band.",
}

var _swing: Node3D
var _tween: Tween
var _voice: Voice
var _kept: Node3D


func _ready() -> void:
	add_to_group(GROUP)
	for i: int in 9:
		var plate := pivot(Vector3(_x(i + 1), 1.685, 0.017))
		rounded(Vector3(0.05, 0.026, 0.003), 0.001, Vector3.ZERO, "#b99a55 r0.28 m0.9", plate)
		words(str(i + 1), 0.024, Vector3(0, 0, 0.002), Color("2c2010"), "deco", plate)
	_swing = pivot(Vector3(_x(7), 1.728, 0.095))
	var hanger := part(HotelParts.shared("rest_foyer_hanger", RestFoyerCoats.hanger), Vector3(0, -0.02, 0), _swing)
	hanger.rotation.y = 1.1
	_dress()
	for number: int in ON:
		handle("Look at hook %d" % number, Vector3(0.17, 0.5, 0.16), Vector3(_x(number), 1.52, 0.1), func(_player: Player) -> void:
			sound("hotel_coat", Vector3(_x(number), 1.6, 0.1), -16.0, 1.2)
			Captions.say(self, ON[number]))
	handle("Look at hook 7", Vector3(0.19, 0.45, 0.2), Vector3(_x(7), 1.58, 0.1), _touch)
	_voice = Voice.add_to(self, Vector3(1.2, 1.5, 2.5), -3.0)
	Blocks.light_from_probes(self)


static func _x(number: int) -> float:
	return -0.8 + 0.2 * (number - 1)


func _dress() -> void:
	var things := pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]: # The scarf.
		var fall: Array[Vector3] = [Vector3(_x(2), 1.74, 0.085), Vector3(_x(2) + side * 0.035, 1.72, 0.09), Vector3(_x(2) + side * 0.045, 1.5, 0.07), Vector3(_x(2) + side * 0.04, 1.05 + 0.12 * side, 0.075)]
		tube(fall, 0.03, "#7a2a22 r1", things)
		tube([fall[3] + Vector3(0, 0.1, 0), fall[3] + Vector3(0, 0.04, 0)], 0.032, "#c79a4a r1", things)
	tube([Vector3(_x(4), 1.735, 0.09), Vector3(_x(4) + 0.03, 1.76, 0.09), Vector3(_x(4) + 0.06, 1.73, 0.09), Vector3(_x(4) + 0.055, 1.6, 0.08), Vector3(_x(4) + 0.05, 0.86, 0.06)], 0.011, "#2c1a10 r0.35", things)
	part(Shapes.sphere(Vector3(0.07, 0.04, 0.035), Blocks.material("#c9c8c2 r0.22 m0.95")), Vector3(_x(4) - 0.005, 1.74, 0.09), things)
	var bowler: Array[Vector2] = [Vector2(0.142, 0.02), Vector2(0.14, 0.008), Vector2(0.1, 0), Vector2(0.097, 0.05), Vector2(0.085, 0.095), Vector2(0.05, 0.122), Vector2(0, 0.13)]
	var hat := lathe(bowler, Vector3(_x(5) + 0.01, 1.72, 0.06), "#2a221c r0.8", things)
	hat.rotation = Vector3(1.25, 0, 0.1)
	var cloth := HotelParts.cloth(0.17, 0.62, 4, 0.014, "#e9e4d6 r0.95")
	part(cloth[0] as Mesh, Vector3(_x(8) - 0.085, 1.72, 0.085), things)
	tube([Vector3(_x(8) - 0.075, 1.72, 0.085), Vector3(_x(8), 1.735, 0.09), Vector3(_x(8) + 0.075, 1.72, 0.085)], 0.006, "#e9e4d6 r0.95", things)


func _touch(_player: Player) -> void:
	sound("bowling_bar_hanger", Vector3(_x(7), 1.7, 0.1), -12.0)
	if _tween != null:
		_tween.kill()
	var still := create_tween()
	for turn: float in [0.13, -0.09, 0.05, 0.0]:
		still.tween_property(_swing, "rotation:z", turn, 0.45).set_trans(Tween.TRANS_SINE)
	if not _voice.is_speaking():
		_voice.speak("restaurant_foyer/rose_seven")


## Shows a likeness of what the player checked, or nothing.
func keep(thing: Node3D) -> void:
	if _kept != null:
		_kept.queue_free()
		_kept = null
	if thing == null:
		return
	_kept = pivot(Vector3(_x(9), 1.4, 0.12))
	tube([Vector3(0, 0.32, -0.02), Vector3(0, 0.1, 0)], 0.002, "#d8c8a0 r1", _kept)
	_kept.add_child(thing)
	Blocks.light_from_probes(_kept)
