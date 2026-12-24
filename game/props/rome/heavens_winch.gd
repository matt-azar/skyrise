class_name RomeHeavensWinch
extends Prop
## The cloud windlass. It hauls the painted clouds on their wires across the firmament and
## over the stage, and the sky over Rome follows. Whatever it is left at, stays.

const NOTCHES: Array[Array] = [[0.0, "CLEAR"], [0.25, "FAIR"], [0.5, "GLOOMY"], [0.7, "THREATENING"], [1.0, "PRODIGIOUS"]]
## Each cloud, from the winch: where it hangs in foul weather and in fair, and its width.
const CLOUDS: Array[Array] = [
	[Vector3(-1.4, 3.15, -2.2), Vector3(-7.6, 3.6, -1.4), 2.3], [Vector3(1.0, 3.35, -3.9), Vector3(2.0, 3.5, -1.2), 1.9],
	[Vector3(-4.6, 3.2, -3.4), Vector3(-9.0, 3.4, -2.6), 2.6], [Vector3(-3.2, 3.55, -6.4), Vector3(-9.1, 3.7, -5.0), 2.2],
	[Vector3(-0.4, 3.7, -8.2), Vector3(1.7, 3.6, -11.2), 1.9], [Vector3(-6.2, 3.5, -9.0), Vector3(-9.0, 3.6, -11.6), 2.0],
	[Vector3(8.0, 3.75, 11.6), Vector3(4.6, 4.05, 11.6), 2.4], [Vector3(11.2, 3.9, 12.6), Vector3(16.4, 4.1, 12.6), 2.8], [Vector3(13.6, 3.65, 11.2), Vector3(17.2, 4.0, 11.2), 2.2],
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
	for i: int in CLOUDS.size():
		_clouds.append(_cloud(float(CLOUDS[i][2]), i))
	_wheel = RomeHeavensKit.wheel(self, 0.46, Vector3(0, 1.0, 0.3), self)
	_pointer = pivot(Vector3(0, 1.98, 0.075))
	box(Vector3(0.018, 0.3, 0.012), Vector3(0, 0.12, 0), "#8a2a20 r0.6", _pointer)
	ball(0.028, Vector3.ZERO, "#b8923f r0.35 m0.9", _pointer)
	_sound = loop("loop_rome_heavens_winch", Vector3(0, 1, 0), -7.0)
	_station = station("Turn the cloud windlass", "A and D wind the weather     Esc lets go", Vector3(1.0, 1.1, 0.5), Vector3(0, 1.1, 0.35), Vector3(0.1, 1.72, 1.6), Vector3(-0.35, 2.32, -1.2))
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
		var outline := PackedVector2Array()
		var lumps := 4 + layer
		for i: int in lumps * 6 + 1: # Billows along the top.
			var u := float(i) / (lumps * 6)
			var arch := sqrt(maxf(sin(PI * u), 0.0)) * (0.62 + 0.38 * absf(sin(PI * u * lumps + number * 0.9 + layer)))
			outline.append(Vector2((u - 0.5) * wide, arch * tall - tall * 0.35))
		for i: int in range(1, 12): # And a flatter belly.
			var u := 1.0 - i / 12.0
			outline.append(Vector2((u - 0.5) * wide * 0.97, -tall * (0.35 + 0.16 * absf(sin(PI * u * 3.0 + number)))))
		part(Shapes.prism(outline, 0.018, _paint), Vector3((layer - 0.5) * 0.24, layer * 0.1, -0.09 * layer), node)
	var up := 5.15 - 3.4
	for x: float in [-0.32, 0.32]:
		cylinder(0.007, up, Vector3(wide * x, up / 2.0, -0.04), "#9a835c r0.95", node)
	RomeHeavensKit.merge(node)
	return node
