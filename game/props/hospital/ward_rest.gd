class_name HospitalWardRest
extends Node3D
## Lying in bed 7: the choice to close your eyes, what is seen behind them, and what
## the chart says about it. It is made when the visitor lies down and goes when they
## get up.

const WAKES_FROM := 3.0 ## Seconds before a key wakes anybody.
const DREAM := 27.0 ## Seconds of the whole dream.
const NAP := 11.0

var bed: HospitalWardBed
var asleep := false
var slept := 0.0
var last := "" ## The latest result.

var _eyes: Interactable
var _dream: HospitalWardDream
var _over: CanvasLayer
var _player: Player


func _ready() -> void:
	_eyes = bed.handle("Close your eyes", Vector3(3.0, 2.2, 0.05), Vector3(0, 1.5, 0.62), _close, self)


## Someone is lying here, or this would be gone.
func _process(delta: float) -> void:
	if not asleep:
		if bed.sleeper() == null:
			queue_free()
		return
	slept += delta
	_dream.at = slept
	_dream.queue_redraw()
	var woken := slept > WAKES_FROM and (Input.is_action_just_pressed(&"fire") or Input.is_action_just_pressed(&"interact")
			or Input.is_action_just_pressed(&"leave") or Input.get_vector(&"left", &"right", &"forward", &"back").length() > 0.5)
	if woken or slept > DREAM:
		_wake()


func _close(player: Player) -> void:
	if asleep:
		return
	_player = player
	asleep = true
	slept = 0.0
	player.frozen = true
	HotelParts.allow(_eyes, false)
	_over = CanvasLayer.new()
	_over.layer = 0 # Under the captions.
	_dream = HospitalWardDream.new()
	_dream.length = DREAM
	_over.add_child(_dream)
	add_child(_over)
	bed.sound("hospital_ward_dream", Vector3(0, 1.0, -0.6), -8.0 if not bed.has_music() else -20.0)
	player.hint_changed.emit("")


func _wake() -> void:
	asleep = false
	set_process(false)
	last = result(slept, bed.raised, bed.has_music())
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.record("rest", last)
		hospital.tell(&"tested", {"test": "rest"})
	var now := hospital.clock_time() if hospital != null else "4:12"
	if slept < NAP:
		Captions.say(self, "You open your eyes. It is %s." % now)
	elif slept < DREAM:
		Captions.say(self, "It is %s. It was %s when you lay down." % [now, now], 4.5)
	else:
		Captions.say(self, "You slept eight hours. It is %s. Somebody has straightened the blanket." % now, 6.0)
		bed.dress(true)
	var opening := create_tween()
	opening.tween_property(_dream, ^"modulate:a", 0.0, 2.2).set_trans(Tween.TRANS_SINE)
	await opening.finished
	_over.queue_free()
	_player.frozen = false
	HotelParts.allow(_eyes, true)
	set_process(true)


## What goes on the chart, by how long and how the visitor lay. At most 60 letters.
static func result(seconds: float, raised: int, music: bool) -> String:
	if seconds < NAP:
		return "Rested the eyes. The rest of them kept watch"
	if seconds < DREAM:
		if music:
			return "Slept lightly, to music. One foot kept time"
		if raised >= 2:
			return "Slept sitting up, like someone expecting news"
		return "Slept a little. Turned over once, politely"
	if music:
		return "Slept eight hours to a waltz. It is still four"
	if raised >= 2:
		return "Slept eight hours sitting up. Excellent posture"
	return "Slept eight hours in one. Snored in a pleasant key"


func _exit_tree() -> void:
	if asleep and is_instance_valid(_player):
		_player.frozen = false
