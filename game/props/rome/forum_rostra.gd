class_name RomeForumRostra
extends Prop
## The rostra. From the pulpit the player gives the funeral speech as Brutus or as Antony.
##
## Each turn offers a few lines of the play. Three things decide how a line is taken:
##   the choice   some lines only work on a crowd that is already moved (`need`)
##   the pause    begin while the crowd is quiet, not over its noise
##   the stress   press Space as the marked word is spoken
## Nothing fails. Every way it can go is an ending, and there are eight.

enum Doing { NOTHING, SIDE, ASK, SAY, HOLD, REACT, END }

const WORDS := "res://data/julius_caesar/forum_words.json"
const HUSHED := 0.24
const WORTH := 0.75 # Lines alone are not quite enough. The rest is in how they are said.
const EYE := Vector3(0, 2.92, 0.82)
const FOCUS := Vector3(0, 1.55, 6.6)
const ENDINGS: Dictionary[String, Array] = {
	"antony": ["mutiny", "tears", "cold", "kept", "sold"],
	"brutus": ["crowned", "content", "deserted"],
}
## What each turn offers. A line has its id in data/voices/rome_forum.json, how moved the
## crowd must be, what it is worth, the word to lean on, and who answers.
const ANTONY: Array[Array] = [
	[{"say": "friends", "gain": 6, "lean": "bury", "heard": []}, {"say": "another", "need": 72, "gain": 6, "lean": "Caesar!", "heard": ["never"]}],
	[{"say": "honourable", "gain": 8, "lean": "honourable", "heard": ["reason"]}, {"say": "daggers", "need": 50, "gain": 10, "lean": "stabb’d", "heard": ["traitors"]}],
	[{"say": "wept", "gain": 6, "lean": "sterner", "heard": ["wrong"]}, {"say": "crown", "need": 34, "gain": 10, "lean": "refuse.", "heard": ["wrong"]}],
	[{"say": "coffin", "gain": 4, "lean": "pause", "heard": ["poor_soul"], "hold": true}],
	[{"say": "testament", "gain": 8, "lean": "not", "heard": ["will"], "all": true}, {"say": "daggers", "need": 50, "gain": 10, "lean": "stabb’d", "heard": ["traitors"], "stay": true}, {"say": "drachmas", "gain": 2, "lean": "seventy-five", "heard": ["most_noble"], "end": "sold"}],
	[{"say": "patience", "need": 36, "gain": 8, "lean": "loved", "heard": ["will"], "all": true, "stay": true}, {"say": "tears", "gain": 5, "lean": "mantle.", "heard": ["noble"], "mantle": true}],
	[{"say": "cassius", "gain": 3, "lean": "dagger", "heard": [], "stay": true, "rent": 0}, {"say": "casca", "gain": 4, "lean": "envious", "heard": [], "stay": true, "rent": 1}, {"say": "brutus", "gain": 5, "lean": "well-beloved", "heard": ["piteous"], "rent": 2}],
	[{"say": "unkindest", "gain": 7, "lean": "unkindest", "heard": ["revenged"], "rent": 2}],
	[{"say": "sweet", "gain": 6, "lean": "not", "heard": ["traitors", "revenged"], "all": true}],
	[{"say": "drachmas", "gain": 5, "lean": "seventy-five", "heard": ["most_noble"]}, {"act": "Keep the will shut, and go down", "end": "kept"}],
	[{"say": "walks", "gain": 4, "lean": "all", "heard": ["noble"]}],
	[{"say": "another", "gain": 6, "lean": "Caesar!", "heard": ["never"], "all": true, "end": ""}],
]
const BRUTUS: Array[Array] = [
	[{"say": "lovers", "gain": 6, "lean": "silent,", "heard": []}, {"say": "dagger", "need": 72, "gain": 8, "lean": "dagger", "heard": ["live"]}],
	[{"say": "rome_more", "gain": 9, "lean": "more.", "heard": []}, {"say": "slaves", "need": 62, "gain": 11, "lean": "free", "heard": ["none"]}],
	[{"say": "slew", "gain": 8, "lean": "slew", "heard": ["tyrant"]}, {"say": "slaves", "need": 56, "gain": 11, "lean": "free", "heard": ["none"]}],
	[{"say": "reply", "gain": 5, "lean": "pause", "heard": ["none"], "hold": true}],
	[{"say": "dagger", "need": 60, "gain": 9, "lean": "dagger", "heard": ["live"], "all": true, "end": ""}, {"act": "Say no more, and go down", "end": ""}],
]
const FELL_FLAT: Dictionary[String, Array] = {"antony": ["tyrant", "blest"], "brutus": ["compare", "compare"]}
const LAST_WORDS: Dictionary[String, String] = {
	"mutiny": "Rome has gone to look for a torch.",
	"tears": "They wept, and went home, and Brutus kept his house.",
	"cold": "They had made up their minds before you came up the steps.",
	"kept": "Nobody will go home until they have heard it.",
	"sold": "They have gone to ask where one collects seventy-five drachmas.",
	"crowned": "He killed a king, and they have offered him the job.",
	"content": "They were satisfied. They would have been satisfied with less.",
	"deserted": "Cassius had the better corner.",
}

