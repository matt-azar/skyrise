class_name CasinoKenoCaller
extends Node3D
## Lena Quill's voice from a brass grille, put together from short recordings: "forty" and
## "two", or a horse's name and what it does. Recordings are in art/voices/casino_keno.

const FILE := "casino_keno/"
const OVERLAP := 0.26 # Seconds of quiet at the ends of a recording.

var earshot := 9.0

var _queue: Array[Dictionary] = [] # id, caption, first
var _speakers: Array[AudioStreamPlayer3D] = []
var _turn := 0
var _left := 0.0


func _init() -> void:
	name = "Caller"
	set_process(false)


func _ready() -> void:
	Sounds.set_up()
	for i: int in 2:
		var speaker := AudioStreamPlayer3D.new()
		speaker.bus = Sounds.ROOM_BUS
		speaker.unit_size = 5.0
		speaker.max_distance = 26.0
		add_child(speaker)
		_speakers.append(speaker)


static func number(value: int) -> Array[String]:
	if value < 20 or value % 10 == 0:
		return ["n%d" % value]
	return ["n%d" % (value / 10 * 10), "n%d" % (value % 10)]


## Says these recordings one after another as one sentence. `now` drops whatever was waiting.
func say(ids: Array[String], now := false, caption := "") -> void:
	if now:
		_queue.clear()
		_left = 0.0
	var words := caption
	if words.is_empty():
		for id: String in ids:
			words += (" " if not words.is_empty() else "") + Voice.text_of(FILE + id)
	for i: int in ids.size():
		_queue.append({"id": ids[i], "caption": words if i == 0 else ""})
	set_process(true)


func is_busy() -> bool:
	return not _queue.is_empty() or _left > 0.1


func hush() -> void:
	_queue.clear()
	_left = 0.0


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	if _queue.is_empty():
		set_process(false)
		return
	var next: Dictionary = _queue.pop_front()
	var path := Voice.RECORDINGS + FILE + String(next.id) + ".ogg"
	_left = 0.7
	if ResourceLoader.exists(path):
		_turn = 1 - _turn
		_speakers[_turn].stream = load(path) as AudioStream
		_speakers[_turn].play()
		_left = maxf(_speakers[_turn].stream.get_length() - OVERLAP, 0.2)
	if not String(next.caption).is_empty():
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		if player != null and player.global_position.distance_to(global_position) < earshot:
			Captions.say(self, next.caption, 1.4 + String(next.caption).length() * 0.05)
