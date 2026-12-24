extends Prop
## The APPLAUSE sign over the stage. It works on people who are not there.

## A sound, and what it seemed to be.
const ANSWERS: Array[Array] = [
	["radio_applause_polite", "Polite applause. Seven people, perhaps."],
	["radio_applause_one", "One person claps, notices, and stops."],
	["radio_applause_polite", "They are warming up to you."],
	["radio_seat", "Nobody claps. Somebody leaves."],
]

var is_lit := false

var _letters: Label3D
var _face: MeshInstance3D
var _shine: OmniLight3D
var _presses := 0
var _until: Tween


func _enter_tree() -> void:
	add_to_group(&"radio_applause_sign")


func _ready() -> void:
	_face = rounded(Vector3(1.3, 0.28, 0.02), 0.008, Vector3(0, 0, 0.066), "#2a1710 r0.4")
	_letters = words("APPLAUSE", 0.19, Vector3(0, -0.004, 0.079), Color("5a3626"), "sign")
	_shine = lamp(Vector3(0, -0.1, 0.5), Color("ffb868"), 1.0, 4.5)
	_shine.visible = false


## Lit from the director's desk. Each time the house answers differently.
func ask() -> void:
	if is_lit:
		return
	glow(4.2)
	var answer := ANSWERS[_presses % ANSWERS.size()]
	_presses += 1
	create_tween().tween_callback(func() -> void:
		var house := get_tree().get_first_node_in_group(&"radio_drama_house") as Prop
		(house if house != null else self).sound(answer[0], Vector3(0, 0.9, 0), 0.0)
		Captions.say(self, answer[1])).set_delay(0.7)


func glow(seconds: float) -> void:
	_light(true)
	if _until != null:
		_until.kill()
	_until = create_tween()
	_until.tween_interval(seconds)
	_until.tween_callback(_light.bind(false))


func _light(now: bool) -> void:
	if is_lit != now:
		sound("breaker", Vector3.ZERO, -10.0, 1.3)
	is_lit = now
	_letters.modulate = Color("fff0d0") if now else Color("5a3626")
	_face.mesh.surface_set_material(0, Blocks.material("#c8481c r0.4 g1.1" if now else "#2a1710 r0.4"))
	_shine.visible = now
