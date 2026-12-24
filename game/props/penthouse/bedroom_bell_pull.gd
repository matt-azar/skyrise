extends PenthouseRoom
## An embroidered pull beside the bed. It rings, somewhere far below, and now and
## then the house answers.

var _band: Node3D
var _times := 0
var _busy := false
var _voice: Voice


func _ready() -> void:
	_band = pivot(Vector3(0, 2.62, 0.06))
	rounded(Vector3(0.075, 1.35, 0.008), 0.003, Vector3(0, -0.69, 0), "pent_rust", _band)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.004, 1.33, 0.002), Vector3(side * 0.03, -0.69, 0.005), "pent_brass", _band)
	for i: int in 9:
		var mark := box(Vector3(0.022, 0.022, 0.002), Vector3(0, -0.12 - i * 0.14, 0.005), "pent_brass" if i % 2 else "pent_cream", _band)
		mark.rotation.z = PI / 4.0
	lathe([Vector2(0.004, -1.52), Vector2(0.03, -1.51), Vector2(0.024, -1.42), Vector2(0.03, -1.41), Vector2(0.016, -1.37), Vector2(0.0, -1.36)], Vector3.ZERO, "pent_brass", _band)
	merge_parts(_band)
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0), -9.0)
	handle("Ring the bell", Vector3(0.16, 0.8, 0.1), Vector3(0, 1.4, 0.07), _pull)


func _pull(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	_times += 1
	sound(S + "bell_near", Vector3(0, 2.6, 0), -8.0)
	var tug := create_tween()
	tug.tween_property(_band, "position:y", 2.55, 0.16)
	tug.tween_property(_band, "position:y", 2.62, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# Two storeys down and across the house.
	if await pause(1.1):
		sound(S + "bell_far", Vector3(-9, -4, 9), 4.0)
	if not await pause(3.0):
		return
	match _times:
		1:
			Captions.say(self, "Far below, a bell. Then the quiet, listening.")
		3:
			_voice.speak("penthouse_bedroom/on_the_way")
		5:
			sound(S + "bell_far", Vector3(-9, -4, 9), 0.0, 0.94)
			Captions.say(self, "It rings again, by itself, politely.")
		8:
			_voice.speak("penthouse_bedroom/two_places")
	_busy = false