var doing := Doing.NOTHING
var side := ""
## How far the crowd has come over, from 0 to 100.
var heart := 0.0
var turn := 0
var ending := ""
var said: Array[String] = []

var _station: PropStation
var _verse: RomeForumVerse
var _voice: Voice
var _crowd: RomeForumCrowd
var _mantle: RomeForumMantle
var _times: Dictionary = {}
var _offered: Array[Dictionary] = []
var _line: Dictionary = {}
var _clock := 0.0
var _loud := 0.0 # How loud the last answer was.
var _leaned := false
var _fell_flat := false
var _look := Vector2.ZERO
var _wait := 0.0


func _ready() -> void:
	_times = Building.read_json(WORDS)
	_voice = Voice.add_to(self, Vector3(0, 2.8, 1.0), 2.0)
	_voice.name = "Orator"
	_voice.earshot = 0.0 # The verse on the screen shows the words.
	_station = station("Speak to the people", "", Vector3(0.66, 0.4, 0.5), Vector3(0, 2.1, 1.3), EYE, FOCUS)
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_on_pressed)
	set_process(false)


func _begin() -> void:
	_crowd = RomeForumCrowd.near(self)
	_mantle = get_tree().get_first_node_in_group(RomeForumMantle.GROUP) as RomeForumMantle
	var bier := get_tree().get_first_node_in_group(RomeForumBier.GROUP) as RomeForumBier
	if bier != null:
		bier.bring_back()
	_verse = RomeForumVerse.new()
	add_child(_verse)
	_line = {}
	_look = Vector2.ZERO
	_station.aim(_seen_from(false))
	if _crowd != null:
		_crowd.gather(true)
	_answer(0.45)
	doing = Doing.SIDE
	side = ""
	Captions.offer(self, ["Speak as Brutus, who killed him", "Speak as Antony, who loved him"])
	_station.say_hint("[1] [2]  Choose      [Esc]  Step down")
	set_process(true)


func _finish() -> void:
	doing = Doing.NOTHING
	set_process(false)
	_voice.stop()
	_voice.line = ""
	Captions.offer(self, [])
	if _verse != null:
		_verse.queue_free()
		_verse = null
	if _crowd != null:
		_crowd.gather(false)


func _process(delta: float) -> void:
	_clock += delta
	var noise := noise_now()
	if _crowd != null:
		_crowd.noise = noise
		_crowd.heat = heart / 100.0
	_verse.noise = noise
	_verse.heat = heart / 100.0
	var at_mantle := doing != Doing.NOTHING and _offers_rents()
	_station.aim(_station.view.global_transform.interpolate_with(_seen_from(at_mantle), 1.0 - exp(-3.2 * delta)))
	match doing:
		Doing.SAY:
			_verse.at = _clock
			if _clock >= float(_times[_line.say].long) + 0.15:
				_spoken()
		Doing.HOLD:
			if _clock > 14.0: # Nobody can bear it any longer.
				_go_on()
		Doing.REACT:
			_wait -= delta
			if _wait <= 0.0:
				_after()
		Doing.END:
			_wait -= delta
			if _wait <= 0.0:
				_station.leave()


