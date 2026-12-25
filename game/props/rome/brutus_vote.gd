extends Prop
## A bronze balance in the orchard, where seven men settled three questions. The six vote
## with white pebbles, and so does the player. Then Brutus puts in one black pebble.

const BEAM := 1.42
const ARM := 0.24
const DROP := 0.26
const HEAVY := 0.3 # Radians, when one side has it.
const QUESTIONS: Array[Dictionary] = [
	{"ask": "swear", "yes": "Swear it", "no": "Swear nothing", "answer": "no_oath"},
	{"ask": "cicero", "yes": "Ask Cicero", "no": "Leave him out", "answer": "no_cicero"},
	{"ask": "antony", "yes": "Antony too", "no": "Let him live", "answer": "no_antony"},
]
const REMARKS: Array[String] = ["It is seven to one. Brutus has his way.", "It is seven to one again. Brutus has his way.", "It is seven to one. Brutus has his way, and Antony is to live."]
const WITH_HIM: Array[String] = ["You voted with Brutus. There will be no oath.", "You voted with Brutus. Cicero is left out.", "You voted with Brutus. Antony is to live."]

var station_: PropStation
var times := 0

var _beam: Node3D
var _pans: Array[Node3D] = []
var _voice: Voice
var _question := -1
var _is_waiting := false
var _turn := 0 # Counts sittings, so that an old one stops when the player leaves.
var _tween: Tween


func _ready() -> void:
	_beam = pivot(Vector3(0, BEAM, 0))
	tube([Vector3(-ARM, 0, 0), Vector3(-0.08, 0.018, 0), Vector3(0, 0.03, 0), Vector3(0.08, 0.018, 0), Vector3(ARM, 0, 0)], 0.008, "#7a5a30 r0.42 m0.85", _beam)
	ball(0.018, Vector3(0, 0.03, 0), "#b8923f r0.35 m0.9", _beam)
	for side: float in [-1.0, 1.0]:
		var pan := pivot(Vector3(side * ARM, BEAM, 0))
		for i: int in 3:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 3.0) * 0.095
			tube([Vector3.ZERO, way + Vector3.DOWN * DROP], 0.0015, "#5b4526 r0.5 m0.7", pan)
		lathe([Vector2(0, 0), Vector2(0.06, 0.004), Vector2(0.095, 0.022), Vector2(0.1, 0.03), Vector2(0.094, 0.028), Vector2(0.058, 0.009), Vector2(0, 0.006)], Vector3(0, -DROP - 0.02, 0), "#9a7436 r0.38 m0.85", pan)
		_pans.append(pan)
	station_ = station("Take a vote", "[1] [2]  Vote      [Esc]  Leave", Vector3(0.7, 0.75, 0.3), Vector3(0, 1.2, 0), Vector3(0, 1.5, 0.92), Vector3(0, 1.21, 0))
	station_.pressed.connect(_pressed)
	station_.began.connect(_start)
	station_.finished.connect(_stop)
	_voice = Voice.add_to(self, Vector3(0, 1.5, -0.6), -3.0)
	remember()


func capture() -> Dictionary:
	return {"times": times}


func restore(state: Dictionary) -> void:
	times = int(state.get("times", 0))


func _start() -> void:
	_turn += 1
	_question = -1
	_next()


func _stop() -> void:
	_turn += 1
	if _is_waiting: # Otherwise nothing is on offer.
		_is_waiting = false
		RomeBrutusModels.unask(self)
	_clear()
	_tip(0.0)


func _clear() -> void:
	for pan: Node3D in _pans:
		for stone: Node in pan.get_children():
			if stone.has_meta(&"pebble"):
				stone.queue_free()


func _next() -> void:
	_question += 1
	_clear()
	_tip(0.0)
	if _question >= QUESTIONS.size():
		_count_the_clock()
		return
	_voice.speak("rome_brutus/" + QUESTIONS[_question].ask)
	Captions.offer(self, [QUESTIONS[_question].yes, QUESTIONS[_question].no])
	_is_waiting = true


func _pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if not _is_waiting or picked < 0:
		return
	if _question >= QUESTIONS.size():
		if picked < 4:
			_counted(picked + 1)
	elif picked < 2:
		vote(picked)


## 0 is yes and 1 is no.
func vote(picked: int) -> void:
	_is_waiting = false
	Captions.offer(self, [])
	var turn := _turn
	_drop(picked, "#d8cfba r0.5")
	_tip(HEAVY * 0.25 * (1.0 if picked == 0 else -1.0))
	await _pause(0.6)
	for i: int in 6:
		if turn != _turn:
			return
		_drop(0, "#e4dfd2 r0.5")
		_tip(HEAVY * minf(1.0, 0.2 + i * 0.2))
		await _pause(0.2)
	await _pause(0.9)
	if turn != _turn:
		return
	_drop(1, "#1c1a1a r0.35") # One man's, against them all.
	_tip(-HEAVY)
	_voice.speak("rome_brutus/" + QUESTIONS[_question].answer)
	await _voice.said
	await _pause(0.3)
	if turn != _turn:
		return
	Captions.say(self, WITH_HIM[_question] if picked == 1 else REMARKS[_question], 3.2)
	await _pause(3.0)
	if turn == _turn:
		_next()


func _count_the_clock() -> void:
	var turn := _turn
	_voice.speak("rome_brutus/count")
	await _voice.said
	if turn != _turn:
		return
	var rome := Rome.of(self)
	if rome != null:
		rome.tell(&"brutus_strike")
	await _pause(6.5)
	if turn != _turn:
		return
	station_.say_hint("[1] to [4]  How many was that?      [Esc]  Leave")
	Captions.offer(self, ["One", "Two", "Three", "Four"])
	_is_waiting = true


func _counted(number: int) -> void:
	_is_waiting = false
	Captions.offer(self, [])
	times += 1
	Captions.say(self, "“The clock hath stricken three.” “’Tis time to part.”" if number == 3 else "It struck three. “’Tis time to part.”", 4.0)
	await _pause(3.6)
	Rome.play(self, "2.1")
	station_.leave()


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _drop(side: int, material: String) -> void:
	var pan := _pans[side]
	var stone := ball(0.017, Vector3.ZERO, material, pan)
	stone.set_meta(&"pebble", true)
	stone.scale = Vector3(1, 0.7, 0.85)
	var many := 0
	for other: Node in pan.get_children():
		many += int(other.has_meta(&"pebble"))
	var rest := Vector3.RIGHT.rotated(Vector3.UP, many * 2.4) * (0.012 + 0.018 * sqrt(many)) + Vector3(0, -DROP + 0.002, 0)
	stone.position = rest + Vector3.UP * 0.16
	create_tween().tween_property(stone, ^"position", rest, 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	sound("rome_brutus_pebble", pan.position + rest, -14.0, randf_range(0.92, 1.1) * (1.0 if material[1] != "1" else 0.6))


## Leans the balance: above 0, yes has it.
func _tip(to: float) -> void:
	if _tween != null:
		_tween.kill()
	if not is_inside_tree():
		return
	_tween = create_tween()
	_tween.tween_method(_lean, _beam.rotation.z, to, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _lean(angle: float) -> void:
	_beam.rotation.z = angle
	for i: int in 2:
		_pans[i].position = _beam.position + Vector3((-1.0 if i == 0 else 1.0) * ARM, 0, 0).rotated(Vector3.BACK, angle)
