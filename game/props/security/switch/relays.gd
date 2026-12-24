extends Prop
## A rack of relays that clicks to itself. Press one and it clicks back.

@export var number := 1
@export var sings := false

const POWER := &"security_switch_power"

var is_on := true
var answered := 0

var _lamps := ShaderMaterial.new()
var _song: AudioStreamPlayer3D
var _pressed := 0
var _waiting := 0


func _ready() -> void:
	add_to_group(POWER)
	words("RACK %d" % number, 0.05, Vector3(0, 2.24, 0.258), Color("e0a040"), "sign")
	_lamps.shader = Shader.new()
	_lamps.shader.code = "shader_type spatial;
render_mode unshaded;
uniform float on = 1.0;
uniform float seed = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 grid = UV * vec2(24.0, 2.0);
	vec2 cell = floor(grid);
	float beat = floor(TIME * (1.0 + 3.0 * hash(cell + seed)) + hash(cell.yx + seed) * 9.0);
	float lit = step(0.45, hash(cell + beat * 0.37 + seed)) * on;
	float spot = smoothstep(0.34, 0.22, length(fract(grid) - 0.5));
	ALBEDO = mix(vec3(0.02, 0.03, 0.03), mix(vec3(0.16, 0.1, 0.04), vec3(1.6, 0.85, 0.25), lit), spot);
}"
	_lamps.set_shader_parameter(&"seed", float(number))
	var strip := QuadMesh.new()
	strip.size = Vector2(0.72, 0.06)
	strip.material = _lamps
	part(strip, Vector3(0, 2.11, 0.257))
	handle("Press a relay", Vector3(0.8, 1.7, 0.1), Vector3(0, 1.15, 0.29), _press).name = "Relays"
	_song = loop("loop_security_switch_relays", Vector3(0, 1.4, 0.3), -14.0, 9.0)
	if sings:
		_song.autoplay = true
		_song.play()


## The fuse board calls this for everything it feeds.
func set_power(id: String, on: bool) -> void:
	if id != "RACK %d" % number:
		return
	is_on = on
	_lamps.set_shader_parameter(&"on", 1.0 if on else 0.0)
	if sings and is_inside_tree():
		if on:
			_song.play()
		else:
			_song.stop()


func _press(_player: Player) -> void:
	sound("security_switch_relay", Vector3(randf_range(-0.3, 0.3), 1.3, 0.3), -2.0, randf_range(0.9, 1.1))
	if not is_on:
		Captions.say(self, "It clicks, and that is all. This rack has no fuse.")
		return
	_pressed += 1
	_waiting += 1
	var mine := _waiting
	await get_tree().create_timer(1.6, false).timeout
	if mine != _waiting:
		return
	answered = _pressed
	_pressed = 0
	for i: int in answered + (1 if answered == 3 else 0):
		sound("security_switch_relay", Vector3(0, 1.7, 0.3), -5.0, 0.8)
		await get_tree().create_timer(0.24, false).timeout
