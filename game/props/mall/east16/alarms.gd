extends Prop
## Clock radios that show the time and can be set off. Snooze lasts 57 seconds.

const Stock := preload("res://game/props/mall/east16/stock.gd")
const SNOOZE := 57.0

@export var top := 0.9
@export var colors: Array = ["#ff4a3a", "#58ff9a", "#ffb040", "#58e0d8"]

var _digits: Array[Label3D] = []
var _bells: Array[AudioStreamPlayer3D] = []
var _handles: Array[Interactable] = []
var _waits: Array[float] = []
var _clock := 1.0


func _ready() -> void:
	for i: int in colors.size():
		var at := Vector3((i - (colors.size() - 1) / 2.0) * 0.31, top, 0)
		_digits.append(words("", 0.062, at + Vector3(0, 0.055, 0.0785), Color(String(colors[i])) * 1.6, "terminal"))
		_bells.append(loop("loop_mall_alarm", at, -10.0, 12.0))
		_bells[i].pitch_scale = [1.0, 0.84, 1.12, 0.94][i % 4]
		_waits.append(0.0)
		_handles.append(handle("Test the alarm", Vector3(0.24, 0.14, 0.18), at + Vector3(0, 0.06, 0), func(_player: Player) -> void: _press(i)))


func _press(i: int) -> void:
	sound("click", Vector3(0, top, 0), -10.0)
	if _bells[i].playing:
		_bells[i].stop()
		_waits[i] = SNOOZE
	elif _waits[i] > 0.0:
		_waits[i] = 0.0
		Captions.say(self, "Off. For good, it says.")
	else:
		_bells[i].play()
	_handles[i].prompt = "Snooze" if _bells[i].playing else "Turn it off properly" if _waits[i] > 0.0 else "Test the alarm"


func _process(delta: float) -> void:
	for i: int in _waits.size():
		if _waits[i] > 0.0:
			_waits[i] -= delta
			if _waits[i] <= 0.0:
				_bells[i].play()
				_handles[i].prompt = "Snooze"
	_clock += delta
	if _clock < 0.5 or not Stock.near(self, 12.0):
		return
	_clock = 0.0
	var now := Time.get_time_dict_from_system()
	var hour := int(now.hour) % 12
	for i: int in _digits.size():
		var dark := _bells[i].playing and int(now.second) % 2 == 0
		_digits[i].text = "" if dark else "%d:%02d" % [hour if hour > 0 else 12, int(now.minute)]
