class_name HauntedBreathingStack
extends HauntedSleep
## A stack of folded sheets on a shelf, asleep. A hand laid on it wakes it, and
## it holds its breath until left alone.

const LINES: Array[String] = ["Warm. It has stopped breathing, the way children pretend to be asleep.", "It is holding its breath. You can feel it wanting to laugh.", "You take your hand away. After a moment, so does it."]

var is_awake := false

var _pile: Node3D
var _breath: AudioStreamPlayer3D
var _wait := 0.0
var _touches := 0


func _ready() -> void:
	_pile = pivot(Vector3.ZERO)
	for i: int in 7:
		var one := rounded(Vector3(0.44, 0.034, 0.33), 0.014, Vector3(0.006 * sin(i * 2.1), 0.018 + 0.035 * i, 0.005 * cos(i * 3.0)), LINEN if i % 3 else "#beb49e r0.95", _pile)
		one.rotation.y = 0.02 * sin(i * 4.0)
	fuse(_pile)
	_breath = loop("loop_haunted_sleep_breath", Vector3(0, 0.15, 0.1), -8.0, 5.0)
	FloorManager.when_complete(_breath.play)
	handle("Lay a hand on the sheets", Vector3(0.46, 0.3, 0.38), Vector3(0, 0.14, 0), func(_player: Player) -> void:
		is_awake = true
		_wait = 9.0
		_breath.stream_paused = true
		_pile.scale = Vector3.ONE
		sound("hotel_sheet", Vector3(0, 0.2, 0), -22.0, 1.3)
		say_next(LINES, _touches)
		_touches += 1)
	tend(7.0)


func _process(delta: float) -> void:
	if is_awake:
		if not is_close(1.8):
			_wait -= delta
		if _wait <= 0.0:
			is_awake = false
			_breath.stream_paused = false
		return
	var t := _breath.get_playback_position()
	var chest := smoothstep(0.0, 1.7, t) - smoothstep(2.1, 4.3, t)
	_pile.scale = Vector3(1.0 + 0.012 * chest, 1.0 + 0.1 * chest, 1.0 + 0.02 * chest)
