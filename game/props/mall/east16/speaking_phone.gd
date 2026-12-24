extends Prop
## A telephone that is always connected to the speaking clock.

const LINES := "mall_east16/"
const ENDINGS: Array[String] = ["time_late", "time_you", "time_other"]

var lifted := false

var _receiver: Node3D
var _rest: Transform3D
var _voice: AudioStreamPlayer3D
var _calls := 0
var _handle: Interactable


func _ready() -> void:
	_receiver = pivot(Vector3(0, 0.12, 0))
	_rest = _receiver.transform
	tube([Vector3(-0.085, -0.012, 0), Vector3(-0.07, 0.018, 0), Vector3(0.07, 0.018, 0), Vector3(0.085, -0.012, 0)], 0.014, "#d86c9c r0.3", _receiver)
	for side: float in [-1.0, 1.0]:
		cylinder(0.027, 0.022, Vector3(side * 0.086, -0.022, 0), "#d86c9c r0.3", _receiver)
	_voice = AudioStreamPlayer3D.new()
	_voice.bus = Sounds.ROOM_BUS
	_voice.unit_size = 3.0
	_voice.volume_db = -2.0
	_voice.position = Vector3(0, 0.3, 0.1)
	add_child(_voice)
	_handle = handle("Call the speaking clock", Vector3(0.26, 0.2, 0.24), Vector3(0, 0.09, 0), func(_player: Player) -> void: _lift(not lifted))


func _lift(up: bool) -> void:
	lifted = up
	_calls += 1
	_handle.prompt = "Hang up" if up else "Call the speaking clock"
	sound("mall_receiver", Vector3(0, 0.1, 0), -6.0)
	var to := Transform3D(Basis.from_euler(Vector3(0.3, 0.5, 0.9)), Vector3(0.06, 0.34, 0.12)) if up else _rest
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_receiver, "transform", to, 0.3)
	if up:
		_speak(_calls)
	else:
		_voice.stop()


func _speak(call_number: int) -> void:
	var now := Time.get_time_dict_from_system()
	await get_tree().create_timer(0.6, false).timeout
	var hour := int(now.hour) % 12
	var ending := ENDINGS[(call_number / 2) % ENDINGS.size()]
	if call_number == _calls and lifted:
		Captions.say(self, "%s %s %s." % [Voice.text_of(LINES + "time_tone"), Voice.text_of(LINES + "time_h%d" % hour), Voice.text_of(LINES + "time_m%d" % int(now.minute))], 5.0)
	for line: String in ["time_tone", "time_h%d" % hour, "time_m%d" % int(now.minute), "beep", ending]:
		if call_number != _calls or not lifted:
			return
		if line == "beep":
			_voice.stream = Sounds.stream("mall_blip")
		else:
			var path := Voice.RECORDINGS + LINES + line + ".ogg"
			if not ResourceLoader.exists(path):
				continue
			_voice.stream = load(path) as AudioStream
		if line == ending:
			await get_tree().create_timer(0.7, false).timeout
			if call_number != _calls or not lifted:
				return
			Captions.say(self, Voice.text_of(LINES + line))
		_voice.play()
		await _voice.finished
	if call_number == _calls and lifted:
		_lift(false)
