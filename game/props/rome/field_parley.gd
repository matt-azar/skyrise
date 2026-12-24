class_name RomeFieldParley
extends Prop
## "Words before blows." Act 5, scene 1: two standards face to face, and one line for each.
## The answer the play gives drives the other side's standard back a pace. Any other
## costs a pace of your own. Three paces are enough. Caesar's side stands to the east.

const PACE := 0.62
const PACES := 3
const APART := 1.25 # From the middle to a standard at rest.
const SAYS := "rome_field_parley/"
## For each side: what the other side says, then the answer, and two that are not.
const ROUNDS: Array[Array] = [
	[ # Speaking for Brutus and Cassius
		["love_words", "good_words", "posture", "thank_yourself"],
		["bad_strokes", "posture", "soundless", "canst_not_die"],
		["stingless", "soundless", "school_boy", "good_words"],
		["flatterers", "thank_yourself", "noblest_strain", "hybla"],
		["goes_up", "canst_not_die", "words_before", "soundless"],
		["so_i_hope", "noblest_strain", "good_words", "thank_yourself"],
	],
	[ # Speaking for Antony and Octavius
		["words_before", "love_words", "stingless", "old_cassius"],
		["good_words", "bad_strokes", "so_i_hope", "the_cause"],
		["hybla", "stingless", "love_words", "goes_up"],
		["thank_yourself", "the_cause", "stingless", "bad_strokes"],
		["canst_not_die", "so_i_hope", "old_cassius", "love_words"],
		["school_boy", "old_cassius", "stingless", "the_cause"],
	],
]
const WRY: Array[String] = ["A cough, somewhere among the horses.", "Your own side looks at its sandals.", "It would have been a fine answer to something else.", "The bees could have done better."]

var post: PropStation
var side := -1 # Whose words the player speaks. Asked first.
var ahead := 0 # Paces won, or lost if below 0.
var won: Array[bool] = [false, false]

var _round := 0
var _order: Array[int] = []
var _answers: Array = [] # The three lines on offer, in the order shown.
var _poles: Array[Node3D] = []
var _voice: Voice
var _steps: Array[Callable] = []
var _wait := 0.0


func _ready() -> void:
	post = station("Speak before blows", "1, 2, 3: answer     Esc: leave", Vector3(0.7, 0.9, 0.5), Vector3(0, 0.6, 2.1), Vector3(0, 1.62, 3.1), Vector3(0, 1.5, 0))
	post.began.connect(_begin)
	post.finished.connect(_leave)
	post.pressed.connect(_on_pressed)
	for i: int in 2:
		var pole := RomeField.standard(self, self, i, 2.95, 0.8, 0.08)
		_poles.append(pole)
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0.8))
	_stand(0.0)
	remember()
	set_process(false)


func capture() -> Dictionary:
	return {"ahead": ahead, "won": won, "side": side}


func restore(state: Dictionary) -> void:
	ahead = clampi(int(state.get("ahead", 0)), -PACES, PACES)
	side = clampi(int(state.get("side", -1)), -1, 1)
	var had: Array = state.get("won", [])
	for i: int in mini(had.size(), 2):
		won[i] = bool(had[i])
	_stand(0.0)


## Moves both standards to where the argument has them.
func _stand(seconds: float) -> void:
	var push := 0.0 if side < 0 else ahead * PACE * (1.0 if side == 0 else -1.0)
	for i: int in 2:
		var to := (1.0 if i == 1 else -1.0) * APART + push
		if seconds <= 0.0:
			_poles[i].position.x = to
			continue
		var tween := create_tween().set_parallel()
		tween.tween_property(_poles[i], "position:x", to, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(_poles[i], "rotation:z", signf(_poles[i].position.x - to) * 0.1, seconds * 0.3)
		tween.chain().tween_property(_poles[i], "rotation:z", 0.0, seconds * 0.7)


func _begin() -> void:
	side = -1
	ahead = 0
	_round = 0
	_answers.clear()
	_stand(0.5)
	Captions.say(self, "Whose words?", 6.0)
	Captions.offer(self, ["Brutus and Cassius", "Antony and Octavius"])
	set_process(true)


func _leave() -> void:
	_steps.clear()
	_answers.clear()
	_wait = 0.0
	RomeField.ask_no_more(self)
	set_process(false)


func _process(delta: float) -> void:
	_wait -= delta
	while _wait <= 0.0 and not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		_wait = step.call()


func _on_pressed(event: InputEvent) -> void:
	var which := Captions.picked(event)
	if which < 0:
		if event.is_action_pressed(&"fire") and _steps.is_empty() and side >= 0 and _answers.is_empty():
			_begin()
		return
	if side < 0:
		if which < 2:
			_take_side(which)
	elif which < _answers.size():
		_reply(which)


func _take_side(which: int) -> void:
	side = which
	Captions.hush(self)
	_order.assign(range(ROUNDS[side].size()))
	sound("rome_field_drum_one", Vector3.ZERO, -8.0)
	_steps.append(_challenge)


## The other side says something, and three answers are offered.
func _challenge() -> float:
	var words_now: Array = ROUNDS[side][_order[_round % _order.size()]]
	_voice.speak(SAYS + words_now[0])
	_answers = words_now.slice(1)
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	for i: int in range(_answers.size() - 1, 0, -1):
		var j := dice.randi_range(0, i)
		var was: Variant = _answers[i]
		_answers[i] = _answers[j]
		_answers[j] = was
	Captions.offer(self, _answers.map(func(id: String) -> String: return Voice.text_of(SAYS + id).replace("\n", " ")))
	return 0.0


## The number, counting from 0, of the answer the play gives. For tests.
func right_answer() -> int:
	return _answers.find(ROUNDS[side][_order[_round % _order.size()]][1])


func _reply(which: int) -> void:
	var good := which == right_answer()
	_voice.speak(SAYS + _answers[which])
	_answers.clear()
	Captions.offer(self, [])
	_round += 1
	_steps.append(func() -> float: return clampf(Voice.text_of(_voice.line).length() * 0.055, 1.0, 5.5))
	_steps.append(func() -> float:
		ahead += 1 if good else -1
		sound("rome_field_banner", Vector3((1.0 if side == 0 else -1.0) * APART, 1, 0), -4.0)
		_stand(0.6)
		if not good:
			Captions.say(self, WRY[_round % WRY.size()], 2.6)
		return 1.0 if good else 2.4)
	_steps.append(func() -> float:
		if absi(ahead) >= PACES or _round >= 10:
			_end()
		else:
			_challenge()
		return 0.0)


func _end() -> void:
	var good := ahead > 0
	won[side] = won[side] or good
	var ours := "blow_wind" if side == 0 else "stomachs"
	var theirs := "stomachs" if side == 0 else "blow_wind"
	_voice.speak(SAYS + (ours if good else theirs))
	sound("rome_field_horn" if good else "rome_field_horn_low", Vector3.UP, -6.0)
	post.say_hint(("They give ground. " if good else "Your standard has backed into your own drums. ") + "E: again     Esc: leave")
	Rome.play(self, "5.1")
