class_name DinerShowSpeaker
extends Node3D
## Anything the film can be heard from: a speaker from a post on the lot, or the
## monitor in the booth. DinerShow asks each how loud it is.

const GROUP := &"diner_show_speakers"
const STEPS: Array[float] = [0.0, 0.3, 0.6, 1.0]

## Which of the STEPS its knob stands at.
var knob := 0
## Share of the film's sound that comes through.
var clear := 1.0
## True for a speaker on the lot's amplifier.
var on_lot := true


func _enter_tree() -> void:
	add_to_group(GROUP)


func loudness() -> float:
	var show := DinerShow.of(self)
	return STEPS[knob] * clear * (show.lot_gain if on_lot and show != null else 1.0)


func turn() -> void:
	knob = (knob + 1) % STEPS.size()


func words_for_knob() -> String:
	return ["Turn it on", "Turn it up", "Turn it all the way up", "Turn it off"][knob]
