class_name DirectorHeadset
extends Node3D
## A headset on a camera. Somebody in it murmurs, and now and then gives a cue.

const CUES := "tv_cameras/"
const SHARED: Array[String] = ["stand_by", "hold_there", "nobody_move", "drift", "wait_for_it", "empty_chair", "still_rolling"]
const OWN: Array[String] = ["one_ready", "two_ready", "three_ready"]
const PRAISE: Array[String] = ["praise_1", "praise_2", "praise_3"]

var _murmur: AudioStreamPlayer3D
var _voice: Voice
var _next := 0
var _attended := false
var _wait := 0.0


static func make(prop: Prop, number: int, at: Vector3, parent: Node3D) -> DirectorHeadset:
	var headset := DirectorHeadset.new()
	headset.name = "Headset"
	headset.position = at
	parent.add_child(headset)
	headset._murmur = prop.loop("loop_tv_murmur", Vector3.ZERO, -27.0, 3.5, headset)
	headset._voice = Voice.add_to(headset, Vector3.ZERO, -8.0)
	headset._voice.unit_size = 1.2
	headset._voice.earshot = 2.4
	prop.handle("Listen to the headset", Vector3(0.1, 0.32, 0.3), Vector3(-0.04, -0.06, 0), func(_player: Player) -> void: headset.cue(number), headset)
	headset._murmur.play(randf() * 6.0)
	return headset


## Says the next thing. The operator's own camera is mentioned first.
func cue(number: int) -> void:
	if _voice.is_speaking():
		return
	var line := OWN[clampi(number - 1, 0, 2)]
	if _next % (SHARED.size() + 1) > 0:
		line = SHARED[(_next + number * 2) % SHARED.size()]
	_voice.speak(CUES + line)
	_next += 1


## While someone operates the camera the director talks to them, sparingly.
func attend(now: bool) -> void:
	_attended = now
	_wait = randf_range(9.0, 14.0)


func praise() -> void:
	if not _voice.is_speaking():
		_voice.speak(CUES + PRAISE[_next % PRAISE.size()])
		_next += 1
		_wait = randf_range(35.0, 60.0)


func _process(delta: float) -> void:
	# The murmur stops for words, as if the same person were speaking.
	_murmur.volume_db = move_toward(_murmur.volume_db, -60.0 if _voice.is_speaking() else -27.0, delta * 90.0)
	if not _attended:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(35.0, 60.0)
		if not _voice.is_speaking():
			_voice.speak(CUES + SHARED[_next % SHARED.size()])
			_next += 1
