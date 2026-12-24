class_name HauntedFourPoster
extends HauntedSleepBed
## The bed Adelaide died in. Its curtains draw. Lie in it and the covers slide
## off by themselves, slowly, as often as they are pulled back up. With the
## curtains shut somebody sits down on the end.

const HIGH := 2.42
const DROP := 2.36

var drawn_shut: Array[bool] = [false, false]

var _halves: Array[Node3D] = []
var _uses: Array[Interactable] = []
var _pull: Interactable
var _voice: Voice
var _lain := 0.0
var _slides := 0
var _sat := false
var _sitter_left := 0.0


func _ready() -> void:
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var half := pivot(Vector3(side * (width / 2.0 + 0.065), HIGH, -LONG / 2.0 + 0.02))
		half.rotation.y = -PI / 2.0
		part(pleated(1.0, DROP, 9, 0.026, cloth("haunted_velvet_plum")), Vector3.ZERO, half)
		_halves.append(half)
		_uses.append(handle("", Vector3(0.1, 1.9, 0.3), Vector3.ZERO, func(_player: Player) -> void: draw_curtain(i, not drawn_shut[i])))
		draw_curtain(i, false, true)
	_voice = Voice.add_to(self, Vector3(0, 1.0, 1.2))
	super()
	_pull = handle("Pull up the covers", Vector3(width, 0.12, 0.7), Vector3(0, top + 0.06, 0.62), func(_player: Player) -> void:
		draw_up(1.0)
		sound("hotel_sheets", Vector3(0, top, 0), -8.0, 0.92)
		_lain = 0.0)
	allow(_pull, false)


func capture() -> Variant:
	return {"up": up, "shut": drawn_shut.duplicate()}


func restore(state: Variant) -> void:
	super((state as Dictionary).up)
	for i: int in 2:
		draw_curtain(i, bool((state as Dictionary).shut[i]), true)


func draw_curtain(which: int, now: bool, instant := false) -> void:
	drawn_shut[which] = now
	_uses[which].prompt = "Open the bed curtain" if now else "Draw the bed curtain"
	_uses[which].position = Vector3(_halves[which].position.x, 1.2, 0.86 if now else -LONG / 2.0 + 0.16)
	var goal := LONG - 0.02 if now else 0.3
	if instant:
		_halves[which].scale.x = goal
		return
	sound("hotel_curtain", _halves[which].position, -10.0, 0.85)
	create_tween().tween_property(_halves[which], "scale:x", goal, 1.0).set_trans(Tween.TRANS_SINE)


func _on_lie_down(_player: Player) -> void:
	_lain = 0.0
	_sat = false
	allow(_pull, true)
	if up < 0.9:
		draw_up(1.0, 1.4)


func _lying(delta: float) -> void:
	_lain += delta
	if _lain > 6.0 and up > 0.95 and (_tween == null or not _tween.is_running()):
		_slides += 1
		_lain = 0.0
		if _slides > 2 and house() != null and not house().is_rested("adelaide"):
			_voice.speak(VOICES + "window")
		draw_up(0.0, 6.5) # Toward the foot, by nobody.
		sound("hotel_sheets", Vector3(0, top, 0.9), -20.0, 0.5)
	if _sitter_left > 0.0:
		_sitter_left -= delta
		if _sitter_left <= 0.0:
			_dip(0.0)
	elif not _sat and _lain > 4.0 and drawn_shut[0] and drawn_shut[1]:
		_sat = true
		_dip(-0.03)
		if is_restless():
			Captions.say(self, "Somebody sits down on the end of the bed.")
			_sitter_left = 14.0
		else:
			Captions.say(self, "The bed settles. It is an old bed.")
			_sitter_left = 1.0


func _on_rise() -> void:
	allow(_pull, false)
	_sitter_left = 0.0
	_dip(0.0)


## Tips the mattress, and whoever lies on it, a little toward the foot.
func _dip(to: float) -> void:
	if to != 0.0 or not is_equal_approx(_seats[0].position.y, top - 0.42):
		sound(A + "dip", Vector3(0, top, 0.9), -5.0, 1.0 if to < 0.0 else 1.2)
	for seat: Seat in _seats:
		create_tween().tween_property(seat, "position:y", top - 0.42 + to, 0.5).set_trans(Tween.TRANS_SINE)
