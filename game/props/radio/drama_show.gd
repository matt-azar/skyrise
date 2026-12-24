class_name DramaShow
extends RefCounted
## The running order of one radio play: whose line it is, which effect is due,
## and how well each one was timed. It knows nothing of props or voices, only
## seconds, so its timing follows the length of the recordings.

## A line should be spoken. `kind` is script, cover, wrong or extra.
signal line_began(who: String, line: String, kind: StringName)
## The page should be drawn again.
signal changed
signal judged(index: int, verdict: Verdict)
signal ended

enum State {IDLE, SPEAKING, WAITING, HOLDING, OVER}
enum Verdict {NONE, ON_CUE, EARLY, LATE, MISSED, WRONG}

const BREATH := 0.32 # Between lines.
## An effect this long before the end of a line still counts as on cue.
const EAGER := 1.2
## And this long after it.
const PATIENT := 1.9
## Nobody waits for thunder forever.
const COVER_AFTER := 3.0
const LAST_CHANCE := 0.7
const REACTIONS := 3
const FLOURISH := 1.6 # Hitting the same thing twice does no harm.

var episode: Dictionary
var items: Array
var state := State.IDLE
var index := -1
## Verdicts by place in the script, and what was improvised after which place.
var verdicts: Dictionary[int, int] = {}
var asides: Dictionary[int, PackedStringArray] = {}
var wrongs := 0

## Gives the seconds a line takes.
var length_of := func(_line: String) -> float: return 2.0

var _clock := 0.0
var _length := 0.0
var _hold := 0.0
var _covered := false
var _aside := false
var _reaction: Dictionary = {}
var _last_effect := ""
var _since_effect := 99.0


func start(new_episode: Dictionary) -> void:
	episode = new_episode
	items = episode.script
	verdicts.clear()
	asides.clear()
	wrongs = 0
	index = -1
	_reaction = {}
	_aside = false
	_last_effect = ""
	_next()


func stop() -> void:
	state = State.IDLE


func is_running() -> bool:
	return state != State.IDLE and state != State.OVER


## Moves on. `heard` is how far the recording has got, or less than 0 if it
## cannot say.
func advance(delta: float, heard := -1.0) -> void:
	if not is_running():
		return
	_since_effect += delta
	if state == State.SPEAKING and heard > 0.0:
		_clock = maxf(_clock, heard)
	else:
		_clock += delta
	match state:
		State.SPEAKING:
			if _clock >= _length + BREATH:
				_finish_line()
		State.WAITING:
			if not _covered and _clock > COVER_AFTER:
				_covered = true
				_improvise(episode.covers[items[index].cue], &"cover")
			elif _covered and _clock > LAST_CHANCE:
				_judge(index, Verdict.MISSED)
				_next()
		State.HOLDING:
			if _clock >= _hold:
				_next()


## The player makes an effect. Returns how it was timed.
func hit(effect: String) -> Verdict:
	if not is_running():
		return Verdict.NONE
	var repeated := effect == _last_effect and _since_effect < FLOURISH
	_last_effect = effect
	_since_effect = 0.0
	var due := due_index()
	if due >= 0 and items[due].cue == effect:
		var verdict := Verdict.ON_CUE
		if due == index:
			if _covered or _clock > PATIENT:
				verdict = Verdict.LATE
		elif seconds_to_cue() > EAGER:
			if repeated: # Still the tail of the last effect.
				return Verdict.NONE
			verdict = Verdict.EARLY
		_judge(due, verdict)
		if state == State.WAITING:
			_start_hold()
		return verdict
	if repeated:
		return Verdict.NONE
	wrongs += 1
	if _reaction.is_empty() and wrongs <= REACTIONS:
		_reaction = episode.wrong[(wrongs - 1) % (episode.wrong as Array).size()]
	judged.emit(maxi(index, 0), Verdict.WRONG)
	changed.emit()
	if state == State.WAITING and not _covered:
		_react()
	return Verdict.WRONG


## The effect the page asks for next, or -1.
func due_index() -> int:
	if index < 0 or not is_running():
		return -1
	if items[index].has("cue"):
		if not verdicts.has(index):
			return index
	if index + 1 < items.size() and items[index + 1].has("cue") and not verdicts.has(index + 1):
		return index + 1
	return -1


## 0 until the effect is near, then up to 1 when it should sound.
func nearness() -> float:
	var due := due_index()
	if due < 0:
		return 0.0
	if due == index:
		return 1.0
	if state == State.HOLDING:
		return clampf(_clock / maxf(_hold, 0.01), 0.0, 1.0)
	return clampf(_clock / maxf(_length, 0.01), 0.0, 1.0)


## The seconds left before the effect should sound. Less than 0 once it is due.
func seconds_to_cue() -> float:
	var due := due_index()
	if due < 0:
		return 99.0
	if due == index:
		return -_clock
	return (_hold if state == State.HOLDING else _length) - _clock


func cues() -> int:
	return items.filter(func(item: Dictionary) -> bool: return item.has("cue")).size()


func count(verdict: Verdict) -> int:
	return verdicts.values().count(verdict)


func is_perfect() -> bool:
	return wrongs == 0 and count(Verdict.ON_CUE) == cues()


## How well it went, from 0 to 100.
func score() -> int:
	var points := 2.0 * count(Verdict.ON_CUE) + 1.2 * count(Verdict.EARLY) + 1.2 * count(Verdict.LATE)
	return clampi(roundi(100.0 * points / (2.0 * maxi(cues(), 1))) - 4 * wrongs, 0, 100)


func grade() -> String:
	var points := score()
	if is_perfect():
		return "perfect"
	return "good" if points >= 75 else ("fair" if points >= 40 else "poor")


func _next() -> void:
	index += 1
	_clock = 0.0
	_covered = false
	_aside = false
	if index >= items.size():
		state = State.OVER
		changed.emit()
		ended.emit()
		return
	var item: Dictionary = items[index]
	if item.has("cue"):
		if verdicts.has(index): # It already sounded, over the end of the line.
			_start_hold()
			_hold *= 0.5
		else:
			state = State.WAITING
	else:
		_speak(item, &"script")
	changed.emit()


func _start_hold() -> void:
	state = State.HOLDING
	_clock = 0.0
	_hold = float(items[index].get("hold", 1.0))


func _speak(line: Dictionary, kind: StringName) -> void:
	state = State.SPEAKING
	_clock = 0.0
	_length = length_of.call(String(line.say))
	line_began.emit(String(line.who), String(line.say), kind)


## A line that is not in the script. The page gets it in pencil.
func _improvise(line: Dictionary, kind: StringName) -> void:
	_aside = true
	var known: PackedStringArray = asides.get(index, PackedStringArray())
	known.append("%s|%s" % [line.who, line.say])
	asides[index] = known
	_speak(line, kind)
	changed.emit()


func _react() -> void:
	var line := _reaction
	_reaction = {}
	_improvise(line, &"wrong")


func _finish_line() -> void:
	if not _reaction.is_empty():
		_react()
		return
	var was_aside := _aside
	_aside = false
	if was_aside and items[index].has("cue"):
		if verdicts.has(index): # Saved while somebody covered for it.
			_next()
		else:
			state = State.WAITING
			_clock = 0.0
		return
	_next()


func _judge(which: int, verdict: Verdict) -> void:
	verdicts[which] = verdict
	judged.emit(which, verdict)
	changed.emit()
