class_name MoonLabProbe
extends Prop
## Prospector 4, which came down here in 1966 to see whether anybody could. Its camera has nothing left to
## look at but whoever comes by. The laboratory's receiver prints what it saw last.

const NECK := Vector3(0.46, 1.5, 0.98)
const SEES := 60.0

## For the receiver, in MoonBase.memory.
const SEEN := "probe_seen"
const CLEAN := "probe_clean"

var _head: Node3D
var _eye: Node3D
var _lid: Node3D
var _servo: AudioStreamPlayer3D
var _wait := 0.0
var _blink := 3.0
var _way := Vector2(0.4, -0.1)
var _handle: Interactable


func _ready() -> void:
	tube([Vector3(0.46, 1.1, 0.96), NECK + Vector3(0, -0.08, 0)], 0.022, "#b4b9bb r0.38 m0.75")
	lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.085, 0.015), Vector2(0.085, 0.05), Vector2(0.06, 0.06), Vector2(0, 0.06)], NECK + Vector3(0, -0.09, 0), "#dfe2dc r0.45")
	_head = pivot(NECK)
	lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.08, 0.01), Vector2(0.08, 0.11), Vector2(0.06, 0.13), Vector2(0, 0.13)], Vector3(0, -0.03, 0), "#dfe2dc r0.45", _head)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.025, 0.2, 0.09), 0.01, Vector3(side * 0.125, 0.16, 0), "#b4b9bb r0.38 m0.75", _head)
	rounded(Vector3(0.27, 0.025, 0.09), 0.01, Vector3(0, 0.075, 0), "#b4b9bb r0.38 m0.75", _head)
	_eye = pivot(Vector3(0, 0.19, 0), _head) # Looks along its own -Z.
	rounded(Vector3(0.21, 0.19, 0.24), 0.045, Vector3(0, 0, 0.02), "#dfe2dc r0.45", _eye)
	var barrel := lathe([Vector2(0.062, 0), Vector2(0.074, 0), Vector2(0.076, 0.09), Vector2(0.07, 0.1), Vector2(0.062, 0.085), Vector2(0.058, 0.02)], Vector3(0, 0, -0.09), "#2a2d2e r0.5", _eye)
	barrel.rotation.x = -PI / 2.0
	ball(0.058, Vector3(0, 0, -0.105), "#0a1016 r0.03 m0.3", _eye).scale = Vector3(1, 1, 0.5)
	ball(0.012, Vector3(-0.02, 0.022, -0.133), "#e8f2f6 r0.1 g0.6", _eye)
	_lid = pivot(Vector3(0, 0.0, -0.095), _eye)
	cylinder(0.062, 0.006, Vector3.ZERO, "#8b9194 r0.4 m0.7", _lid).rotation.x = PI / 2.0
	_lid.hide()
	rounded(Vector3(0.23, 0.02, 0.16), 0.008, Vector3(0, 0.105, -0.07), "#d2571e r0.5", _eye)
	words("PROSPECTOR 4", 0.05, Vector3(0.46, 1.095, 0.26), Color("2a2d2e"), "sign").rotation = Vector3(-PI / 2.0, PI / 3.0, 0)
	words("1966", 0.045, Vector3(-0.46, 1.035, 0.24), Color("2a2d2e"), "sign").rotation = Vector3(-PI / 2.0, -PI / 3.0, 0)
	_servo = loop("loop_moon_lab_servo", NECK, -10.0, 14.0)
	_handle = handle("Wipe the dust off the lens", Vector3(0.34, 0.4, 0.4), NECK + Vector3(0, 0.15, 0), func(_player: Player) -> void: _wipe())
	MoonBase.outdoors(self)
	_aim(0.0, true)
	FloorManager.when_complete(func() -> void:
		var base := MoonBase.of(self)
		if base != null and base.memory.has(CLEAN):
			_handle.prompt = "Wave")


func eye() -> Vector3:
	return _eye.global_position


func _wipe() -> void:
	var base := MoonBase.of(self)
	if base == null:
		return
	if not base.memory.has(CLEAN):
		base.memory[CLEAN] = true
		_handle.prompt = "Wave"
		Captions.say(self, "Three years of dust. It blinks.")
	else:
		Captions.say(self, "It tips its head. Nobody told it to." if randf() < 0.5 else "The camera waits, in case there is more.")
		var tween := create_tween()
		tween.tween_property(_head, ^"rotation:z", 0.3, 0.4).set_trans(Tween.TRANS_SINE)
		tween.tween_interval(0.7)
		tween.tween_property(_head, ^"rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	_blink = 0.0


func _process(delta: float) -> void:
	_wait -= delta
	var base := MoonBase.of(self)
	if base == null or base.player() == null:
		return
	var who := base.player().camera.global_position
	var away := who.distance_to(_eye.global_position)
	if away > SEES:
		if _servo.playing:
			_servo.stop()
		return
	if base.suited:
		_aim(delta, false)
		if _wait <= 0.0:
			_wait = 0.5
			var feet := base.player().global_position - MoonBase.middle
			base.memory[SEEN] = [snappedf(feet.x, 0.01), snappedf(feet.y, 0.01), snappedf(feet.z, 0.01)]
	_blink -= delta
	_lid.visible = _blink < 0.12
	if _blink < 0.0:
		_blink = randf_range(4.0, 11.0)


## Turns toward the visitor in small jerks, like something that was never meant to last this long.
func _aim(delta: float, at_once: bool) -> void:
	var goal := Vector2(0.9, -0.12)
	var base := MoonBase.of(self)
	if not at_once and base != null:
		var to := to_local(base.player().camera.global_position) - NECK - Vector3(0, 0.19, 0)
		goal = Vector2(atan2(-to.x, -to.z), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.9, 0.9))
	var off := angle_difference(_way.x, goal.x)
	var speed := 1.1 if absf(off) > 0.06 else 0.0
	_way.x += clampf(off, -speed * delta, speed * delta)
	_way.y = move_toward(_way.y, goal.y, delta * 0.6)
	if at_once:
		_way = goal
	_head.rotation.y = snappedf(_way.x, 0.02)
	_eye.rotation.x = _way.y
	var is_moving := speed > 0.0
	if is_moving != _servo.playing:
		_servo.playing = is_moving
