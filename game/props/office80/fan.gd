extends Prop
## An electric fan on a stand or a desk: three speeds, a head that turns, and
## paper strips tied to the cage to prove it is working.

## Height of the head's middle.
@export var stand := 1.12
## Of the blades.
@export var radius := 0.2
@export var paint := "#cfc4a8 r0.5"
@export_range(0, 3) var speed := 0
@export var turning := false
@export var buttons := Vector3(0, 0.08, 0.12)

const SPINS: Array[float] = [0.0, 11.0, 17.0, 25.0]
const SWING := 0.75
const STRIPS := "shader_type spatial;
render_mode cull_disabled;
uniform float blow = 0.0;
uniform vec4 tint : source_color = vec4(0.9, 0.4, 0.2, 1.0);
void vertex() {
	float s = -VERTEX.y;
	float beat = TIME * mix(3.0, 21.0, blow) + NODE_POSITION_WORLD.x * 7.0 + VERTEX.x * 9.0;
	float lift = blow * 1.35;
	float wave = sin(beat - s * 34.0) * s * 0.28 * blow + sin(beat * 0.63 - s * 19.0) * s * 0.16 * blow;
	VERTEX.y = -s * cos(lift) + wave * sin(lift);
	VERTEX.z += s * sin(lift) + wave * cos(lift) * 0.5;
	VERTEX.x += sin(beat * 0.5 - s * 12.0) * s * 0.08 * blow;
}
void fragment() {
	ALBEDO = tint.rgb;
	ROUGHNESS = 0.85;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}"

static var _flutter: Shader

var _head: Node3D
var _blades: Node3D
var _blur: MeshInstance3D
var _strips: Array[ShaderMaterial] = []
var _air: AudioStreamPlayer3D
var _speed_handle: Interactable
var _turn_handle: Interactable
var _spin := 0.0
var _phase := 0.0
var _keys: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	_head = pivot(Vector3(0, stand, 0))
	_make_head()
	for i: int in 4:
		_keys.append(part(Blocks.rounded_mesh(Vector3(0.017, 0.012, 0.02), 0.004, "#b5562a r0.5" if i == 0 else "#ece6d4 r0.5"), buttons + Vector3((i - 1.5) * 0.021, 0, 0)))
		words(["0", "1", "2", "3"][i], 0.009, buttons + Vector3((i - 1.5) * 0.021, 0.0065, 0.002), Color("fff6dc") if i == 0 else Color("2a2522"), "sign").rotation.x = -PI / 2.0
	_speed_handle = handle("", Vector3(0.17, 0.12, 0.13), buttons, func(_player: Player) -> void: set_speed((speed + 1) % 4))
	_turn_handle = handle("", Vector3(radius * 2.2, radius * 2.2, 0.16), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		turning = not turning
		sound("office80_button", Vector3(0, stand, 0), -8.0, 1.3)
		_show(), _head)
	_air = loop("loop_office80_fan", Vector3(0, stand, 0), -12.0, 10.0)
	_spin = SPINS[speed]
	_show()


func capture() -> Variant:
	return [speed, turning, _phase]


func restore(state: Variant) -> void:
	speed = int(state[0])
	turning = bool(state[1])
	_phase = float(state[2])
	_spin = SPINS[speed]
	_head.rotation.y = sin(_phase) * SWING
	_show()


func set_speed(new_speed: int) -> void:
	speed = new_speed
	sound("office80_button", buttons, -5.0, 1.0 + speed * 0.04)
	_show()


func _show() -> void:
	_speed_handle.prompt = ["Turn on the fan", "Fan: faster", "Fan: fastest", "Turn off the fan"][speed]
	_turn_handle.prompt = "Stop it turning" if turning else "Let it turn"
	for i: int in 4:
		_keys[i].position.y = buttons.y - (0.004 if i == speed else 0.0)
	if speed > 0:
		set_process(true)
		if not _air.playing and is_inside_tree():
			_air.play()


func _process(delta: float) -> void:
	_spin = move_toward(_spin, SPINS[speed], delta * (9.0 if speed > 0 else 5.0))
	var share := _spin / SPINS[3]
	_blades.rotation.z = fposmod(_blades.rotation.z - _spin * delta, TAU)
	_blur.visible = share > 0.3
	_blur.transparency = clampf(1.2 - share, 0.0, 1.0)
	_air.pitch_scale = 0.35 + 0.65 * share
	_air.volume_db = linear_to_db(maxf(share, 0.02)) - 9.0
	for strip: ShaderMaterial in _strips:
		strip.set_shader_parameter(&"blow", smoothstep(0.1, 0.9, share))
	if turning and speed > 0:
		_phase += delta * 0.55
		_head.rotation.y = sin(_phase) * SWING
	if _spin <= 0.01 and speed == 0:
		_air.stop()
		set_process(false)


