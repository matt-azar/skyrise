class_name TvShow
extends Node
## Tonight's show. The director calls each shot and the player follows on the
## switcher. Nothing can go wrong: a missed shot is only remarked on. The marks
## go on the running sheet.

## The show began or ended.
signal changed

const SHEET := &"tv_running_sheet"
## Each cue: the "ready" line, the "take" line, what should then be true, and
## what the running sheet calls it. `hold` is how long to wait between the two.
const CUES: Array[Dictionary] = [
	{"id": "slate", "want": &"slate", "sheet": "Opening title"},
	{"id": "two", "want": &"cam2", "sheet": "Two, wide"},
	{"id": "strap", "want": &"strap", "sheet": "Name strap"},
	{"id": "one", "want": &"cam1", "sheet": "Dissolve to one"},
	{"id": "vtr", "want": &"vtr", "sheet": "Tape"},
	{"id": "three", "want": &"cam3", "sheet": "Weather"},
	{"id": "five", "want": &"cam5", "sheet": "Five, the wheel"},
	{"id": "four", "want": &"cam4", "sheet": "Four, high", "hold": 5.5},
	{"id": "dish", "want": &"dish", "sheet": "The dish"},
	{"id": "again", "want": &"cam2", "sheet": "Two, again"},
	{"id": "empty", "want": &"cam6", "sheet": "Six"},
	{"id": "goodnight", "want": &"card", "sheet": "Good night"},
]
const HOLD := 2.2
const PATIENCE := 6.0 # Seconds after "take" before the show goes on without it.
const REST := 2.4
const ON_THE_BEAT := 2.6

enum Step { REST, READY, TAKE, END }

## The station, and where the director's voice comes from.
var net: TvNet
var running := false
var cue := -1
## 3 on the beat, 2 a little late, 1 not taken. One for each cue so far.
var marks: Array[int] = []

var _step := Step.REST
var _left := 0.0
var _opening := 0.0 # Seconds until the director speaks over the theme.
var _voice: Voice


func _ready() -> void:
	_voice = Voice.add_to(get_parent() as Node3D, Vector3(0.1, 0.35, 0.3), 0.0)


func start() -> void:
	running = true
	cue = -1
	marks.clear()
	_opening = 3.5
	_step = Step.REST
	_left = 11.0
	changed.emit()


func stop() -> void:
	if running:
		running = false
		_voice.quiet()
		_write_sheet()
		changed.emit()


func _process(delta: float) -> void:
	if not running:
		return
	_left -= delta
	if _opening > 0.0:
		_opening -= delta
		if _opening <= 0.0:
			_voice.speak("tv_control/opening")
	match _step:
		Step.REST:
			if _left <= 0.0 and not _voice.is_speaking():
				_next()
		Step.READY:
			if _left <= 0.0 and not _voice.is_speaking():
				_voice.speak("tv_control/take_" + String(CUES[cue].id))
				_step = Step.TAKE
				_left = PATIENCE
		Step.TAKE:
			if is_done():
				_mark(3 if PATIENCE - _left < ON_THE_BEAT else 2)
			elif _left <= 0.0:
				_mark(1)
		Step.END:
			if _left <= 0.0:
				running = false
				net.go_live(false)
				_voice.speak("tv_control/" + ("wrap_good" if score() >= CUES.size() * 2.3 else "wrap"))
				_write_sheet()


## True once the called shot is up.
func is_done() -> bool:
	var want: StringName = CUES[cue].want
	return not net.caption.is_empty() if want == &"strap" else net.program == want


func score() -> int:
	var total := 0
	for mark: int in marks:
		total += mark
	return total


func _next() -> void:
	cue += 1
	if cue >= CUES.size():
		_step = Step.END
		_left = 2.0
		return
	if CUES[cue].want == &"strap" and not net.caption.is_empty():
		net.set_caption("")
	_voice.speak("tv_control/ready_" + String(CUES[cue].id))
	_step = Step.READY
	_left = CUES[cue].get("hold", HOLD)


func _mark(value: int) -> void:
	marks.append(value)
	_step = Step.REST
	_left = REST
	if value == 1:
		_voice.speak("tv_control/missed_%d" % (marks.count(1) % 3))
	elif CUES[cue].id in ["strap", "four", "again"]:
		_voice.speak("tv_control/after_" + String(CUES[cue].id))


func _write_sheet() -> void:
	for sheet: Node in get_tree().get_nodes_in_group(SHEET):
		sheet.call(&"fill_in", marks)
