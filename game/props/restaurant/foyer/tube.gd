extends Prop
## The speaking tube to the kitchen. Blow, and Odile answers. She is always holding
## something hot.

const LINES := ["restaurant_foyer/odile_1", "restaurant_foyer/odile_2"]
const AFTER: Array[String] = ["Only the kitchen, very busy.", "Something is being chopped, very fast.", "\"No,\" says the tube, before you ask."]
const MOUTH := Vector3(0, 1.5, 0.1)

var blown := 0

var _voice: Voice
var _plug: Node3D


func _ready() -> void:
	words("KITCHEN", 0.026, Vector3(0, 1.355, 0.016), Color("2c2010"), "deco")
	_plug = pivot(MOUTH + Vector3(0, 0.035, 0.04))
	cylinder(0.034, 0.014, Vector3.ZERO, "#1d1a18 r0.5", _plug)
	cylinder(0.008, 0.02, Vector3(0, 0.015, 0), "#b99a55 r0.28 m0.9", _plug)
	_plug.rotation.x = deg_to_rad(70)
	_voice = Voice.add_to(self, MOUTH, -4.0)
	handle("Blow down the tube", Vector3(0.24, 0.36, 0.2), Vector3(0, 1.47, 0.08), _blow)
	Blocks.light_from_probes(self)


func _blow(_player: Player) -> void:
	if _voice.is_speaking():
		return
	var pull := create_tween().set_trans(Tween.TRANS_SINE)
	pull.tween_property(_plug, "position", MOUTH + Vector3(0.09, -0.2, 0.03), 0.25)
	pull.tween_interval(6.5)
	pull.tween_property(_plug, "position", MOUTH + Vector3(0, 0.035, 0.04), 0.3)
	sound("hotel_odd_whistle", MOUTH, -10.0, 1.2)
	var turn := blown
	blown += 1
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.tell(&"bell", {"at": "foyer_tube"})
	await get_tree().create_timer(1.1, false).timeout
	if turn < LINES.size():
		_voice.speak(LINES[turn])
	else:
		sound("hotel_lib_tube", MOUTH, -12.0)
		Captions.say(self, AFTER[turn % AFTER.size()])
