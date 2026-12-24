extends Node3D
## The works of a boombox: a radio between 88 and 108, and a tape deck. It
## carries on wherever it is put, and is quiet when switched off.

enum Mode { OFF, RADIO, TAPE }

## [frequency, kind, what]. Voices go round their lines.
const STATIONS: Array[Array] = [
	[89.1, "voice", ["radio_weather_1", "radio_weather_2", "radio_weather_3"]],
	[92.3, "music", ["gino", "door"]],
	[95.7, "music", ["mezz", "toll"]],
	[98.9, "voice", ["radio_traffic_1", "radio_traffic_2", "radio_traffic_3"]],
	[102.5, "music", ["five"]],
	[106.3, "voice", ["radio_list_1", "radio_list_2", "radio_list_3", "radio_list_4"]],
]
const SONG := 26.0 # Seconds before the next one.

var mode := Mode.OFF
var frequency := 90.4
var tape: Array = []
var tape_name := ""

var _music: AudioStreamPlayer3D
var _static: AudioStreamPlayer3D
var _voice: Voice
var _playing := ""
var _place := 0.0
var _count := 0
var _gap := 0.0


func _ready() -> void:
	if _music != null:
		return
	Sounds.set_up()
	_music = _speaker(-9.0)
	_static = _speaker(-22.0)
	_static.stream = Sounds.stream("loop_mall_static")
	_voice = Voice.add_to(self, Vector3.ZERO, -3.0)
	_voice.earshot = 6.0
	_voice.said.connect(func(_id: String) -> void: _gap = 2.0)


func switch_to(new_mode: Mode) -> void:
	mode = new_mode
	_playing = ""
	_place = 0.0
	_gap = 0.0
	if mode == Mode.TAPE and tape.is_empty():
		mode = Mode.OFF
	if mode != Mode.RADIO:
		_voice.quiet()


func tune(by: float) -> void:
	frequency = clampf(frequency + by, 88.0, 108.0)


## The nearest station, and how clearly it comes in, from 0 to 1.
func station_now() -> int:
	for i: int in STATIONS.size():
		if absf(frequency - float(STATIONS[i][0])) < 0.75:
			return i
	return -1


func clarity() -> float:
	var which := station_now()
	return 0.0 if which < 0 else 1.0 - smoothstep(0.15, 0.75, absf(frequency - float(STATIONS[which][0])))


func title() -> String:
	match mode:
		Mode.RADIO:
			return "%.1f FM" % frequency
		Mode.TAPE:
			return "TAPE"
	return "OFF"


func _process(delta: float) -> void:
	var which := station_now() if mode == Mode.RADIO else -1
	var want := ""
	_static.volume_db = linear_to_db(maxf(1.0 - clarity(), 0.03)) - 16.0
	_keep(_static, mode == Mode.RADIO)
	if mode == Mode.TAPE:
		want = String(tape[_count % tape.size()])
		_music.volume_db = -9.0
	elif which >= 0:
		_music.volume_db = linear_to_db(maxf(clarity(), 0.01)) - 9.0
		_voice.volume_db = linear_to_db(maxf(clarity(), 0.01)) - 1.0
		if STATIONS[which][1] == "music":
			want = String(STATIONS[which][2][_count % (STATIONS[which][2] as Array).size()])
		elif not _voice.is_speaking():
			_gap -= delta
			if _gap <= 0.0:
				_voice.speak("mall_west16/" + String(STATIONS[which][2][_count % (STATIONS[which][2] as Array).size()]))
				_count += 1
	if (which < 0 or STATIONS[which][1] != "voice") and _voice.is_speaking():
		_voice.quiet()
	if want != _playing:
		_playing = want
		_place = 0.0
		_music.stop()
		if not want.is_empty():
			_music.stream = Sounds.stream("loop_mall_rec_" + want)
	_keep(_music, not want.is_empty())
	if _music.playing:
		_place += delta
		if _place > SONG:
			_count += 1
			_playing = " " # Whatever comes next.


## Moving the box to other hands stops its speakers, so start them again.
func _keep(speaker: AudioStreamPlayer3D, on: bool) -> void:
	if on and not speaker.playing:
		speaker.play(fmod(_place, speaker.stream.get_length()) if speaker == _music else 0.0)
	elif not on and speaker.playing:
		speaker.stop()


func _speaker(volume: float) -> AudioStreamPlayer3D:
	var made := AudioStreamPlayer3D.new()
	made.bus = Sounds.ROOM_BUS
	made.volume_db = volume
	made.unit_size = 4.0
	made.max_distance = 22.0
	add_child(made)
	return made
