extends Prop
## A spectroscope. It spreads the light of one thing at a time into colors, and
## A.V. has labeled what each light turned out to be.

## Name, note, brightness, middle, lines of [place, width, strength].
const LIGHTS: Array[Array] = [
	["Candle", "Everything, mostly red. Warm and honest.", 1.2, 0.78, []],
	["Neon, from the street", "Red and orange. It says HOTEL.", 0.02, 0.5, [[0.86, 0.004, 3.0], [0.82, 0.003, 2.2], [0.79, 0.003, 2.6], [0.75, 0.003, 1.8], [0.72, 0.003, 1.6], [0.9, 0.003, 1.4], [0.52, 0.002, 0.5]]],
	["Sunlight, kept from March", "Dark lines where the sun leaves something out.", 1.3, 0.5, [[0.14, 0.004, -0.9], [0.27, 0.003, -0.85], [0.42, 0.003, -0.8], [0.5, 0.005, -0.8], [0.66, 0.0025, -0.95], [0.67, 0.0025, -0.95], [0.84, 0.004, -0.9], [0.93, 0.003, -0.8]]],
	["Window across the park", "A lamp like ours. The same lamp, line for line.", 0.9, 0.7, [[0.31, 0.002, 1.2], [0.58, 0.002, 1.6], [0.665, 0.002, 1.4], [0.45, 0.02, -0.6]]],
	["This room", "One line. It wasn't there before you came.", 0.0, 0.5, [[0.59, 0.003, 3.0]]],
]

var source := 0

var _station: PropStation
var _paint: ShaderMaterial
var _name: Label3D
var _note: Label3D
var _drum: Node3D


func _ready() -> void:
	# The band hangs in a dark box inside the cabinet, where only this eye goes.
	var dark := pivot(Vector3(0, 0.45, 0))
	for wall: Array in [[Vector3(0.62, 0.42, 0.005), Vector3(0, 0, -0.17)], [Vector3(0.005, 0.42, 0.34), Vector3(-0.31, 0, 0)], [Vector3(0.005, 0.42, 0.34), Vector3(0.31, 0, 0)], [Vector3(0.62, 0.005, 0.34), Vector3(0, 0.21, 0)], [Vector3(0.62, 0.005, 0.34), Vector3(0, -0.21, 0)]]:
		box(wall[0], wall[1], "#020202 r1", dark)
	var band := QuadMesh.new()
	band.size = Vector2(0.27, 0.05)
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/penthouse/model_spectrum.gdshader")
	band.material = _paint
	part(band, Vector3(0, 0.02, -0.16), dark)
	for i: int in 21: # A scale to read it by.
		words("|" if i % 5 == 0 else "'", 0.007, Vector3(-0.13 + i * 0.013, 0.053, -0.16), Color("8a6a3a"), "typed", dark)
	_name = words("", 0.013, Vector3(0, -0.032, -0.16), Color("d8b070"), "deco", dark)
	_note = words("", 0.013, Vector3(0, -0.053, -0.16), Color("a89a84"), "hand", dark)
	_drum = pivot(Vector3(0.2, 1.1, 0))
	cylinder(0.045, 0.03, Vector3.ZERO, "pent_brass", _drum)
	for i: int in 10:
		box(Vector3(0.006, 0.032, 0.006), Vector3(sin(TAU * i / 10.0) * 0.045, 0, cos(TAU * i / 10.0) * 0.045), "pent_brass", _drum)
	_station = station("Look through the spectroscope", "[A] [D]  Change the light   [Esc]  Step back", Vector3(0.5, 0.4, 0.4), Vector3(0, 1.15, 0.1), Vector3(0, 0.455, 0.1), Vector3(0, 0.45, -0.16))
	_station.field_of_view = 44.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		var step := int(event.is_action_pressed(&"right") or event.is_action_pressed(&"interact")) - int(event.is_action_pressed(&"left"))
		if step != 0:
			sound("penthouse_dial", Vector3(0.2, 1.0, 0.1), -10.0, 1.2)
			show_light(posmod(source + step, LIGHTS.size())))
	show_light(0)
	Blocks.light_from_probes(self)


func show_light(which: int) -> void:
	source = which
	var light := LIGHTS[which]
	_name.text = light[0]
	_note.text = light[1]
	_paint.set_shader_parameter(&"base", light[2])
	_paint.set_shader_parameter(&"middle", light[3])
	var lines := PackedVector4Array()
	for i: int in 10:
		var line: Array = (light[4] as Array)[i] if i < (light[4] as Array).size() else [0.0, 0.001, 0.0]
		lines.append(Vector4(line[0], line[1], line[2], 0.0))
	_paint.set_shader_parameter(&"lines", lines)
	_drum.rotation.y = which * TAU / 5.0