func _make_head() -> void:
	var wire := Blocks.material("#c8ccca r0.3 m0.7")
	var still: Array = [
		[Shapes.lathe(PackedVector2Array([Vector2(0, -0.17), Vector2(0.03, -0.168), Vector2(0.055, -0.14), Vector2(0.062, -0.07), Vector2(0.06, -0.045), Vector2(0, -0.045)]), Blocks.material(paint)), Office80Breaks.at(0, 0, 0, Vector3(PI / 2.0, 0, 0))],
		[Blocks.cylinder_mesh(Vector3(0.012, 0.03, 0.012), "#3a2c22 r0.5"), Office80Breaks.at(0, 0.07, -0.1)],
		[Shapes.lathe(PackedVector2Array([Vector2(0.034, 0.0), Vector2(0.036, 0.008), Vector2(0.03, 0.013), Vector2(0, 0.014)]), Blocks.material("#b5562a r0.4")), Office80Breaks.at(0, 0, 0.062, Vector3(PI / 2.0, 0, 0))]]
	var cage := radius + 0.02
	for ring: Array in [[cage, 0.0, 0.004], [cage * 0.72, 0.058, 0.002], [cage * 0.4, 0.068, 0.002], [cage * 0.72, -0.045, 0.002]]:
		var path := PackedVector3Array()
		for i: int in 33:
			path.append(Vector3(cos(TAU * i / 32.0) * ring[0], sin(TAU * i / 32.0) * ring[0], ring[1]))
		still.append([Shapes.tube(path, ring[2], wire, 5), Transform3D.IDENTITY])
	for i: int in 32:
		var way := Vector3(cos(TAU * i / 32.0), sin(TAU * i / 32.0), 0)
		for front: float in [1.0, -0.8]:
			var path := PackedVector3Array()
			for step: Array in [[1.0, 0.0], [0.93, 0.032], [0.72, 0.058], [0.4, 0.068], [0.14, 0.069]]:
				path.append(way * cage * step[0] + Vector3(0, 0, step[1] * front))
			still.append([Shapes.tube(path, 0.0011, wire, 3), Transform3D.IDENTITY])
	var shell := part(Office80Breaks.join(still), Vector3.ZERO, _head)
	shell.name = "Cage"
	_blades = pivot(Vector3.ZERO, _head)
	var blades: Array = [[Blocks.cylinder_mesh(Vector3(0.05, 0.04, 0.05), "#2f6a66 r0.4"), Office80Breaks.at(0, 0, 0, Vector3(PI / 2.0, 0, 0))]]
	var r := radius * 0.93
	for i: int in 4:
		var blade := Shapes.prism(PackedVector2Array([Vector2(0.015, -0.014), Vector2(r * 0.45, -r * 0.24), Vector2(r * 0.82, -r * 0.3), Vector2(r * 0.99, -r * 0.12), Vector2(r * 0.97, r * 0.16), Vector2(r * 0.8, r * 0.26), Vector2(r * 0.4, r * 0.16), Vector2(0.015, 0.014)]), 0.0025, Blocks.material("#4a9a94 r0.25 a0.82"))
		blades.append([blade, Transform3D(Basis(Vector3.BACK, TAU * i / 4.0) * Basis(Vector3.RIGHT, 0.42), Vector3.ZERO)])
	part(Office80Breaks.join(blades), Vector3.ZERO, _blades)
	_blur = part(Shapes.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(r, 0)]), Blocks.material("#6ab0aa r0.4 a0.3"), 32), Vector3(0, 0, 0.012), _head)
	_blur.rotation.x = PI / 2.0
	_blur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blur.hide()
	if _flutter == null:
		_flutter = Shader.new()
		_flutter.code = STRIPS
	for i: int in 3:
		var ribbon := PlaneMesh.new()
		ribbon.size = Vector2(0.011, radius * 1.15)
		ribbon.orientation = PlaneMesh.FACE_Z
		ribbon.center_offset = Vector3(0, -radius * 0.575, 0)
		ribbon.subdivide_depth = 14
		var skin := ShaderMaterial.new()
		skin.shader = _flutter
		skin.set_shader_parameter(&"tint", Color(["b5562a", "e8dcb8", "c79a34"][i]))
		ribbon.material = skin
		_strips.append(skin)
		var strip := part(ribbon, Vector3((i - 1) * radius * 0.42, -radius * 0.12 - absf(i - 1) * 0.01, 0.073), _head)
		strip.visibility_range_end = 14.0
		strip.extra_cull_margin = 0.3
