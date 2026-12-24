class_name QuizShow
extends Node
## A game of Top Floor: ten questions, the Express, and a curtain. It takes about
## four minutes, and leaving the podium ends it at any point.
##
## Each step of the show waits on `_ticked`, which this node sends itself. So a
## show that is left behind, paused or unloaded simply never goes on.

signal _ticked

const QUESTIONS := 10
const RIGHT := 8
const LATE_RIGHT := 10 # From the seventh question on.
const WRONG := 3
const TOP := 100
const THINK_SECONDS := 12.0
const BUZZED_SECONDS := 6.0
const EXPRESS_SECONDS := 45.0
const IVY := 0
const YOU := 1
const GUS := 2
## How often each buzzes in, and how often they are right.
const EAGER: Dictionary[int, float] = {IVY: 0.3, GUS: 0.17}
const CLEVER: Dictionary[int, float] = {IVY: 0.96, GUS: 0.4}
const HOST := "tv_quiz/"

var levels: Array[int] = [0, 0, 0]
## What the show is waiting for: "", "talk", "category", "answer", "express" or "curtain".
var phase := ""
## Where the right answer to the question on the board is, from 0.
var right := -1
var asked := 0

var _station: PropStation
var _podium: Prop
var _voice: Voice
var _think: AudioStreamPlayer3D
var _run := 0
var _clock := 0.0
var _picked := -1
var _skip := false
var _buzzed := -1.0
var _aim := Transform3D.IDENTITY
var _field := 60.0
var _seen: Array = []


func _init(station: PropStation = null, podium: Prop = null) -> void:
	_station = station
	_podium = podium
	name = "Show"


func _ready() -> void:
	set_process(false)
	var lectern := QuizSet.find(self, &"quiz_lectern")
	_voice = Voice.add_to(lectern if lectern != null else _podium, Vector3(0, 1.7, 0), 3.0)
	_voice.earshot = 30.0
	_think = _podium.loop("loop_tv_quiz_think", Vector3(0, 2.0, 3.0), -14.0, 30.0)
	_station.began.connect(_begin)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)


func is_running() -> bool:
	return is_processing()


## Answers as if a number key had been pressed, counting from 0.
func pick(which: int) -> void:
	_picked = which


func skip() -> void:
	_skip = true


func _begin() -> void:
	# The lectern may have loaded after this podium.
	var lectern := QuizSet.find(self, &"quiz_lectern")
	if lectern != null and _voice.get_parent() != lectern:
		_voice.reparent(lectern, false)
	_run += 1
	_clock = 0.0
	levels = [0, 0, 0]
	asked = 0
	_seen = (Facts.value("tv_quiz.seen", []) as Array).duplicate()
	_aim = _station.view.global_transform
	_field = 60.0
	_station.field_of_view = 0.0
	set_process(true)
	_play(_run)


func _stop() -> void:
	var early := phase != "" # A finished show has already said goodnight.
	_run += 1
	phase = ""
	set_process(false)
	_station.hint = "[Space]  Skip ahead   [Esc]  Leave the show"
	Facts.put("tv_quiz.seen", _seen)
	if not is_inside_tree() or not _voice.is_inside_tree(): # The floor is going away.
		return
	_think.stop()
	_voice.quiet()
	QuizSet.set_lights(QuizSet.Lights.CHASE)
	QuizSet.tell(self, &"quiz_idle")
	if early:
		_voice.speak(HOST + ["away_1", "away_2"].pick_random())


func _process(delta: float) -> void:
	_clock += delta
	var part := 1.0 - exp(-3.2 * delta)
	_station.aim(_station.view.global_transform.interpolate_with(_aim, part))
	if _station.field_of_view < 1.0:
		_station.field_of_view = Settings.field_of_view
	_station.field_of_view = lerpf(_station.field_of_view, _field, part)
	_ticked.emit()


func _on_pressed(event: InputEvent) -> void:
	var which := Captions.picked(event)
	if which >= 0:
		_picked = which
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		if phase == "answer" and _buzzed < 0.0:
			_buzzed = _clock
			_podium.call(&"buzz")
		else:
			_skip = true


func _alive(run: int) -> bool:
	return run == _run


func _wait(run: int, seconds: float) -> bool:
	var until := _clock + seconds
	while _alive(run) and _clock < until:
		await _ticked
	return _alive(run)


