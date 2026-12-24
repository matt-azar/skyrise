class_name Office80Cue
extends Node
## Plays lines and sounds one after another. Steps are a number of seconds to
## wait, the id of a voice line to say, or something to call.

const BREATH := 0.3
const LINES := "office80_voice/"

var voice: Voice

var _steps: Array = []
var _left := 0.0


static func add_to(parent: Node3D, speaker: Voice) -> Office80Cue:
	var cue := Office80Cue.new()
	cue.name = "Cue"
	cue.voice = speaker
	parent.add_child(cue)
	cue.set_process(false)
	return cue


func add(steps: Array) -> void:
	_steps.append_array(steps)
	set_process(true)


func is_running() -> bool:
	return not _steps.is_empty() or _left > 0.0 or (is_instance_valid(voice) and voice.is_speaking())


## Drops everything still to come and stops talking.
func stop() -> void:
	_steps.clear()
	_left = 0.0
	hold(false)
	if voice.is_speaking():
		voice.quiet()
	set_process(false)


## Stops the clock, in the middle of a word if need be.
func hold(on: bool) -> void:
	voice.stream_paused = on
	voice.set_process(not on)
	set_process(not on and not _steps.is_empty())


## Runs through every step at once without speaking, for tests.
func rush() -> PackedStringArray:
	var lines := PackedStringArray()
	for i: int in 200:
		if _steps.is_empty():
			break
		var step: Variant = _steps.pop_front()
		if step is String:
			lines.append(step)
		elif step is Callable:
			(step as Callable).call()
	_left = 0.0
	return lines


func _process(delta: float) -> void:
	if voice.is_speaking():
		_left = BREATH
		return
	_left -= delta
	while _left <= 0.0:
		_left = 0.0
		if _steps.is_empty():
			set_process(false)
			return
		var step: Variant = _steps.pop_front()
		if step is String:
			voice.speak(LINES + String(step))
			return
		elif step is Callable:
			(step as Callable).call()
		else:
			_left = float(step)