## The crowd's noise at this moment. It dies away after each answer, then comes and goes.
func noise_now() -> float:
	match doing:
		Doing.SAY:
			return 0.06
		Doing.REACT:
			return _loud
		Doing.HOLD: # Quieter and quieter, until somebody has to cough.
			return maxf(0.5 * exp(-_clock / 1.1), 0.0) + smoothstep(7.0, 10.0, _clock) * 0.5
		Doing.END:
			return 0.9 if ending in ["mutiny", "kept", "crowned"] else 0.35 * exp(-_clock / 3.0)
	var back := _clock - 4.6
	return maxf(_loud * exp(-_clock / 1.25), 0.05) + (0.4 * (0.5 - 0.5 * cos(back * TAU / 5.2)) if back > 0.0 else 0.0)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).screen_relative * 0.0016 * Settings.mouse_sensitivity
		_look = (_look - Vector2(by.x, by.y)).clamp(Vector2(-0.7, -0.35), Vector2(0.7, 0.3))
		return
	var pick := Captions.picked(event)
	if doing == Doing.SIDE and pick in [0, 1]:
		_choose_side("brutus" if pick == 0 else "antony")
	elif doing == Doing.ASK and pick >= 0 and pick < _offered.size():
		_say(_offered[pick])
	elif event.is_action_pressed(&"fire") and _station.is_held():
		if doing == Doing.SAY:
			_stress()
		elif doing == Doing.HOLD:
			_go_on()


func _choose_side(who: String) -> void:
	side = who
	heart = 14.0 if side == "antony" else 46.0
	turn = 0
	ending = ""
	said.clear()
	sound("page", Vector3(0, 2.2, 1.3), -8.0)
	Captions.offer(self, [])
	_react("tyrant" if side == "antony" else "peace", false, 0.75)
	_station.say_hint("[1] [2] [3]  Speak when the line lies flat      [Space]  Lean on the red word")


## Shows the lines that can be spoken now.
func _ask() -> void:
	doing = Doing.ASK
	_offered.clear()
	var shown: Array[String] = []
	for option: Dictionary in (ANTONY if side == "antony" else BRUTUS)[turn]:
		if option.has("say") and String(option.say) in said and not option.has("end"):
			continue
		_offered.append(option)
		shown.append(String(option.act) if option.has("act") else _opening(String(option.say)))
	Captions.offer(self, shown)


## The first words of a line, enough to know it by.
func _opening(id: String) -> String:
	var text := Voice.text_of("rome_forum/" + id)
	var words := text.get_slice("\n", 0).split(" ")
	if words.size() < 5 or words.size() > 9:
		words = text.replace("\n", " ").split(" ")
	elif text.contains("\n"):
		return "“" + " ".join(words).rstrip(",;:.") + "…”"
	return "“" + " ".join(words) + "”" if words.size() <= 9 else "“" + " ".join(words.slice(0, 8)).rstrip(",;:.") + "…”"


func _say(option: Dictionary) -> void:
	Captions.offer(self, [])
	if option.has("act"):
		_end(String(option.end))
		return
	# The pause before it.
	var noise := noise_now()
	if noise < HUSHED:
		_move(3.5)
		_verse.tell("Into the hush.")
	elif noise > 0.5:
		_move(-4.0)
		_verse.tell("Half of them missed it.")
	if _crowd != null:
		_crowd.hush()
	_line = option
	said.append(String(option.say))
	_leaned = false
	_clock = 0.0
	doing = Doing.SAY
	if option.has("rent") and _mantle != null:
		_mantle.point_at(int(option.rent))
	var text := Voice.text_of("rome_forum/" + String(option.say))
	_verse.show_line(text, _times[option.say].starts, _word(text, String(option.lean)))
	_voice.speak("rome_forum/" + String(option.say))


static func _word(text: String, wanted: String) -> int:
	return text.replace("\n", " ").split(" ", false).find(wanted)


## When the marked word comes, in seconds from the start of the line.
func stress_time() -> float:
	return float(_times[_line.say].starts[_verse.lean]) + 0.18


func _stress() -> void:
	if _leaned:
		return
	var off := _clock - stress_time()
	if off < -1.3: # Not yet, and not counted.
		return
	_leaned = true
	if absf(off) < 0.24:
		_move(5.0)
		_verse.tell("They felt that.")
		_loud = maxf(_loud, 0.5)
	elif absf(off) < 0.5:
		_move(2.0)
		_verse.tell("Nearly.")
	else:
		_verse.tell("Too soon." if off < 0.0 else "Too late.")


func _spoken() -> void:
	_verse.clear()
	if _line.get("hold", false):
		doing = Doing.HOLD
		_clock = 0.0
		_station.say_hint("Say nothing, for as long as you dare      [Space]  Go on")
		return
	_land()


## Ends a silence. The longer the better, up to the first cough.
func _go_on() -> void:
	if _clock < 1.0:
		return
	if _clock < 3.5:
		_move(1.0)
		_verse.tell("A short grief.")
	elif _clock < 8.0:
		_move(9.0)
		_verse.tell("You could hear a sandal drop.")
	else:
		_move(3.0)
		_verse.tell("Somebody coughed.")
	_station.say_hint("[1] [2] [3]  Speak when the line lies flat      [Space]  Lean on the red word")
	_land()


