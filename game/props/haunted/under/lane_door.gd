class_name HauntedLaneDoor
extends HauntedProp
## The last front door on Merrow Lane, sixty-five floors up and underground. It
## has a knocker, and a woman answers through the door.

const LINES: Array[String] = ["one", "two", "three", "four"]

var knocks := 0

var _voice: Voice
var _knocker: Node3D
var _busy := false


func _ready() -> void:
	_knocker = pivot(Vector3(0.2, 1.62, 0.13))
	ball(0.018, Vector3.ZERO, "haunted_brass", _knocker)
	tube([Vector3(-0.012, 0, 0.01), Vector3(-0.045, -0.05, 0.014), Vector3(-0.03, -0.11, 0.014), Vector3(0.03, -0.11, 0.014), Vector3(0.045, -0.05, 0.014), Vector3(0.012, 0, 0.01)], 0.007, "haunted_brass", _knocker)
	words("65", 0.13, Vector3(0.2, 2.09, 0.126), Color("2a2018"), "serif_bold")
	_voice = Voice.add_to(self, Vector3(0.2, 1.5, -0.2), -2.0)
	handle("Knock", Vector3(0.4, 0.5, 0.14), Vector3(0.2, 1.55, 0.16), func(_by: Player) -> void: knock())
	handle("Try the door", Vector3(0.2, 0.3, 0.14), Vector3(0.6, 1.18, 0.16), func(_by: Player) -> void:
		sound("bowling_locked", Vector3(0.6, 1.18, 0.1), -8.0)
		Captions.say(self, "It is locked from the inside."))


func knock() -> void:
	if _busy:
		return
	_busy = true
	sound("haunted_under_knocker", _knocker.position, -2.0)
	for i: int in 3:
		var tap := create_tween()
		tap.tween_property(_knocker, ^"rotation:x", -0.5, 0.1)
		tap.tween_property(_knocker, ^"rotation:x", 0.0, 0.08)
		await get_tree().create_timer(0.28).timeout
	await get_tree().create_timer(1.6).timeout
	_voice.speak("haunted_under/door_" + LINES[knocks % LINES.size()])
	knocks += 1
	fact("haunted_lane_door")
	_busy = false
