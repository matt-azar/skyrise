extends Prop
## The Society's climate desk: a screen for every setting, two dials that read
## the air, and a pilot light for each thing that is running.

const SCREEN := preload("res://game/props/greenhouse/climate_screen.gd")
## The leaning face of the desk. Everything on it is placed across, up and out.
const FACE := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.970296, -0.241922), Vector3(0, 0.241922, 0.970296)), Vector3(0, 1.19, 0.03))
const DIAL := 0.1
const SWEEP := 270.0
const PILOTS: Array[StringName] = [&"lamp", &"mist", &"fountain", &"night"]
const PILOT_COLORS: Array[Color] = [Color("ffd9a0"), Color("cfe9ea"), Color("5fd0b0"), Color("9fc4ff")]

var screen: SCREEN

var _climate: GreenhouseClimate
var _needles: Array[Node3D] = []
var _lamps: Array[StandardMaterial3D] = []


func _ready() -> void:
	_climate = GreenhouseClimate.of(self)
	var face := pivot(Vector3.ZERO)
	face.transform = FACE
	screen = SCREEN.new()
	screen.name = "Station"
	screen.position = Vector3(-0.19, 0.045, 0.026)
	face.add_child(screen)
	_needles.append(_dial(face, Vector3(0.39, 0.2, 0.027), 0, 100, 20, "Damp", "%"))
	_needles.append(_dial(face, Vector3(0.39, -0.055, 0.027), 40, 100, 10, "Warmth", "\u00b0F"))
	for i: int in PILOTS.size():
		var at := Vector3(0.3 + 0.06 * i, -0.235, 0.02)
		var paint := StandardMaterial3D.new()
		paint.roughness = 0.12
		paint.emission_enabled = true
		paint.emission = PILOT_COLORS[i]
		ball(0.0115, at, "#808080", face).material_override = paint
		_lamps.append(paint)
		words(["Lamps", "Mist", "Jets", "Night"][i], 0.0125, at + Vector3(0, -0.031, -0.0035), GreenhouseParts.INK, "serif_bold", face)
	for i: int in 6:
		words(str(i + 1), 0.018, Vector3(-0.49 + 0.12 * i, -0.31, 0.0385), GreenhouseParts.INK, "serif_bold", face)
	GreenhouseParts.plate(self, "Climate", Vector2(0.24, 0.034), Vector3(0, 1.595, 0.143))
	_climate.sampled.connect(_read)
	_read()


func _dial(face: Node3D, at: Vector3, low: int, high: int, step: int, title: String, unit: String) -> Node3D:
	var marks := pivot(at, face)
	var fine := roundi((high - low) / float(step)) * 10
	for i: int in fine + 1:
		var turn := pivot(Vector3.ZERO, marks)
		turn.rotation.z = deg_to_rad(SWEEP / 2.0 - SWEEP * i / fine)
		var big := i % 10 == 0
		box(Vector3(0.002 if big else 0.0008, 0.013 if big else 0.007, 0.0006), Vector3(0, DIAL * 0.88, 0.0004), GreenhouseParts.LABEL, turn)
	GreenhouseParts.join(marks, "dial %d" % fine).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	for number: int in range(low, high + 1, step):
		var turn := deg_to_rad(SWEEP / 2.0 - SWEEP * (number - low) / float(high - low))
		words(str(number), 0.0155, at + Vector3(-sin(turn), cos(turn), 0) * DIAL * 0.68 + Vector3(0, 0, 0.001), GreenhouseParts.INK, "serif", face)
	words(title, 0.0155, at + Vector3(0, -0.03, 0.001), GreenhouseParts.INK, "serif_bold", face)
	words(unit, 0.014, at + Vector3(0, -0.052, 0.001), GreenhouseParts.INK, "serif", face)
	var needle := pivot(at + Vector3(0, 0, 0.004), face)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.0035, -0.02), Vector2(0.0035, -0.02), Vector2(0.0008, 0.084), Vector2(-0.0008, 0.084)]), 0.0015,
			Blocks.material("#8a2f1c r0.5")), Vector3.ZERO, needle)
	var boss := cylinder(0.008, 0.005, Vector3(0, 0, 0.001), GreenhouseParts.BRASS, needle)
	boss.rotation.x = PI / 2.0
	var cover := cylinder(DIAL, 0.001, at + Vector3(0, 0, 0.012), "#ffffff r0.04 a0.06", face)
	cover.rotation.x = PI / 2.0
	return needle


func _read() -> void:
	var readings: Array[float] = [_climate.humidity / 100.0, (_climate.temperature - 40.0) / 60.0]
	for i: int in 2:
		var turn := deg_to_rad(SWEEP / 2.0 - SWEEP * clampf(readings[i], -0.02, 1.02))
		if is_inside_tree():
			create_tween().tween_property(_needles[i], ^"rotation:z", turn, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for i: int in PILOTS.size():
		var on: bool = _climate.garden.value(&"lamp", "white") != "off" if i == 0 else _climate.is_on(PILOTS[i])
		_lamps[i].albedo_color = PILOT_COLORS[i].darkened(0.3 if on else 0.72)
		_lamps[i].emission_energy_multiplier = 1.7 if on else 0.0