## The line reaches them.
func _land() -> void:
	_fell_flat = heart < float(_line.get("need", 0))
	if _fell_flat:
		_move(-7.0)
		var cold: Array = FELL_FLAT[side]
		_react(String(cold[turn % cold.size()]), false, 0.8)
		_verse.tell("Too soon for that.")
		return
	_move(float(_line.gain) * WORTH)
	var answers: Array = _line.heard
	if answers.is_empty():
		_loud = 0.6
		_clock = 0.0
		_wait = 1.2
		doing = Doing.REACT
	else:
		_react(String(answers[1] if answers.size() > 1 and heart > 60.0 else answers[0]), bool(_line.get("all", false)) and heart > 40.0, 0.65 + heart * 0.0035)


func _react(id: String, all: bool, loud: float) -> void:
	_answer(loud)
	doing = Doing.REACT
	_wait = 1.0
	if _crowd != null:
		_wait = _crowd.shout(id, all) + 0.15


func _answer(loud: float) -> void:
	_loud = loud
	_clock = 0.0


## Once they have answered.
func _after() -> void:
	if _line.is_empty(): # Only the greeting.
		_ask()
		return
	var line := _line
	_line = {}
	if line.has("end"):
		_end(String(line.end))
		return
	if not line.get("stay", false) and not _fell_flat: # What fell flat is spent, and the others are still to say.
		turn += 1
	_answer(maxf(_loud, 0.55)) # They go on talking among themselves for a moment.
	_ask()


func _move(by: float) -> void:
	heart = clampf(heart + by, 0.0, 100.0)


## Which way it went. "" lets the crowd decide.
func _end(how: String) -> void:
	ending = how
	if how.is_empty():
		if side == "antony":
			ending = "mutiny" if heart >= 84.0 else "tears" if heart >= 46.0 else "cold"
		else:
			ending = "crowned" if heart >= 82.0 else "content" if heart >= 50.0 else "deserted"
	doing = Doing.END
	_clock = 0.0
	_wait = 7.0
	_line = {}
	_station.say_hint("")
	var last: String = {"tears": "poor_soul", "cold": "blest", "kept": "will", "crowned": "let_him", "content": "none", "deserted": "compare"}.get(ending, "")
	if _crowd != null and not last.is_empty():
		_crowd.shout(last, ending in ["kept", "crowned"])
	if ending == "mutiny":
		_wait = 13.0
		_burn()
	_remember()
	await get_tree().create_timer(_wait - 4.2, false).timeout
	if doing == Doing.END and is_inside_tree():
		Captions.say(self, LAST_WORDS[ending], 4.6)


func _burn() -> void:
	if _crowd != null:
		_crowd.shout("fire", true)
		_crowd.riot()
	var bier := get_tree().get_first_node_in_group(RomeForumBier.GROUP) as RomeForumBier
	if bier != null:
		bier.burn()
	await get_tree().create_timer(2.6, false).timeout
	if doing == Doing.END and _verse != null:
		_verse.show_line(Voice.text_of("rome_forum/work"), _times["work"].starts, -1)
		_voice.speak("rome_forum/work")
		var from := _clock
		while doing == Doing.END and _verse != null and _clock - from < 6.0:
			_verse.at = _clock - from
			await get_tree().process_frame
		if _verse != null:
			_verse.clear()


func _remember() -> void:
	var rome := Rome.of(self)
	if rome != null:
		var kept: Dictionary = rome.memory.get_or_add("forum_endings", {})
		kept[ending] = int(kept.get(ending, 0)) + 1
		rome.tell(&"speech", {"side": side, "ending": ending})
	Rome.play(self, "3.2")
	fact("rome_speech_" + ending)


func _offers_rents() -> bool:
	return side == "antony" and doing != Doing.END and _mantle != null and (turn == 6 or turn == 7 or bool(_line.get("mantle", false)))


## From the pulpit over the square, or from the ground before the mantle.
func _seen_from(mantle: bool) -> Transform3D:
	if mantle:
		return _mantle.seen_from() * Transform3D(Basis.from_euler(Vector3(_look.y, _look.x, 0) * 0.4), Vector3.ZERO)
	var level := Transform3D(Basis.looking_at(FOCUS - EYE), EYE)
	level.basis = Basis(Vector3.UP, _look.x) * level.basis * Basis(Vector3.RIGHT, _look.y)
	return global_transform * level
