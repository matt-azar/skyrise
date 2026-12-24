extends Prop
## A listening booth. Keys bring in six night singers one by one, and the
## temperature sets how fast they sing.

## Name, sound, loudness, and how closely it follows the temperature.
const SINGERS: Array[Array] = [
	["Snowy tree cricket", "loop_museum_small_tree", -8.0, 1.0],
	["Field cricket", "loop_museum_small_field", -11.0, 0.7],
	["Katydid", "loop_museum_small_katydid", -8.0, 0.5],
	["Conehead", "loop_museum_small_conehead", -16.0, 0.4],
	["Cicada", "loop_museum_small_cicada", -12.0, 0.2],
	["Spring peeper", "loop_museum_small_peeper", -11.0, 0.3],
]
const COLDEST := 55.0
const HOTTEST := 90.0
const REACH := 11.0
const FADE := 2.5

var warmth := 72.0 # Fahrenheit.

var _on: Array[bool] = []
var _loops: Array[AudioStreamPlayer3D] = []
var _lights: Array[MeshInstance3D] = []
var _meadow: ShaderMaterial
var _station: PropStation
var _dial: Label3D
var _pointer: Node3D
var _lit: StandardMaterial3D
var _unlit: StandardMaterial3D


func _ready() -> void:
	_lit = Blocks.paint("#ffc86a r0.4 g2.2")
	_unlit = Blocks.paint("#3a3226 r0.5")
	var night := QuadMesh.new()
	night.size = Vector2(1.6, 0.8)
	_meadow = ShaderMaterial.new()
	_meadow.shader = load("res://game/props/museum/small/meadow.gdshader") as Shader
	night.material = _meadow
	part(night, Vector3(0, 1.62, -0.6))
	var board := pivot(Vector3(0, 0.97, -0.33))
	board.rotation.x = -PI / 2.0 + 0.5
	board.position += board.basis.z * 0.01
	for i: int in SINGERS.size():
		var at := Vector3((i % 3 - 1.0) * 0.36 - 0.12, 0.07 - 0.15 * (i / 3), 0.012)
		_lights.append(rounded(Vector3(0.05, 0.05, 0.02), 0.008, at, "#3a3226 r0.5", board))
		words(str(i + 1), 0.026, at + Vector3(0, 0, 0.0115), Color("e6dcc0"), "sign", board)
		words(SINGERS[i][0], 0.021, at + Vector3(0, -0.045, -0.009), Color("e6dcc0"), "serif", board)
		_on.append(false)
		var singer := loop(SINGERS[i][1], Vector3((i - 2.5) * 0.22, 1.5, -0.5), -80.0, REACH)
		_loops.append(singer)
	_dial = words("", 0.034, Vector3(0.62, 0.07, 0.012), Color("e6dcc0"), "typed", board)
	box(Vector3(0.012, 0.16, 0.004), Vector3(0.62, -0.05, 0.004), "#efe6d0 r0.8", board)
	_pointer = box(Vector3(0.05, 0.01, 0.01), Vector3(0.62, -0.05, 0.01), "#b03028 r0.5", board)
	_station = station("Listen to the night chorus", "[1] - [6]  Singers     [W] [S]  Temperature", Vector3(1.5, 0.5, 0.3), Vector3(0, 1.05, -0.3),
			Vector3(0, 1.6, 0.42), Vector3(0, 1.32, -0.5))
	_station.pressed.connect(_on_pressed)
	lamp(Vector3(0, 1.5, -0.1), Color("ffd8a0"), 0.8, 1.6)
	_set_warmth(warmth)
	set_process(false)


func _process(delta: float) -> void:
	var stick := _station.stick().y
	if stick != 0.0:
		_set_warmth(warmth - stick * delta * 9.0)
	var busy := _station.in_use()
	var singing := 0.0
	for i: int in SINGERS.size():
		var goal: float = db_to_linear(SINGERS[i][2]) if _on[i] else 0.0
		_loops[i].volume_linear = move_toward(_loops[i].volume_linear, goal, delta / FADE * db_to_linear(SINGERS[i][2]))
		if _loops[i].playing and not _on[i] and _loops[i].volume_linear <= 0.0:
			_loops[i].stop()
		busy = busy or _loops[i].playing
		singing += 1.0 if _on[i] else 0.0
	_meadow.set_shader_parameter("singers", singing)
	set_process(busy)


func sing(number: int, on: bool) -> void:
	_on[number] = on
	_lights[number].material_override = _lit if on else _unlit
	if on and not _loops[number].playing:
		_loops[number].volume_linear = 0.0
		_loops[number].play(randf() * _loops[number].stream.get_length())
	set_process(true)


func singing() -> int:
	return _on.count(true)


func _on_pressed(event: InputEvent) -> void:
	set_process(true)
	var number := Captions.picked(event)
	if number >= 0 and number < SINGERS.size():
		sound("button", Vector3(0, 1.0, -0.3), -14.0)
		sing(number, not _on[number])


## The snowy tree cricket chirps so evenly that its chirps in 13 seconds, plus
## 40, give the temperature. The recording has 2.5 a second.
func _set_warmth(new_warmth: float) -> void:
	warmth = clampf(new_warmth, COLDEST, HOTTEST)
	_dial.text = "%d F" % roundi(warmth)
	_pointer.position.y = remap(warmth, COLDEST, HOTTEST, -0.125, 0.025)
	var pace := (warmth - 40.0) / 13.0 / 2.5
	for i: int in SINGERS.size():
		_loops[i].pitch_scale = lerpf(1.0, pace, float(SINGERS[i][3]))
