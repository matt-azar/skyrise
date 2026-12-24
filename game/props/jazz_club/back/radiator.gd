extends LullBackProp
## The band room's radiator. It knocks, more or less in time.

const LINES: Array[String] = ["Hot enough to dry socks on. Somebody has.", "It knocks back, twice, in four.", "Warm right through your coat."]

@export var on := true

var _ticks: AudioStreamPlayer3D
var _knob: Node3D
var _valve: Interactable
var _said := 0


func _ready() -> void:
	remember()
	_ticks = loop("loop_greenhouse_radiator", Vector3(0, 0.4, 0.1), -13.0, 7.0)
	_knob = pivot(Vector3(0.6, 0.2, 0.0))
	lathe([Vector2(0, 0), Vector2(0.03, 0.0), Vector2(0.036, 0.012), Vector2(0.03, 0.026), Vector2(0, 0.028)], Vector3.ZERO, "#4a2f1c r0.4", _knob)
	box(Vector3(0.05, 0.006, 0.01), Vector3(0, 0.026, 0), "#b8924e r0.32 m0.9", _knob)
	handle("Warm your hands", Vector3(1.05, 0.4, 0.34), Vector3(-0.03, 0.55, 0.06), func(_player: Player) -> void:
		if not on:
			say("Stone cold. The room notices.")
			return
		say(LINES[_said % LINES.size()])
		_said += 1
		for i: int in 2:
			sound("jazz_back_pipe", Vector3(0.4, 0.2, 0), -12.0, 1.0 + 0.05 * i)
			await after(0.43))
	_valve = handle("", Vector3(0.14, 0.18, 0.2), Vector3(0.6, 0.23, 0.02), func(_player: Player) -> void:
		on = not on
		sound("greenhouse_valve", _knob.position, -12.0, 1.3)
		create_tween().tween_property(_knob, "rotation:y", _knob.rotation.y + (3.0 if on else -3.0), 0.6)
		_show())
	_show()


func _show() -> void:
	_valve.prompt = "Turn off the heat" if on else "Turn on the heat"
	if on and not _ticks.playing:
		_ticks.play(randf_range(0.0, 8.0))
	elif not on:
		_ticks.stop()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()
