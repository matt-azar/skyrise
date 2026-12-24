class_name HotelLine
extends Node3D
## What is heard down a wire: says a list of things one after another, and can be
## cut off at any point. Telephones, the switchboard and the wire recorder use it.
##
## A step is a voice line ("hotel_phones/desk_1"), a caption in brackets, a pause
## in seconds, something to call, or {"answers": [{"you": id, "then": [...]}]}.

signal ran_out
## The player chose something to say, by the id of its voice line.
signal answered(id: String)

const WORDS := "res://data/hotel_phones.json"

static var _data: Dictionary = {}

var voice: Voice

var _steps: Array = []
var _wait := 0.0
var _answers: Array = []


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(WORDS)
	return _data


static func add_to(parent: Node3D, at := Vector3.ZERO) -> HotelLine:
	var line := HotelLine.new()
	line.name = "Line"
	line.position = at
	parent.add_child(line)
	return line


func _ready() -> void:
	set_process(not _steps.is_empty())
	voice = Voice.add_to(self, Vector3.ZERO, -6.0)
	voice.earshot = 3.5


## Says these things after whatever is still to come.
func run(steps: Array) -> void:
	_steps.append_array(steps)
	set_process(true)


## Stops at once and forgets the rest.
func cut() -> void:
	_steps.clear()
	_answers.clear()
	_wait = 0.0
	set_process(false)
	if is_inside_tree():
		voice.quiet()


func is_busy() -> bool:
	return is_processing()


func is_asking() -> bool:
	return not _answers.is_empty()


## Picks one of the answers on offer, counting from 0.
func answer(which: int) -> void:
	if which < 0 or which >= _answers.size():
		return
	var chosen: Dictionary = _answers[which]
	_answers = []
	Captions.offer(self, [])
	answered.emit(String(chosen.you))
	_steps = (chosen.then as Array) + _steps
	_wait = 0.4


func _process(delta: float) -> void:
	if voice.is_speaking() or is_asking():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if _steps.is_empty():
		set_process(false)
		ran_out.emit()
		return
	var step: Variant = _steps.pop_front()
	if step is Callable:
		(step as Callable).call()
	elif step is Dictionary:
		_answers = (step as Dictionary).answers
		Captions.offer(self, _answers.map(func(one: Dictionary) -> String: return Voice.text_of("hotel_phones/" + String(one.you))))
	elif step is String and String(step).begins_with("hotel_"):
		voice.speak(step)
		_wait = 0.25
	elif step is String:
		_wait = 2.0 + String(step).length() * 0.045
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		if player != null and player.global_position.distance_to(global_position) < voice.earshot:
			Captions.say(self, step, _wait + 0.3)
	else:
		_wait = float(step)
