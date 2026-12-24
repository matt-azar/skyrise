class_name DinerHopScale
extends Prop
## A penny scale that tells fortunes. The needle goes all the way round and always
## comes back to the same two words.

const DIAL := Vector3(0, 1.42, 0.125)
const FORTUNES: Array[String] = [
	"Someone is glad you stopped.", "You will be forgiven for the onion rings.", "A tall stranger will ask you for ketchup.",
	"What you lost is under the seat.", "Go the long way home tonight.", "You are lighter than you were this morning.",
	"The last space in the back row is taken. Any other is yours.", "Look up in about four minutes.", "It was never your fault.", "Order the pie.",
]

var _needle: Node3D
var _tween: Tween
var _next := 0


func _ready() -> void:
	remember()
	_needle = pivot(DIAL + Vector3(0, 0, 0.006))
	var hand := BowlingAssembly.new()
	hand.prism(PackedVector2Array([Vector2(-0.006, -0.03), Vector2(0.006, -0.03), Vector2(0.002, 0.125), Vector2(-0.002, 0.125)]), 0.002, Vector3.ZERO, "#c4202b r0.4")
	hand.cylinder(0.012, 0.006, Vector3.ZERO, "chrome", Vector3(90, 0, 0), 14)
	part(hand.build(), Vector3.ZERO, _needle)
	for i: int in 12:
		var turn := TAU * i / 12.0
		var mark := words(str(i * 25) if i > 0 else "0", 0.017, DIAL + Vector3(sin(turn) * 0.118, cos(turn) * 0.118, 0.003), Color("1d2a2c"), "sign")
		mark.visibility_range_end = 6.0
	words("JUST\nRIGHT", 0.021, DIAL + Vector3(0, -0.055, 0.003), Color("c4202b"), "sign").visibility_range_end = 6.0
	words("YOUR WEIGHT\nAND FORTUNE", 0.036, Vector3(0, 1.12, 0.105), Color("f1e7d0"), "round").visibility_range_end = 10.0
	words("1¢", 0.06, Vector3(0, 1.0, 0.105), Color("f3cf6b"), "sign").visibility_range_end = 10.0
	handle("Get weighed: 1¢", Vector3(0.4, 0.8, 0.14), Vector3(0, 1.25, 0.12), _weigh)


func _weigh(_player: Player) -> void:
	if _tween != null and _tween.is_running():
		return
	DinerHop.coin(self, 1, Vector3(0.12, 0.98, 0.12))
	_tween = create_tween()
	_tween.tween_interval(0.5)
	_tween.tween_callback(sound.bind("diner_hop_scale", DIAL, -7.0))
	_tween.tween_property(_needle, "rotation:z", -TAU * 0.86, 1.1).set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(_needle, "rotation:z", -TAU * 0.36, 0.7).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_needle, "rotation:z", -TAU * 0.53, 0.5).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_needle, "rotation:z", -TAU * 0.5, 0.4).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void:
		Captions.say(self, "Just right. The card says: “%s”" % FORTUNES[_next % FORTUNES.size()], 5.0)
		_next += 1)
	_tween.tween_interval(4.0)
	_tween.tween_property(_needle, "rotation:z", 0.0, 0.9).set_trans(Tween.TRANS_QUAD)


func capture() -> Variant:
	return _next


func restore(state: Variant) -> void:
	_next = int(state)
