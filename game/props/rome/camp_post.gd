class_name RomeCampPost
extends Prop
## One of the four posts of the watch: a lamp on a pole. It lights when it hears the word.

const ASK_SECONDS := 14.0

@export var number := 1

var lit := false

var _lamp: Node3D
var _dark: Node3D
var _light: OmniLight3D
var _handle: Interactable
var _voice: Voice
var _answers: Array[String] = []
var _left := 0.0


func _ready() -> void:
	add_to_group(&"rome_camp_post")
	_lamp = RomeCampWatch.lantern(self)
	_lamp.position = Vector3(0, 1.63, 0.28)
	_dark = pivot(Vector3(0, 1.63, 0.28))
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.062, 0.012), Vector2(0.046, 0.014), Vector2(0.046, 0.158), Vector2(0.066, 0.16), Vector2(0.05, 0.19), Vector2(0.015, 0.21), Vector2(0, 0.212)], Vector3.ZERO, "#191613 r0.6", _dark)
	tube([Vector3(-0.045, 0.18, 0), Vector3(0, 0.27, 0), Vector3(0.045, 0.18, 0)], 0.004, RomeCampKit.IRON, _dark)
	_light = lamp(Vector3(0, 1.7, 0.36), Color("ffb066"), 0.6, 3.6)
	_voice = Voice.add_to(self, Vector3(0, 1.5, -0.4))
	_handle = handle("Give the word", Vector3(0.4, 0.75, 0.5), Vector3(0, 1.52, 0.2), _challenge)
	set_process(false)
	set_process_unhandled_input(false)
	remember()
	_show(false)


func _watch() -> RomeCampWatch:
	return get_tree().get_first_node_in_group(&"rome_camp_watch") as RomeCampWatch


func _challenge(_player: Player) -> void:
	var watch := _watch()
	if lit:
		Captions.say(self, "The post has the word, and is keeping it warm.")
	elif watch == null or watch.word.is_empty():
		Captions.say(self, "No word has been given out tonight. The board is by the west gate.")
	elif not Hands.has(self, String(RomeCampWatch.LANTERN)):
		Captions.say(self, "A post won't talk to somebody without a light. The lantern is by the west gate.")
	else:
		_voice.speak("rome_camp_guard/word_%d" % (1 if number % 2 == 1 else 2))
		_answers = [watch.word]
		var others := RomeCampWatch.WORDS.duplicate()
		others.erase(watch.word)
		others.shuffle()
		_answers.append_array(others.slice(0, 2))
		_answers.shuffle()
		Captions.offer(self, _answers)
		_left = ASK_SECONDS
		set_process(true)
		set_process_unhandled_input(true)


func _unhandled_input(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked < 0 or picked >= _answers.size():
		return
	get_viewport().set_input_as_handled()
	var said := _answers[picked]
	_stop_asking()
	var watch := _watch()
	if watch != null and said == watch.word:
		_show(true)
		sound("rome_light", Vector3(0, 1.7, 0.3), -4.0)
		var have := watch.report(number)
		Captions.say(self, "“%s.” Pass. %s" % [said, "Three posts to go." if have == 1 else "Two to go." if have == 2 else "One to go." if have == 3 else "That is all of them."])
	else:
		_voice.speak("rome_camp_guard/stand_%d" % (1 + number % 3))
		await get_tree().create_timer(1.5, false).timeout
		Captions.say(self, "Not the word. The dark will hear it again when you are ready.")


func _process(delta: float) -> void:
	_left -= delta
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if _left <= 0.0 or player == null or player.global_position.distance_to(global_position) > 4.0:
		_stop_asking()


func _stop_asking() -> void:
	Captions.offer(self, [])
	set_process(false)
	set_process_unhandled_input(false)


func put_out() -> void:
	_show(false)


func _show(now: bool) -> void:
	lit = now
	_lamp.visible = now
	_dark.visible = not now
	_light.visible = now


func capture() -> Dictionary:
	return {"lit": lit}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("lit", false)))
