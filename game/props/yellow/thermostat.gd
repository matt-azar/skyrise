extends YellowProp
## A round wall thermostat. The hum of the floor follows it. The other needle reads the room,
## and follows slowly.

const COLDEST := 55.0
const HOTTEST := 85.0
const SWEEP := deg_to_rad(210.0)

var _set_to := 72.0
var _reads := 72.0
var _knob: Node3D
var _needle: Node3D
var _station: PropStation


func _ready() -> void:
	piece("walls/thermostat")
	for i: int in 7:
		var heat := COLDEST + i * 5.0
		var turn := _angle(heat)
		var at := Vector3(-sin(turn) * 0.029, cos(turn) * 0.029, 0.0242)
		label("%d" % heat, 0.0062, at)
		var tick := box(Vector3(0.0006, 0.004, 0.0004), Vector3(-sin(turn) * 0.0342, cos(turn) * 0.0342, 0.0241), "#2a2418 r0.8")
		tick.rotation.z = turn
	label("COMFORT", 0.0042, Vector3(0, -0.017, 0.0242))
	_needle = pivot(Vector3(0, 0, 0.0246))
	box(Vector3(0.0009, 0.022, 0.0004), Vector3(0, 0.011, 0), "#a02a18 r0.5", _needle)
	_knob = pivot(Vector3(0, 0, 0.022))
	piece("walls/thermostat_ring", Vector3.ZERO, _knob).name = "Rim"
	_station = station("Set the thermostat", "[A] [D]  Turn      [Esc]  Step away", Vector3(0.13, 0.13, 0.05), Vector3(0, 0, 0.02),
			Vector3(0, 0.01, 0.2), Vector3(0, 0, 0.02))
	_station.pressed.connect(_on_pressed)
	FloorManager.when_complete(_recall)
	var whole := yellow()
	if whole != null:
		whole.news.connect(func(what: StringName) -> void:
			if what == &"restored":
				_recall())


func _recall() -> void:
	_set_to = float(yellow().memory.get("heat", 72.0))
	_reads = _set_to


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right", true):
		turn(1.0)
	elif event.is_action_pressed(&"left", true):
		turn(-1.0)


func turn(by: float) -> void:
	var before := _set_to
	_set_to = clampf(_set_to + by, COLDEST, HOTTEST)
	if _set_to == before:
		return
	yellow().memory["heat"] = _set_to
	sound("yellow_tick", Vector3.ZERO, -16.0, 1.0 + (_set_to - 72.0) * 0.01)
	if (before - 72.0) * (_set_to - 72.0) <= 0.0 and _set_to != 72.0:
		sound("yellow_relay", Vector3(0, 1.0, 0), -14.0)


func _angle(heat: float) -> float:
	return SWEEP * (0.5 - (heat - COLDEST) / (HOTTEST - COLDEST))


func _process(delta: float) -> void:
	_knob.rotation.z = lerp_angle(_knob.rotation.z, _angle(_set_to), 1.0 - exp(-14.0 * delta))
	_reads = move_toward(_reads, _set_to, delta * 0.05)
	_needle.rotation.z = _angle(_reads)
