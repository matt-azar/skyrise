extends Prop
## A cast iron radiator that ticks to itself. Good for cold hands. Its valve
## changes the air the climate desk measures.

const WARM: Array[String] = [
	"Warm all the way up to the elbows.",
	"It ticks twice, as if it had noticed.",
	"The iron is worn smooth where hands go.",
	"Somebody keeps this at just the right heat.",
]
const VALVE := Vector3(0.558, 0.13, 0.155)

var _garden: Garden
var _ticks: AudioStreamPlayer3D
var _knob: Node3D
var _valve: Interactable
var _said := 0


func _ready() -> void:
	_garden = Garden.of(self)
	GreenhouseClimate.of(self)
	_ticks = loop("loop_greenhouse_radiator", Vector3(0, 0.4, 0.2), -12.0, 7.0)
	_knob = pivot(VALVE)
	lathe([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.034, 0.008), Vector2(0.036, 0.02), Vector2(0.028, 0.03), Vector2(0, 0.032)], Vector3(0, 0.02, 0), GreenhouseParts.DARK_WOOD, _knob)
	for i: int in 6:
		var way := Vector2.from_angle(TAU * i / 6.0) * 0.033
		ball(0.008, Vector3(way.x, 0.035, way.y), GreenhouseParts.DARK_WOOD, _knob)
	GreenhouseParts.join(_knob, "radiator knob").gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	handle("Warm your hands", Vector3(0.92, 0.36, 0.36), Vector3(0, 0.62, 0.17), func(_player: Player) -> void:
		if not _is_on():
			Captions.say(self, "Stone cold.")
			return
		sound("greenhouse_drop", Vector3(0, 0.5, 0.2), -30.0, 0.5)
		Captions.say(self, WARM[_said % WARM.size()])
		_said += 1)
	_valve = handle("", Vector3(0.16, 0.2, 0.2), VALVE + Vector3(0, 0.03, 0.02), func(_player: Player) -> void:
		_garden.put(&"radiator", not _is_on())
		sound("greenhouse_valve", VALVE, -14.0, 1.5)
		create_tween().tween_property(_knob, ^"rotation:y", _knob.rotation.y + (2.6 if _is_on() else -2.6), 0.7))
	_garden.changed.connect(func(key: StringName) -> void:
		if key == &"radiator":
			_describe())
	_describe()


func _is_on() -> bool:
	return bool(_garden.value(&"radiator", true))


func _describe() -> void:
	_valve.prompt = "Turn off the heat" if _is_on() else "Turn on the heat"
	if _is_on():
		_ticks.play(randf_range(0.0, 8.0))
	else:
		_ticks.stop()
