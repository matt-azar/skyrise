extends Prop

const BEAT := 1.0 # Exactly the clock's.

var running := false

var _arm: Node3D
var _clock := 0.0
var _side := 1
var _handle: Interactable


func _ready() -> void:
	remember()
	set_process(false)
	_arm = pivot(Vector3(0, 0.05, 0.052))
	box(Vector3(0.004, 0.16, 0.002), Vector3(0, 0.08, 0), SchoolKit.CHROME, _arm)
	box(Vector3(0.02, 0.018, 0.006), Vector3(0, 0.11, 0), "#b08a3c r0.3 m1", _arm)
	_handle = handle("Start the metronome", Vector3(0.14, 0.24, 0.14), Vector3(0, 0.12, 0), func(_player: Player) -> void: run(not running))


func capture() -> Variant:
	return running


func restore(state: Variant) -> void:
	run(state)


func run(on: bool) -> void:
	running = on
	set_process(on)
	_handle.prompt = "Stop the metronome" if on else "Start the metronome"
	if not on:
		create_tween().tween_property(_arm, "rotation:z", 0.0, 0.3)


func _process(delta: float) -> void:
	_clock += delta
	_arm.rotation.z = sin(_clock / BEAT * PI) * 0.42
	var side := 1 if fmod(_clock / BEAT, 2.0) < 1.0 else -1
	if side != _side:
		_side = side
		sound("school_tick" if side > 0 else "school_tock", Vector3(0, 0.1, 0), -9.0)
