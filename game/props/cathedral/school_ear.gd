class_name CathedralSchoolEar
extends Prop
## One of two bronze shells in the wall of the north passage, 25 m apart. What is
## whispered into one runs along the vault to the other, and sometimes something
## comes back.

const PAIR := &"cathedral_school_ears"
const TAKES := 4.0 ## Seconds for an answer to come.
const NEAR := 2.6
const PATIENCE := 12.0

@export var east := false

## An answer that has come back but was not heard, and words that came from the other end.
var answer := ""
var arrived := ""

var _voice: Voice
var _asking := 0.0
var _heard := 0
var _hush: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(PAIR)
	_voice = Voice.add_to(self, Vector3(0, 1.5, 0.2), -2.0)
	_hush = loop("loop_cathedral_school_hush", Vector3(0, 1.5, 0.05), -14.0, 4.0)
	_hush.autoplay = true
	_hush.play()
	handle("Whisper", Vector3(0.44, 0.5, 0.1), Vector3(0, 1.62, 0.05), func(_player: Player) -> void: _ask())
	handle("Listen", Vector3(0.6, 0.62, 0.08), Vector3(0, 1.05, 0.04), func(_player: Player) -> void: listen())
	set_process(false)
	set_process_unhandled_input(false)


func other() -> CathedralSchoolEar:
	for ear: Node in get_tree().get_nodes_in_group(PAIR):
		if ear != self:
			return ear as CathedralSchoolEar
	return null


func _is_near() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	return player != null and player.global_position.distance_to(to_global(Vector3(0, 0, 0.6))) < NEAR


func _ask() -> void:
	Captions.offer(self, (CathedralSchoolKit.words().whispers as Array).map(func(whisper: Dictionary) -> String: return whisper.say))
	_asking = PATIENCE
	set_process(true)
	set_process_unhandled_input(true)


func _stop_asking() -> void:
	Captions.offer(self, [])
	set_process(false)
	set_process_unhandled_input(false)


func _process(delta: float) -> void:
	_asking -= delta
	if _asking <= 0.0 or not _is_near():
		_stop_asking()


func _unhandled_input(event: InputEvent) -> void:
	var which := Captions.picked(event)
	if which >= 0 and which < (CathedralSchoolKit.words().whispers as Array).size():
		get_viewport().set_input_as_handled()
		_stop_asking()
		whisper(which)


func whisper(which: int) -> void:
	var said: Dictionary = (CathedralSchoolKit.words().whispers as Array)[which]
	sound("cathedral_school_sip", Vector3(0, 1.5, 0.2), -12.0, 0.6)
	Captions.say(self, "It runs away along the wall.", TAKES - 0.5)
	var far := other()
	if far != null:
		far.arrived = said.arrives
	answer = said.answer
	await get_tree().create_timer(TAKES, false).timeout
	if is_inside_tree() and answer == said.answer and _is_near():
		listen()


func listen() -> void:
	if not arrived.is_empty():
		Captions.say(self, arrived, 5.0)
		sound("cathedral_school_sip", Vector3(0, 1.5, 0.2), -16.0, 0.5)
		arrived = ""
		return
	var idle: Array = CathedralSchoolKit.words().idle
	var line := answer if not answer.is_empty() else String(idle[(_heard + int(east)) % idle.size()])
	if answer.is_empty():
		_heard += 1
	answer = ""
	_voice.speak("cathedral_school/" + line)
