extends MuseumDiorama
## A Manhattan roof after dark, one lamp, and what comes to it.

const MOTHS := 16
const LAMP := Vector3(-0.95, 2.12, -0.95)

var _turbine: Node3D
var _moths: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _bulb: StandardMaterial3D
var _glow: OmniLight3D
var _lit := true
var _pull := 1.0


func _init() -> void:
	title = "CITY ROOFTOP"
	painting = "roof"
	horizon = 0.74
	loop_id = "loop_city"
	loop_db = -6.0
	act_label = "BULB"
	act_prompt = "Switch the roof lamp"
	hours = [["Dusk", 1.0, 0.0, 1.0, Color.WHITE], ["Late", 0.5, 0.25, 0.35, Color("90a8e8")], ["Off", 0.05, 0.3, 0.0, Color.WHITE]]


func _scene() -> void:
	terrain(func(x: float, z: float) -> float: return 0.05 + 0.012 * sin(x * 9.0) * cos(z * 7.0), Blocks.material("museum_gravel"), 0.2)
	var brick := "#5a3a30 r0.9"
	# The parapet, and the bulkhead the stairs come up into.
	box(Vector3(wide, 0.62, 0.16), Vector3(0, GROUND + 0.36, -1.52), brick)
	box(Vector3(wide, 0.05, 0.24), Vector3(0, GROUND + 0.69, -1.52), "#8a857a r0.8")
	for i: int in 7:
		box(Vector3(wide, 0.006, 0.164), Vector3(0, GROUND + 0.12 + i * 0.08, -1.52), "#33241f r1")
	box(Vector3(1.0, 2.7, 0.75), Vector3(-1.4, GROUND + 1.35, -1.35), "#4b4640 r0.9")
	box(Vector3(1.1, 0.06, 0.85), Vector3(-1.4, GROUND + 2.72, -1.35), "#2e2b28 r0.8")
	box(Vector3(0.66, 1.62, 0.03), Vector3(-1.42, GROUND + 0.87, -0.965), "#3f5650 r0.5")
	box(Vector3(0.02, 0.12, 0.05), Vector3(-1.18, GROUND + 0.85, -0.94), "steel")
	tube([LAMP + Vector3(0, 0.1, -0.03), LAMP + Vector3(0, 0.16, 0.06), LAMP + Vector3(0, 0.12, 0.15)], 0.012, "metal_dark")
	lathe([Vector2(0.11, 0), Vector2(0.09, 0.035), Vector2(0.03, 0.07), Vector2(0.018, 0.1)], LAMP + Vector3(0, 0.03, 0.16), "#26302c r0.4")
	_bulb = Blocks.paint("#ffd890 g6").duplicate() as StandardMaterial3D
	part(Shapes.sphere(Vector3(0.05, 0.065, 0.05), _bulb, 14), LAMP + Vector3(0, 0.02, 0.16))
	_glow = hidden_lamp(LAMP + Vector3(0, -0.02, 0.17), "#ffc070", 1.5, 3.2)
	hidden_lamp(Vector3(0.9, 3.1, -0.4), "#8a90c8", 0.55)
	# Vents, a mast and a turbine.
	for vent: Vector2 in [Vector2(0.35, -1.2), Vector2(0.55, -1.1)]:
		cylinder(0.045, 0.5, Vector3(vent.x, GROUND + 0.28, vent.y), "#59605f r0.6")
		cylinder(0.055, 0.03, Vector3(vent.x, GROUND + 0.52, vent.y), "#444a49 r0.6")
	tube([Vector3(1.55, GROUND, -1.3), Vector3(1.55, 2.95, -1.3)], 0.014, "steel")
	for i: int in 5:
		var high := 2.88 - i * 0.12
		tube([Vector3(1.55 - 0.3 + i * 0.035, high, -1.3), Vector3(1.55 + 0.3 - i * 0.035, high, -1.3)], 0.006, "steel")
	cylinder(0.13, 0.3, Vector3(1.05, GROUND + 0.18, -0.95), "#70777a r0.45 m0.6")
	_turbine = pivot(Vector3(1.05, GROUND + 0.36, -0.95))
	for i: int in 16:
		var fin := box(Vector3(0.012, 0.24, 0.07), Vector3(sin(TAU * i / 16.0), 0.5, cos(TAU * i / 16.0)) * Vector3(0.15, 0.25, 0.15), "#8a9194 r0.4 m0.7", _turbine)
		fin.rotation.y = TAU * i / 16.0 + 0.6
	lathe([Vector2(0.17, 0), Vector2(0.15, 0.04), Vector2(0.07, 0.08), Vector2(0, 0.09)], Vector3(0, 0.245, 0), "#8a9194 r0.4 m0.7", _turbine)
	var chair := (load("res://art/models/SchoolChair_01/SchoolChair_01.gltf") as PackedScene).instantiate() as Node3D
	chair.position = Vector3(-0.25, GROUND + 0.05, -0.75)
	chair.rotation_degrees.y = 155
	add_child(chair)
	Blocks.light_from_probes(chair)
	# A tin of cigarette ends would be somebody. A tin of rain is only weather.
	lathe([Vector2(0.04, 0), Vector2(0.042, 0.08), Vector2(0.038, 0.08), Vector2(0.036, 0.01)], Vector3(0.08, GROUND + 0.055, -0.62), "#8f8a80 r0.4 m0.7")
	var paints: Array[String] = ["#c8b898 r1", "#a89878 r1", "#8a7a68 r1", "#d8d0c0 r1"]
	for i: int in MOTHS:
		var moth := pivot(LAMP)
		var big := 0.7 + 0.6 * absf(sin(i * 3.7))
		moth.scale = Vector3.ONE * big
		part(Shapes.sphere(Vector3(0.006, 0.006, 0.022), Blocks.material(paints[i % 4]), 6), Vector3.ZERO, moth)
		for side: float in [-1.0, 1.0]:
			var wing := pivot(Vector3.ZERO, moth)
			var sheet := part(Shapes.prism(PackedVector2Array([Vector2(0, 0.006), Vector2(side * 0.026, 0.014), Vector2(side * 0.022, -0.006), Vector2(side * 0.01, -0.015), Vector2(0, -0.006)]), 0.0008, Blocks.material(paints[i % 4])), Vector3.ZERO, wing)
			sheet.rotation.x = PI / 2.0
			_wings.append(wing)
		_moths.append(moth)