## The host says something. The show goes on when it is said, or skipped.
func _say(run: int, line: String) -> bool:
	_skip = false
	_voice.speak(HOST + line)
	while _alive(run) and _voice.is_speaking() and not _skip:
		await _ticked
	if _alive(run) and _skip:
		_voice.quiet()
	_skip = false
	return _alive(run)


func _any(line: String, count: int) -> String:
	return "%s_%d" % [line, randi_range(1, count)]


## Turns the player's head, and camera 5, to part of the set.
func _look(role: StringName, height: float, field: float, east := 0.0) -> void:
	var thing := QuizSet.find(self, role)
	if thing == null:
		return
	var focus := thing.global_position + Vector3(east, height, 0)
	var eye := _podium.to_global(Vector3(0, 1.74, -0.72))
	_aim = Transform3D(Basis.looking_at(focus - eye, Vector3.UP), eye)
	_field = field
	QuizSet.tell(self, &"quiz_watch", focus)


func _change(who: int, amount: int) -> void:
	levels[who] = clampi(levels[who] + amount, 0, TOP)
	QuizSet.tell(self, &"quiz_levels", levels)


func _play(run: int) -> void:
	phase = "talk"
	QuizSet.set_lights(QuizSet.Lights.RIPPLE)
	QuizSet.tell(self, &"quiz_levels", levels)
	QuizSet.tell(self, &"quiz_title")
	_look(&"quiz_board", 3.6, 72.0, -1.4)
	_podium.sound("tv_quiz_theme", Vector3(0, 2, 4), -7.0)
	QuizSet.tell(self, &"quiz_crowd", "applause")
	if not await _wait(run, 2.2):
		return
	if not await _say(run, _any("intro", 3)):
		return
	_look(&"quiz_lectern", 1.5, 62.0)
	if not await _say(run, _any("meet", 2)):
		return
	QuizSet.set_lights(QuizSet.Lights.CHASE)
	var odd_at := randi_range(3, 7)
	for i: int in QUESTIONS:
		if i == QUESTIONS / 2 and not await _say(run, "halfway"):
			return
		var question: Dictionary
		var heading := "A QUESTION FOR YOU"
		if i == odd_at:
			question = _fresh(QuizSet.data().odd, "odd_")
		else:
			var category: Dictionary = await _choose(run)
			if not _alive(run):
				return
			heading = String(category.name).to_upper()
			question = _fresh(category.questions, "")
		asked = i + 1
		await _ask(run, question, heading, i == odd_at, LATE_RIGHT if i >= 6 else RIGHT)
		if not _alive(run):
			return
	await _express(run)
	if not _alive(run):
		return
	await _curtains(run)
	if not _alive(run):
		return
	await _finish(run)


## A question this player has not had lately.
func _fresh(from: Array, before: String) -> Dictionary:
	var open := from.filter(func(q: Dictionary) -> bool: return not (before + String(q.id)) in _seen)
	if open.is_empty():
		open = from
		for q: Dictionary in from:
			_seen.erase(before + String(q.id))
	var chosen: Dictionary = open.pick_random()
	_seen.append(before + String(chosen.id))
	return chosen


func _choose(run: int) -> Dictionary:
	var open: Array = (QuizSet.data().categories as Array).duplicate()
	open.shuffle()
	open.resize(3)
	QuizSet.tell(self, &"quiz_choices", open.map(func(c: Dictionary) -> String: return c.name))
	_look(&"quiz_board", 2.75, 46.0)
	_station.say_hint("[1]-[3]  Choose a category")
	phase = "category"
	_picked = -1
	_voice.speak(HOST + _any("pick", 3))
	var until := _clock + 9.0
	while _alive(run) and _clock < until and not (_picked >= 0 and _picked < 3):
		await _ticked
	if not _alive(run):
		return {}
	var category: Dictionary = open[_picked if _picked >= 0 and _picked < 3 else 0]
	phase = "talk"
	QuizSet.tell(self, &"quiz_mark", _picked, _picked)
	_podium.sound("click", Vector3(0, 1.1, 0), -8.0)
	await _say(run, "cat_" + String(category.id))
	return category


