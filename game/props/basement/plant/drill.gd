class_name PlantDrill
extends Prop
## A drill press on the line shaft. Hold the lever down and it goes through.

const TOP := 1.62
const TRAVEL := 0.42
const SPOTS: Array[Vector2] = [Vector2(0, 0), Vector2(-0.1, 0.05), Vector2(0.1, 0.05), Vector2(-0.1, -0.06), Vector2(0.1, -0.06), Vector2(0, 0.09)]

var holes := 0

var _station: PropStation
var _quill: Node3D
var _bit: Node3D
var _lever: Node3D
var _plate: Node3D
var _marks: Array[MeshInstance3D] = []
var _bite: AudioStreamPlayer3D
var _curls: CPUParticles3D
var _down := 0.0
var _deep := 0.0


func _ready() -> void:
	remember()
	_quill = pivot(Vector3(0, TOP, 0.1))
	cylinder(0.035, 0.5, Vector3(0, 0.1, 0), PlantKit.STEEL, _quill)
	_bit = pivot(Vector3(0, -0.16, 0), _quill)
	var made := BowlingAssembly.new()
	made.cylinder(0.03, 0.08, Vector3(0, 0.02, 0), PlantKit.BLACK)
	made.cylinder(0.009, 0.16, Vector3(0, -0.09, 0), PlantKit.STEEL)
	for i: int in 6:
		made.box(Vector3(0.024, 0.005, 0.01), Vector3(0, -0.04 - i * 0.02, 0), PlantKit.STEEL, Vector3(20, i * 55, 0))
	part(made.build(), Vector3.ZERO, _bit)
	_lever = pivot(Vector3(0.15, 1.85, 0.05))
	var arms := BowlingAssembly.new()
	for i: int in 3:
		arms.cylinder(0.009, 0.24, Vector3(0.03, cos(i * TAU / 3.0) * 0.12, sin(i * TAU / 3.0) * 0.12), PlantKit.STEEL, Vector3(i * 120, 0, 0))
		arms.ball(Vector3.ONE * 0.04, Vector3(0.03, cos(i * TAU / 3.0) * 0.24, sin(i * TAU / 3.0) * 0.24), PlantKit.BLACK)
	part(arms.build(), Vector3.ZERO, _lever)
	_plate = pivot(Vector3(0, 0.985, 0.1))
	box(Vector3(0.34, 0.012, 0.26), Vector3.ZERO, PlantKit.BRASS, _plate)
	for spot: Vector2 in SPOTS:
		var mark := cylinder(0.011, 0.003, Vector3(spot.x, 0.0062, spot.y), "#0c0a08 r0.9", _plate)
		mark.hide()
		_marks.append(mark)
	_bite = loop("loop_plant_drill", Vector3(0, 1, 0), -8.0, 14.0)
	_curls = PlantKit.sparks(self, Vector3(0, 1.0, 0.1), Vector3.UP)
	_curls.mesh = Blocks.box_mesh(Vector3(0.012, 0.002, 0.004), PlantKit.BRASS)
	_curls.initial_velocity_max = 1.4
	_curls.initial_velocity_min = 0.5
	_curls.spread = 60.0
	_curls.amount = 24
	_station = station("Use the drill press", "Hold [Space]  Bring the drill down      [Esc]  Step back", Vector3(0.6, 0.8, 0.5), Vector3(0, 1.3, 0.12), Vector3(0.18, 1.5, 0.85), Vector3(0, 1.12, 0.08))
	_station.finished.connect(func() -> void: _bite.stop())


func capture() -> Variant:
	return holes


func restore(state: Variant) -> void:
	holes = int(state)
	_show()


func _show() -> void:
	var now := holes % (SPOTS.size() + 1)
	for i: int in SPOTS.size():
		_marks[i].visible = i < now
	var next := SPOTS[mini(now, SPOTS.size() - 1)]
	_plate.position = Vector3(-next.x, 0.985, 0.1 - next.y)


func _process(delta: float) -> void:
	if not PlantKit.is_near(self, 16.0):
		return
	var turning := PlantLineShaft.turning(self)
	_bit.rotate_y(delta * 34.0 * turning)
	if not _station.in_use() and _down <= 0.0:
		return
	var pressing := _station.is_held()
	if pressing and turning < 0.2:
		_station.say_hint("The belts have stopped. No power, no drill.")
		pressing = false
	var limit := 0.83 + 0.17 * _deep
	_down = move_toward(_down, limit if pressing else 0.0, delta * (1.6 if _down < 0.8 or not pressing else 0.5))
	var cutting := pressing and _down > 0.81
	_deep = minf(_deep + delta / 1.3, 1.0) if cutting else (0.0 if _down < 0.6 else _deep)
	_quill.position.y = TOP - _down * TRAVEL
	_lever.rotation.x = _down * 2.6
	if cutting != _bite.playing:
		_bite.playing = cutting
		_curls.emitting = cutting
	_bite.pitch_scale = 0.85 + 0.35 * _deep
	if _deep >= 1.0:
		_deep = 0.0
		holes += 1
		_station._armed = false
		sound("plant_detent", Vector3(0, 1, 0), -4.0, 1.4)
		_marks[mini((holes - 1) % (SPOTS.size() + 1), SPOTS.size() - 1)].show()
		fact("plant_drilled")
		if holes % (SPOTS.size() + 1) == 0:
			Captions.say(self, "A fresh plate. The old one is gone from the bin already.")
		get_tree().create_timer(0.7, false).timeout.connect(_show)