func _live(delta: float) -> void:
	_turbine.rotation.y += delta * (1.1 + 0.5 * sin(time * 0.3))
	_pull = move_toward(_pull, 1.0 if _lit and hour < 2 else 0.0, delta * 0.25)
	for i: int in MOTHS:
		var speed := 1.6 + fmod(i * 0.77, 1.5)
		var turn := time * speed + i * 2.4
		var far := 0.1 + 0.05 * (i % 6) + 0.05 * sin(time * 2.3 + i)
		var spot := Vector3(cos(turn) * far, sin(turn * 1.37 + i) * far * 0.7, 0.16 + sin(turn) * far)
		_moths[i].position = LAMP + spot + (1.0 - _pull) * Vector3(1.4 * sin(i * 1.9), 1.5 + 0.1 * i, -0.4)
		_moths[i].rotation.y = -turn
		_moths[i].visible = _pull > 0.02
	for i: int in _wings.size():
		_wings[i].rotation.z = sin(time * 38.0 + i / 2) * 0.9 * (1.0 if i % 2 == 0 else -1.0)


func _act() -> void:
	_lit = not _lit
	_show_lamp()


func _hour_changed() -> void:
	_show_lamp()


func _light(part_done: float, from: Array, to: Array) -> void:
	super(part_done, from, to)
	_show_lamp()


## The bulb belongs to the roof, so the dial only turns it off with the case.
func _show_lamp() -> void:
	var on := _lit and hour < 2
	_glow.visible = on
	_glow.light_energy = 1.5
	_glow.light_color = Color("ffc070")
	_bulb.emission_energy_multiplier = 6.0 if on else 0.0