func _ask(run: int, question: Dictionary, heading: String, odd: bool, worth: int) -> void:
	var order := [0, 1, 2, 3]
	if not odd:
		order.shuffle()
	right = order.find(0)
	var answers := order.map(func(i: int) -> String: return question.a[i])
	QuizSet.tell(self, &"quiz_question", heading, question.q, answers, "%d OF %d" % [asked, QUESTIONS])
	_look(&"quiz_board", 2.75, 42.0)
	_station.say_hint("[1]-[4]  Answer   [Space]  Buzz in first   [Esc]  Leave the show")
	phase = "answer"
	_picked = -1
	_buzzed = -1.0
	_voice.speak(HOST + ("q_odd_" if odd else "q_") + String(question.id))
	var rival := -1
	var luck := randf()
	if not odd:
		rival = IVY if luck < EAGER[IVY] else GUS if luck < EAGER[IVY] + EAGER[GUS] else -1
	var reading := maxf(1.5, String(question.q).length() * 0.06)
	var rival_at := _clock + reading + randf_range(2.0, 5.5) * (0.7 if rival == IVY else 1.2)
	var until := _clock + reading + THINK_SECONDS
	_think.play()
	while _alive(run):
		await _ticked
		if not _alive(run):
			return
		QuizSet.tell(self, &"quiz_time", clampf((until - _clock) / THINK_SECONDS, 0.0, 1.0))
		if _picked >= 0 and _picked < 4:
			await _judge(run, odd, worth)
			return
		var mine := _buzzed >= 0.0 and _clock < _buzzed + BUZZED_SECONDS
		if rival >= 0 and _clock > rival_at and not mine:
			var knew := randf() < CLEVER[rival]
			_think.stop()
			await _rival(run, rival, knew, worth)
			if not _alive(run) or knew:
				return
			rival = -1
			until = _clock + 9.0
			phase = "answer"
			_picked = -1
			_think.play()
		if _clock > until:
			break
	_think.stop()
	phase = "talk"
	QuizSet.tell(self, &"quiz_mark", -1, right)
	_podium.sound("tv_quiz_wrong", Vector3(0, 2, 3), -12.0)
	await _say(run, _any("late", 3))


func _judge(run: int, odd: bool, worth: int) -> void:
	var chosen := _picked
	phase = "talk"
	_think.stop()
	_voice.quiet()
	if _buzzed < 0.0:
		_podium.call(&"buzz")
	QuizSet.tell(self, &"quiz_lock", chosen)
	if not await _wait(run, 0.7):
		return
	if chosen == right or odd:
		QuizSet.tell(self, &"quiz_mark", chosen, chosen)
		_podium.sound("tv_quiz_right", Vector3(0, 2, 3), -6.0)
		_look(&"quiz_tower", 1.4 + levels[YOU] * 0.045, 66.0, 1.4)
		_change(YOU, worth)
		if not odd and randf() < 0.5:
			QuizSet.tell(self, &"quiz_crowd", "applause")
		await _say(run, _any("odd", 3) if odd else _any("right", 6))
	else:
		QuizSet.tell(self, &"quiz_mark", chosen, right)
		_podium.sound("tv_quiz_wrong", Vector3(0, 2, 3), -8.0)
		_change(YOU, -WRONG)
		if randf() < 0.4:
			QuizSet.tell(self, &"quiz_crowd", "aww")
		await _say(run, _any("wrong", 4))
	if _alive(run):
		await _wait(run, 0.4)


## Somebody else gets there first.
func _rival(run: int, who: int, knew: bool, worth: int) -> void:
	phase = "talk"
	_voice.quiet()
	QuizSet.tell(self, &"quiz_buzz", who)
	if not await _wait(run, 0.9):
		return
	var guess := right
	while not knew and guess == right:
		guess = randi_range(0, 3)
	QuizSet.tell(self, &"quiz_lock", guess)
	if not await _wait(run, 0.6):
		return
	if knew:
		QuizSet.tell(self, &"quiz_mark", guess, right)
		_podium.sound("tv_quiz_right", Vector3(0, 2, 3), -10.0)
		_change(who, worth)
		if who == GUS:
			QuizSet.tell(self, &"quiz_crowd", "applause")
	else:
		QuizSet.tell(self, &"quiz_strike", guess)
		_podium.sound("tv_quiz_wrong", Vector3(0, 2, 3), -12.0)
		_change(who, -WRONG)
	var line := "ivy" if who == IVY else "gus"
	await _say(run, _any(line + "_right", 4 if who == IVY else 2) if knew else _any(line + "_wrong", 1 if who == IVY else 3))


