class_name RestStopRadio
extends Node3D
## A car radio with a dial. Music, a man who takes calls, the road report, an
## organ, and one station that carries this parking lot a little late.

const LOW := 54.0
const HIGH := 160.0
const REACH := 3.2 # How far along the dial a station can be heard.
const LATE := 2.4
const STATIONS: Array[Dictionary] = [
	{"at": 61.0, "loop": "loop_reststop_steel"},
	{"at": 79.0, "talk": [["host_1", 6.0], ["host_2", 9.0], ["host_3", 7.5], ["host_4", 11.0], ["host_5", 5.0], ["host_6", 8.0], ["host_7", 12.0], ["host_8", 7.0], ["host_9", 10.0], ["host_10", 14.0]]},
	{"at": 97.0, "talk": [["road_1", 2.2], ["road_2", 2.2], ["road_3", 2.2], ["road_4", 2.2], ["road_5", 2.2], ["road_6", 2.2], ["road_7", 6.0]]},
	{"at": 118.0, "loop": "loop_reststop_organ"},
	{"at": 144.0, "relay": true},
]

var on := false
var dial := 88.0

var _static: AudioStreamPlayer3D
var _music: Array[AudioStreamPlayer3D] = []
var _voice: Voice
var _talking := -1 # Which station the voice belongs to.
var _step: Array[int] = [0, 0, 0, 0, 0]
var _wait := 0.0


func _ready() -> void:
	_static = _speaker("loop_reststop_static")
	for station: Dictionary in STATIONS:
		_music.append(_speaker(station.loop) if station.has("loop") else null)
	_voice = Voice.add_to(self, Vector3.ZERO, -4.0)
	_voice.earshot = 5.0
	_voice.said.connect(func(_line: String) -> void:
		if _talking >= 0:
			_wait = STATIONS[_talking].talk[_step[_talking]][1]
			_step[_talking] = (_step[_talking] + 1) % (STATIONS[_talking].talk as Array).size())
	var stop := RestStop.of(self)
	stop.heard.connect(_on_heard)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player.stepped.connect(_on_step) # Not a lambda: the player outlives this floor.


func _speaker(id: String) -> AudioStreamPlayer3D:
	Sounds.set_up()
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = Sounds.stream(id)
	speaker.bus = Sounds.ROOM_BUS
	speaker.unit_size = 2.0
	speaker.max_distance = 16.0
	add_child(speaker)
	return speaker


func switch(now: bool) -> void:
	on = now
	if on:
		for speaker: AudioStreamPlayer3D in _music:
			if speaker != null: # They were playing all along.
				speaker.play(fmod(Time.get_ticks_msec() / 1000.0, speaker.stream.get_length()))
		_static.play()
		_wait = 1.0
	else:
		for speaker: AudioStreamPlayer3D in _music:
			if speaker != null:
				speaker.stop()
		_static.stop()
		_hush()


## The station the dial is on, or -1.
func station() -> int:
	for i: int in STATIONS.size():
		if clearness(i) > 0.35:
			return i
	return -1


func clearness(which: int) -> float:
	return clampf(1.2 - absf(dial - float(STATIONS[which].at)) / REACH * 1.2, 0.0, 1.0)


func _hush() -> void:
	if _voice.is_speaking():
		_voice.quiet()
	_talking = -1


func _process(delta: float) -> void:
	if not on:
		return
	var best := 0.0
	for i: int in STATIONS.size():
		var clear := clearness(i)
		best = maxf(best, clear)
		if _music[i] != null:
			_music[i].volume_db = linear_to_db(maxf(clear * clear, 0.0001)) - 7.0
	_static.volume_db = linear_to_db(maxf(1.0 - best * 0.93, 0.001)) - 15.0
	var now := station()
	if now >= 0 and STATIONS[now].has("talk"):
		if _talking != now:
			_hush()
			_talking = now
			_wait = 0.8
		if not _voice.is_speaking():
			_wait -= delta
			if _wait <= 0.0:
				_voice.speak("reststop/" + String(STATIONS[now].talk[_step[now]][0]))
	elif _talking >= 0:
		_hush()


## The last station hears what the lot does.
func _on_heard(id: String, volume_db := 0.0) -> void:
	if not on or not bool(STATIONS[maxi(station(), 0)].get("relay", false)):
		return
	await get_tree().create_timer(LATE, false).timeout
	if on and bool(STATIONS[maxi(station(), 0)].get("relay", false)):
		Sounds.play(self, id, Vector3.ZERO, volume_db - 13.0, 0.96)


func _on_step(_speed: float) -> void:
	_on_heard("step_hard_%d" % (randi() % 7), -6.0)
