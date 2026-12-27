class_name DinerJukeSteps
extends RefCounted
## The steps of six dances, set to a record, and a kind judge of whoever dances them.

enum To { LEFT, RIGHT, FORWARD, BACK, CLAP }

const NEAR := 0.17 # Seconds off the beat that still count.
const SHARP := 0.075
const NEAR_MISS := 0.4 # Off the beat by no more than this, a step is called early or late.
const AHEAD := 9.0 # Beats to know in advance.
const LESSON := 2 # Rounds of a dance before the hard steps join in.
## L, R, F and B are steps, C is a clap or a slap, and lower case joins in after a while. The number before each
## is its beat, and "loop" is how many beats there are until it starts over.
const DANCES: Dictionary[String, Dictionary] = {
	"stroll": {"name": "The stroll", "loop": 16, "steps": "0F 2f 4L 5b 6L 7C 8F 10f 12R 13b 14R 15C"},
	"jitterbug": {"name": "The jitterbug", "loop": 24, "steps": "0L 2R 4B 5f 6L 8R 10B 11f 12L 14R 16B 17f 18L 19r 20F 21c 22B 23c"},
	"hand_jive": {"name": "The hand jive", "loop": 32, "steps": "0B 1B 2C 3C 4B 5B 6C 7C 8L 9l 10R 11r 12L 13l 14R 15r 16F 17f 18C 19c 20F 21f 22C 23c 24C 24.75c 25.5C 26.5C 27C 28L 29R 30C"},
	"chacha": {"name": "The cha-cha", "loop": 8, "steps": "0R 1F 2B 3L 3.5l 4L 5B 6F 7R 7.5r"},
	"slow": {"name": "A slow dance", "loop": 8, "steps": "0L 1r 2R 3l 4F 5r 6B 7l"},
	"waltz": {"name": "The waltz", "loop": 6, "steps": "0F 1r 2l 3B 4l 5r"},
}

var side := -1
var steps: Array[Dictionary] = [] # {"beat", "to", "at": seconds, "done"}
var hits := 0
var sharp := 0
var missed := 0
var streak := 0
var fault := "" ## Why the last step didn't count, or "" if it wasn't near one.

var _pattern: Array[Dictionary] = []
var _loop := 8.0
var _round := 0
var _next := 0.0
var _last := 0.0
var _went_by: Dictionary = {} # The last step that was missed.


func _init(new_side: int, from_beat: float) -> void:
	side = new_side
	var about := DinerJukeRecords.side(side)
	if not about.has("dance"):
		return
	var dance := DANCES[String(about.dance)]
	_loop = float(dance.loop)
	_last = float(about.beats) - 4.0
	for word: String in String(dance.steps).split(" "):
		var letter := word.right(1)
		_pattern.append({"beat": word.left(-1).to_float(), "to": "LRFBC".find(letter.to_upper()), "hard": letter != letter.to_upper()})
	_next = ceilf((maxf(from_beat, 0.0) + 3.0) / _loop * 2.0) * _loop / 2.0 if _loop >= 16.0 else ceilf((maxf(from_beat, 0.0) + 2.0) / _loop) * _loop


func has_steps() -> bool:
	return not _pattern.is_empty()


func dance_name() -> String:
	return DANCES[String(DinerJukeRecords.side(side).dance)].name if has_steps() else ""


## Keeps the steps to come filled in, and lets go of those that went by. Returns how many were missed just now.
func follow(seconds: float) -> int:
	var beat := DinerJukeRecords.beat_at(side, seconds)
	while has_steps() and _next < minf(beat + AHEAD, _last):
		for step: Dictionary in _pattern:
			if not step.hard or _round >= LESSON:
				var on := _next + float(step.beat)
				if on < _last:
					steps.append({"beat": on, "to": step.to, "at": DinerJukeRecords.time_of(side, on), "done": false})
		_next += _loop
		_round += 1
	var gone := 0
	while not steps.is_empty() and float(steps[0].at) < seconds - NEAR:
		if not steps[0].done:
			gone += 1
			missed += 1
			streak = 0
			_went_by = steps[0]
		steps.pop_front()
	return gone


## A foot comes down. Returns how good it was, from 0 to 1, or -1 when no such step was due.
func step(to: int, seconds: float) -> float:
	var best: Dictionary = {}
	for due: Dictionary in steps:
		if due.to == to and not due.done and absf(float(due.at) - seconds) <= NEAR and (best.is_empty() or absf(float(due.at) - seconds) < absf(float(best.at) - seconds)):
			best = due
	if best.is_empty():
		fault = ""
		if not _went_by.is_empty() and _went_by.to == to and seconds - float(_went_by.at) < NEAR_MISS:
			fault = "Too late"
		elif steps.any(func(due: Dictionary) -> bool: return due.to == to and not due.done and float(due.at) > seconds and float(due.at) - seconds < NEAR_MISS):
			fault = "Too early"
		return -1.0
	best.done = true
	hits += 1
	streak += 1
	var off := absf(float(best.at) - seconds)
	if off <= SHARP:
		sharp += 1
	return 1.0 - 0.6 * off / NEAR


## How much of the dance so far was danced, from 0 to 1.
func share() -> float:
	return float(hits) / maxi(hits + missed, 1)


## Nobody is ever told they were bad.
static func praise(part: float) -> String:
	if part >= 0.9:
		return "Perfect."
	if part >= 0.7:
		return "Very good."
	if part >= 0.45:
		return "Good."
	if part >= 0.2:
		return "Getting there."
	return "Watch the footprints."
