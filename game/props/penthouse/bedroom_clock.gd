extends PenthouseRoom
## An alarm clock that stopped at 9:40. Wound up, it runs for a little while,
## rings, and goes back to 9:40.

const STOPPED := 580.0 # Minutes past midnight.
const RUNS := 9.0
const RINGS := 7.0

var _minutes: Node3D
var _hours: Node3D
var _seconds: Node3D
var _hammer: Node3D
var _tick: AudioStreamPlayer3D
var _bell: AudioStreamPlayer3D
var _handle: Interactable
var _winds := 0
var _left := 0.0
var _ringing := false


func _ready() -> void:
	dial("clock.jpg", 0.0495, Vector3(0, 0.076, 0.0285), 0.1)
	_hours = _hand(0.024, 0.0045, 0.03)
	_minutes = _hand(0.036, 0.003, 0.0312)
	_seconds = _hand(0.038, 0.0012, 0.0324, "pent_rust")
	_hammer = pivot(Vector3(0, 0.128, 0))
	cylinder(0.0025, 0.03, Vector3(0, 0.012, 0), "pent_brass", _hammer)
	ball(0.007, Vector3(0, 0.029, 0), "pent_brass", _hammer)
	_tick = loop("loop_" + S + "clock_tick", Vector3(0, 0.08, 0), -14.0, 8.0)
	_bell = loop("loop_" + S + "alarm", Vector3(0, 0.12, 0), -10.0, 22.0)
	_handle = handle("Wind the clock", Vector3(0.14, 0.17, 0.1), Vector3(0, 0.085, 0), _use)
	set_process(false)
	_show(STOPPED, 0.0)


func _hand(length: float, wide: float, z: float, material := "#1a1c1e r0.4") -> Node3D:
	var hand := pivot(Vector3(0, 0.076, z))
	box(Vector3(wide, length * 1.2, 0.0008), Vector3(0, length * 0.4, 0), material, hand)
	return hand


func _show(minutes: float, seconds: float) -> void:
	_hours.rotation.z = -TAU * minutes / 720.0
	_minutes.rotation.z = -TAU * minutes / 60.0
	_seconds.rotation.z = -TAU * seconds / 60.0


func _use(_player: Player) -> void:
	if _ringing:
		_stop("")
		return
	sound(S + "clock_wind", Vector3(0, 0.08, 0), -10.0, 1.0 + _winds * 0.08)
	_winds += 1
	if _left <= 0.0:
		_left = RUNS
		_tick.play()
		set_process(true)
		Captions.say(self, "It ticks. The hands seem willing.")
	elif _winds > 4:
		Captions.say(self, "Tight as it goes.")


func _process(delta: float) -> void:
	_left -= delta
	if not _ringing:
		var done := RUNS - _left
		_show(STOPPED + done / RUNS, done * 60.0 / RUNS) # Almost 9:41.
		if _left <= 0.0:
			_ringing = true
			_left = RINGS
			_tick.stop()
			_bell.play()
			_show(STOPPED, 0.0)
			_handle.prompt = "Stop the alarm"
		return
	_hammer.rotation.z = sin(_left * 95.0) * 0.45
	if _left <= 0.0:
		_stop("It rings until it is sure, then stops at 9:40.")


func _stop(words: String) -> void:
	_ringing = false
	_left = 0.0
	_winds = 0
	_bell.stop()
	_tick.stop()
	_hammer.rotation.z = 0.0
	_show(STOPPED, 0.0)
	_handle.prompt = "Wind the clock"
	set_process(false)
	sound("click", Vector3(0, 0.1, 0), -14.0)
	Captions.say(self, "9:40. That was a minute, and now it isn't." if words.is_empty() else words)
	fact("bedroom_clock")
