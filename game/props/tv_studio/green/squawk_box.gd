extends Prop
## The speaker and call light by the green room door. It says five minutes. It
## has been saying five minutes for some time.

const CALLS: Array[String] = ["five_minutes", "five_minutes_b", "guests", "five_minutes", "still_five"]
const ANSWERS: Array[String] = ["go_ahead", "thank_you", "after_ivy", "stay_seated"]

var _voice: Voice
var _light: OmniLight3D
var _bulb: MeshInstance3D
var _wait := 14.0
var _call := 0
var _answer := 0
var _left := 0.0


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3(0, 0, 0.08), 0.0)
	_voice.earshot = 9.0
	_bulb = part(Shapes.sphere(Vector3(0.07, 0.07, 0.07), Blocks.material("#5a3a14 r0.3").duplicate() as Material, 16), Vector3(0, 0.24, 0.05))
	AtticKit.tube(self, [Vector3(-0.045, 0.24, 0.02), Vector3(-0.045, 0.24, 0.095), Vector3(0.045, 0.24, 0.095), Vector3(0.045, 0.24, 0.02)], 0.004, AtticKit.BRASS)
	_light = lamp(Vector3(0, 0.24, 0.25), Color("ffae3c"), 0.0, 2.6)
	var bar := rounded(Vector3(0.11, 0.035, 0.02), 0.006, Vector3(0, -0.125, 0.062), "#c9652a r0.4")
	handle("Press to talk", Vector3(0.26, 0.36, 0.12), Vector3(0, -0.02, 0.05), func(_by: Player) -> void:
		create_tween().tween_property(bar, "position:z", 0.062, 0.25).from(0.052)
		sound("tv_attic_squawk", Vector3(0, 0, 0.08), -8.0)
		_wait = 70.0
		_say(ANSWERS[_answer % ANSWERS.size()])
		_answer += 1)


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		_set_light(1.0 if _left > 0.0 and fmod(_left, 0.8) < 0.5 else 0.0)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or absf(player.global_position.y - global_position.y) > 3.0 or player.global_position.distance_to(global_position) > 9.0:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(75.0, 130.0)
		sound("tv_attic_squawk", Vector3(0, 0, 0.08), -8.0)
		_say(CALLS[_call % CALLS.size()])
		_call += 1


func _say(id: String) -> void:
	_left = 5.0
	_voice.speak("tv_attic/" + id)


func _set_light(amount: float) -> void:
	_light.light_energy = amount * 0.7
	var glass := _bulb.mesh.surface_get_material(0) as StandardMaterial3D
	glass.emission_enabled = amount > 0.0
	glass.emission = Color("ffae3c")
	glass.emission_energy_multiplier = amount * 3.0
	glass.albedo_color = Color("ffae3c") if amount > 0.0 else Color("8a5a20")
