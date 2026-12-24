class_name MobyWorksCapstan
extends Prop
## The little capstan on the quarter-deck, with a flagon on its head. Leaning on a bar
## walks it round a step.

const BARS := 0.86

var walked := 0
var drunk := 0

var _drum: Node3D
var _flagon: Node3D
var _angle := 0.0
var _busy := false


func _ready() -> void:
	remember()
	_drum = pivot(Vector3.ZERO)
	var mold := MobyWorksMold.new()
	mold.lathe([Vector2(0.27, 0.1), Vector2(0.25, 0.16), Vector2(0.165, 0.3), Vector2(0.16, 0.5), Vector2(0.21, 0.68), Vector2(0.3, 0.7)], Vector3.ZERO, "#4a3524 r0.7", Vector3.ZERO, 24)
	mold.lathe([Vector2(0.29, 0.7), Vector2(0.315, 0.715), Vector2(0.315, 0.9), Vector2(0.295, 0.925), Vector2(0, 0.93)], Vector3.ZERO, "#5b4430 r0.6", Vector3.ZERO, 24)
	for y: float in [0.735, 0.885]:
		mold.lathe([Vector2(0.314, y - 0.014), Vector2(0.32, y - 0.014), Vector2(0.32, y + 0.014), Vector2(0.314, y + 0.014)], Vector3.ZERO, "#8c7038 r0.45 m0.8", Vector3.ZERO, 24)
	for i: int in 6:
		var angle := TAU * i / 6.0
		mold.box(Vector3(0.055, 0.44, 0.06), Vector3(sin(angle) * 0.19, 0.36, cos(angle) * 0.19), "#5f4731 r0.65", Vector3(0, rad_to_deg(angle), 0))
		mold.box(Vector3(0.075, 0.075, 0.02), Vector3(sin(angle + 0.52) * 0.31, 0.81, cos(angle + 0.52) * 0.31), "#0d0a08 r1", Vector3(0, rad_to_deg(angle + 0.52), 0))
		mold.box(Vector3(0.05, 0.05, 0.02), Vector3(sin(angle) * 0.27, 0.08, cos(angle) * 0.27), MobyWorksThings.IRON, Vector3(0, rad_to_deg(angle) + 30, 0))
	# Two bars shipped, one across the other's end.
	for i: int in 2:
		var angle := 0.52 + PI * i
		var way := Vector3(sin(angle), 0, cos(angle))
		mold.tube([way * 0.2 + Vector3(0, 0.81, 0), way * BARS + Vector3(0, 0.81, 0)], 0.028, "#7c6242 r0.5", 8)
	part(mold.mesh(), Vector3.ZERO, _drum)
	# "the heavy charged flagon"
	_flagon = pivot(Vector3(0.05, 0.93, 0.03))
	var pewter := MobyWorksMold.new()
	pewter.lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.078, 0.012), Vector2(0.068, 0.02), Vector2(0.07, 0.03), Vector2(0.05, 0.2), Vector2(0.052, 0.225), Vector2(0.047, 0.225), Vector2(0.045, 0.2), Vector2(0.062, 0.035), Vector2(0, 0.03)], Vector3.ZERO, "#77797b r0.42 m0.8", Vector3.ZERO, 22)
	pewter.lathe([Vector2(0, 0.185), Vector2(0.0465, 0.185)], Vector3.ZERO, "#3a1c0c r0.1", Vector3(0, 0, 0), 18)
	pewter.tube([Vector3(0.05, 0.2, 0), Vector3(0.1, 0.205, 0), Vector3(0.118, 0.15, 0), Vector3(0.1, 0.09, 0), Vector3(0.064, 0.06, 0)], 0.008, "#77797b r0.42 m0.8", 8)
	part(pewter.mesh(), Vector3.ZERO, _flagon)
	handle("Walk the capstan round", Vector3(0.66, 0.3, 0.66), Vector3(0, 0.76, 0), func(_player: Player) -> void: walk())
	handle("Take a short draught", Vector3(0.2, 0.26, 0.18), Vector3(0.07, 1.06, 0.03), func(_player: Player) -> void: drink())


func walk() -> void:
	if _busy:
		return
	_busy = true
	walked += 1
	_angle -= TAU / 6.0
	sound("moby_works_pawl_%d" % (walked % 3), Vector3(0, 0.1, 0), -4.0, 1.25)
	get_tree().create_timer(0.42).timeout.connect(func() -> void: sound("moby_works_pawl_%d" % ((walked + 1) % 3), Vector3(0, 0.1, 0), -5.0, 1.2))
	var step := create_tween()
	step.tween_property(_drum, "rotation:y", _angle, 0.8).set_trans(Tween.TRANS_SINE)
	step.tween_callback(func() -> void:
		_busy = false
		if walked == 6:
			Captions.say(self, "Once round, and nothing made fast to it. Stubb ate his supper off this, the night he had whale."))


func drink() -> void:
	if _busy:
		return
	_busy = true
	drunk += 1
	var home := _flagon.transform
	var sip := create_tween()
	sip.tween_property(_flagon, "position", home.origin + Vector3(0, 0.3, 0), 0.4).set_trans(Tween.TRANS_SINE)
	sip.tween_callback(sound.bind("moby_works_drink", Vector3(0, 1.4, 0), -4.0, 0.95))
	sip.tween_property(_flagon, "rotation:z", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	sip.tween_interval(0.9)
	sip.tween_property(_flagon, "transform", home, 0.6).set_trans(Tween.TRANS_SINE)
	sip.tween_callback(func() -> void:
		_busy = false
		sound("moby_works_clink", Vector3(0, 0.95, 0), -8.0, 0.8)
		Captions.say(self, ["“Short draughts—long swallows, men; ’tis hot as Satan’s hoof.”", "“It spiralizes in ye; forks out at the serpent-snapping eye.”", "“Steward, refill!” Somebody has."][(drunk - 1) % 3]))


func capture() -> Dictionary:
	return {"walked": walked, "drunk": drunk}


func restore(state: Dictionary) -> void:
	walked = int(state.get("walked", walked))
	drunk = int(state.get("drunk", drunk))
	_angle = -TAU / 6.0 * (walked % 6)
	_drum.rotation.y = _angle
