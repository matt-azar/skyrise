class_name Voice
extends AudioStreamPlayer3D
## Speaks the lines in data/voices/<file>.json and shows them as subtitles.
## The recordings in art/voices are made by tools/audio/voices.py. A line whose
## recording is missing still shows its words.

signal said(id: String)

const LINES := "res://data/voices/"
const RECORDINGS := "res://art/voices/"

static var _files: Dictionary[String, Dictionary] = {}

var line := ""
## How near the player must be to get subtitles.
var earshot := 9.0

var _left := 0.0


static func text_of(id: String) -> String:
	return String(_line(id).get("text", ""))


static func _line(id: String) -> Dictionary:
	var file := id.get_slice("/", 0)
	if not _files.has(file):
		_files[file] = Building.read_json(LINES + file + ".json")
	return (_files[file].get("lines", {}) as Dictionary).get(id.get_slice("/", 1), {})


static func add_to(parent: Node3D, at := Vector3.ZERO, volume_db := 0.0) -> Voice:
	var voice := Voice.new()
	voice.name = "Voice"
	voice.position = at
	voice.volume_db = volume_db
	voice.unit_size = 4.0
	voice.max_distance = 30.0
	parent.add_child(voice)
	return voice


func speak(id: String) -> void:
	var words := text_of(id)
	if words.is_empty():
		push_error("No voice line called " + id)
		return
	Sounds.set_up()
	bus = Sounds.ROOM_BUS
	line = id
	stop()
	_left = 1.2 + words.length() * 0.06
	var path := RECORDINGS + id + ".ogg"
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
		_left = stream.get_length() + 0.3
		play()
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null and player.global_position.distance_to(global_position) < earshot:
		Captions.say(self, words, _left + 0.6)


func is_speaking() -> bool:
	return not line.is_empty()


func quiet() -> void:
	stop()
	line = ""
	_left = 0.0
	Captions.hush(self)


func _process(delta: float) -> void:
	if line.is_empty():
		return
	_left -= delta
	if _left <= 0.0:
		var finished_line := line
		line = ""
		said.emit(finished_line)
