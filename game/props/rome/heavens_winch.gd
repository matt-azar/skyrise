class_name RomeHeavensWinch
extends Prop
## The cloud windlass. It hauls the painted clouds on their wires across the firmament and
## over the stage, and the sky over Rome follows. Whatever it is left at, stays.

const NOTCHES: Array[Array] = [[0.0, "CLEAR"], [0.25, "FAIR"], [0.5, "GLOOMY"], [0.7, "THREATENING"], [1.0, "PRODIGIOUS"]]
## Each cloud, from the winch: where it hangs in foul weather and in fair, and its width.
const CLOUDS: Array[Array] = [
	[Vector3(-1.8, 3.2, -3.8), Vector3(-1.5, 3.0, -2.3), 1.9], [Vector3(-4.6, 3.5, -4.4), Vector3(-5.8, 3.0, -2.4), 2.2],
	[Vector3(-3.2, 3.75, -8.4), Vector3(-1.8, 3.05, -10.8), 2.2], [Vector3(-6.0, 3.4, -8.2), Vector3(-6.0, 3.05, -10.7), 2.4],
	[Vector3(-0.8, 3.35, -7.0), Vector3(0.2, 3.0, -8.6), 1.6],
	[Vector3(8.0, 3.75, 11.6), Vector3(5.4, 4.05, 11.6), 2.4], [Vector3(11.2, 3.9, 12.6), Vector3(16.2, 4.1, 12.6), 2.8], [Vector3(13.6, 3.65, 11.2), Vector3(16.8, 4.0, 11.2), 2.2],
]

var _clouds: Array[Node3D] = []
var _paint: ShaderMaterial
var _wheel: Node3D
var _pointer: Node3D
var _station: PropStation
var _sound: AudioStreamPlayer3D
var _rome: Rome
var _shown := 0.7
var _storm := 0.7
var _said := -1


func _ready() -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/rome/heavens_cloud.gdshader") as Shader
	_paint.set_shader_parameter(&"flash", 0.0)
	for i: int in CLOUDS.size():
		_clouds.append(_cloud(float(CLOUDS[i][2]), i))
	_wheel = RomeHeavensKit.wheel(self, 0.46, Vector3(0, 1.0, 0.3), self)
	_pointer = pivot(Vector3(0, 1.98, 0.075))
	box(Vector3(0.018, 0.3, 0.012), Vector3(0, 0.12, 0), "#8a2a20 r0.6", _pointer)
	ball(0.028, Vector3.ZERO, "#b8923f r0.35 m0.9", _pointer)
	_sound = loop("loop_rome_heavens_winch", Vector3(0, 1, 0), -7.0)
	_station = station("Turn the cloud windlass", "A and D wind the weather     Esc lets go", Vector3(1.0, 1.1, 0.5), Vector3(0, 1.1, 0.35), Vector3(0.55, 1.78, 1.75), Vector3(-0.75, 2.4, -1.2))
	_station.field_of_view = 80.0
	_rome = Rome.of(self)
	if _rome != null:
		_rome.weather_changed.connect(func(now: float) -> void: _storm = now)
		_rome.lightning.connect(_flash)
		_storm = _rome.storm
	_shown = _storm
	_place()


func _process(delta: float) -> void:
	var turn := _station.stick().x if _station.in_use() else 0.0
	if turn != 0.0:
		_storm = clampf(_storm - turn * delta * 0.16, 0.0, 1.0)
		_wheel.rotation.z += turn * delta * 1.9
		_tell(_storm)
		if _rome != null:
			_rome.set_storm(_storm)
	if (turn != 0.0) != _sound.playing:
		_sound.playing = turn != 0.0
	if absf(_shown - _storm) > 0.0005 and RomeHeavensKit.is_near(self, 40.0):
		_shown = lerpf(_shown, _storm, 1.0 - exp(-2.2 * delta))
		_place()


func _tell(now: float) -> void:
	var notch := 0
	for i: int in NOTCHES.size():
		if absf(now - float(NOTCHES[i][0])) < absf(now - float(NOTCHES[notch][0])):
			notch = i
	if notch != _said:
		_said = notch
		sound("rome_heavens_tick", Vector3(0, 1.9, 0), -8.0)
		if notch == 0 and _rome != null:
			_rome.tell(&"clear_sky")


func _place() -> void:
	for i: int in _clouds.size():
		var way := smoothstep(0.0, 1.0, _shown)
		_clouds[i].position = (CLOUDS[i][1] as Vector3).lerp(CLOUDS[i][0], way)
	_pointer.rotation.z = deg_to_rad(lerpf(-62.0, 62.0, _shown))


func _flash(strength: float) -> void:
	if RomeHeavensKit.is_near(self, 40.0):
		var tween := create_tween()
		tween.tween_property(_paint, "shader_parameter/flash", strength * 0.5, 0.08)
		tween.tween_property(_paint, "shader_parameter/flash", 0.0, 0.8)


## Two cut-out boards, one behind the other, on a batten with ropes.
func _cloud(wide: float, number: int) -> Node3D:
	var node := pivot(Vector3.ZERO)
	for layer: int in 2:
		var tall := wide * (0.3 if layer == 0 else 0.38)
		var outline := RomeHeavensKit.billows(wide * (1.0 - 0.12 * layer), tall, 5 - layer, number * 7 + layer)
		var shift := Vector3((layer - 0.5) * 0.4, layer * 0.2, -0.09 * layer)
		part(Shapes.prism(outline, 0.018, _paint), shift, node)
		# The scene painter's curls, in white lead, on each swell of the board.
		for curl: int in 3:
			var to := 1.0 if (curl + layer) % 2 == 0 else -1.0
			var middle := shift + Vector3(wide * (curl - 1) * 0.24, tall * (0.44 + 0.08 * (curl % 2)), 0.014)
			var stroke := PackedVector3Array()
			for k: int in 19:
				var round_to := k * 0.5
				var far := wide * 0.075 * (1.0 - k / 24.0)
				stroke.append(middle + Vector3(cos(round_to) * far * to, sin(round_to) * far * 0.72, 0))
			part(Shapes.tube(stroke, wide * 0.006, Blocks.material("#d8d4cc r0.9"), 4), Vector3.ZERO, node)
	var up := 5.15 - 3.4
	for x: float in [-0.32, 0.32]:
		cylinder(0.007, up, Vector3(wide * x, up / 2.0, -0.04), "#9a835c r0.95", node)
	RomeHeavensKit.merge(node)
	return node