func _express(run: int) -> void:
	phase = "talk"
	QuizSet.set_lights(QuizSet.Lights.SPARKLE)
	QuizSet.tell(self, &"quiz_express", "TRUE OR FALSE?", 0)
	_look(&"quiz_board", 2.75, 50.0)
	_podium.sound("tv_quiz_sting_doors", Vector3(0, 2, 4), -12.0)
	if not await _say(run, "express"):
		return
	phase = "express"
	_station.say_hint("[1]  True   [2]  False   [Esc]  Leave the show")
	var statements: Array = (QuizSet.data().express as Array).duplicate()
	statements.shuffle()
	var until := _clock + EXPRESS_SECONDS
	var score := 0
	_think.pitch_scale = 1.35
	_think.play()
	while _alive(run) and _clock < until and not statements.is_empty():
		var statement: Dictionary = statements.pop_back()
		QuizSet.tell(self, &"quiz_express", statement.q, score)
		_voice.speak(HOST + "x_" + String(statement.id))
		_picked = -1
		right = 0 if statement.get("true", true) else 1
		while _alive(run) and _clock < until and _picked != 0 and _picked != 1:
			await _ticked
			QuizSet.tell(self, &"quiz_time", clampf((until - _clock) / EXPRESS_SECONDS, 0.0, 1.0))
		if not _alive(run) or _clock >= until:
			break
		var good: bool = _picked == right or statement.has("either")
		_podium.sound("tv_quiz_right" if good else "tv_quiz_wrong", Vector3(0, 2, 3), -10.0, 1.2)
		score += 1 if good else 0
		_change(YOU, 2 if good else -1)
		QuizSet.tell(self, &"quiz_mark", _picked, _picked if good else 1 - _picked)
		if not await _wait(run, 0.45):
			break
	_think.stop()
	_think.pitch_scale = 1.0
	if not _alive(run):
		return
	phase = "talk"
	_voice.quiet()
	_podium.sound("tv_quiz_bell", Vector3(0, 2, 3), -8.0)
	QuizSet.set_lights(QuizSet.Lights.FLASH)
	_look(&"quiz_tower", 3.6, 70.0, 0.6)
	# She got off one floor above you. She always does.
	_change(IVY, maxi(levels[YOU] + 1 - levels[IVY], randi_range(2, 6)))
	_change(GUS, randi_range(0, 4))
	await _say(run, "express_end")
	if _alive(run):
		await _wait(run, 1.0)


func _curtains(run: int) -> void:
	var stage := QuizSet.find(self, &"quiz_doors")
	if stage == null:
		return
	phase = "curtain"
	QuizSet.set_lights(QuizSet.Lights.RIPPLE)
	stage.call(&"close_all")
	_look(&"quiz_doors", 1.5, 74.0)
	QuizSet.tell(self, &"quiz_choices", ["Curtain one", "Curtain two", "Curtain three"])
	_station.say_hint("[1]-[3]  Choose a curtain")
	_picked = -1
	_podium.sound("tv_quiz_sting_doors", Vector3(0, 2, 4), -10.0)
	_voice.speak(HOST + "doors")
	var until := _clock + 14.0
	while _alive(run) and _clock < until and not (_picked >= 0 and _picked < 3):
		await _ticked
	if not _alive(run):
		return
	phase = "talk"
	var chosen := _picked if _picked >= 0 and _picked < 3 else 1
	QuizSet.tell(self, &"quiz_crowd", "ooh")
	if not await _wait(run, 0.8):
		return
	var prize: String = stage.call(&"open", chosen)
	if not await _wait(run, 1.1):
		return
	QuizSet.tell(self, &"quiz_crowd", "laugh" if prize == "pedestal" else "applause")
	await _say(run, "prize_" + prize)


func _finish(run: int) -> void:
	var level := levels[YOU]
	QuizSet.tell(self, &"quiz_final", level)
	QuizSet.record(self, level)
	_look(&"quiz_tower", 3.4, 74.0, 1.0)
	_podium.sound("tv_quiz_sting_fanfare", Vector3(0, 2, 4), -6.0)
	if level >= TOP:
		QuizSet.set_lights(QuizSet.Lights.FLASH)
		QuizSet.tell(self, &"quiz_confetti")
	QuizSet.tell(self, &"quiz_crowd", "applause")
	if not await _say(run, "end_top" if level >= TOP else "end_high" if level >= 70 else "end_mid" if level >= 35 else "end_low"):
		return
	_podium.sound("tv_quiz_sting_goodnight", Vector3(0, 2, 4), -9.0)
	if not await _say(run, "stay"):
		return
	if not await _wait(run, 1.5):
		return
	phase = ""
	_station.leave()
