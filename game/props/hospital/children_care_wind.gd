class_name HospitalChildrenCareWind
extends HospitalChildrenCare
## The duck has run down. Eight half turns of the key, and then he shows what he can do.

const TURNS := 8

var turns := 0
var _is_turning := false


func begin() -> void:
	toy.rotation.y = -0.45 # The key toward whoever winds it.


func hint() -> String:
	return "Click or [E]  Turn the key"


func press(down: bool, _by_hand: bool) -> void:
	if down and not _is_turning and turns < TURNS:
		wind()


func wind() -> void:
	_is_turning = true
	var key := toy.parts["key"]
	sound(P + "ratchet", key.position, -5.0, 0.86 + turns * 0.035)
	var tween := create_tween()
	tween.tween_property(key, "rotation:x", key.rotation.x + PI, 0.34).set_trans(Tween.TRANS_SINE)
	await tween.finished
	turns += 1
	toy.beat(turns * 0.28)
	if turns == 3:
		say("A tick. Then, after some thought, another.")
	_is_turning = false
	if turns == TURNS:
		await _parade()
		finish(String(HospitalChildrenToy.about("duck").fits))


func tick(delta: float) -> void:
	toy.tick(delta)


## Across the table and back, on tin feet.
func _parade() -> void:
	_is_turning = true
	sound(P + "quack", Vector3(0, 0.25, 0.1), -2.0)
	var walk := create_tween()
	walk.tween_method(_waddle, 0.0, 1.0, 5.0)
	await walk.finished
	toy.transform = Transform3D.IDENTITY
	sound(P + "quack", Vector3(0, 0.25, 0.1), -2.0, 1.1)


func _waddle(t: float) -> void:
	var angle := t * TAU
	var before := sin((t - 0.004) * 5.0 * TAU)
	var beat := sin(t * 5.0 * TAU)
	toy.position = Vector3(sin(angle) * 0.3, 0.004 * absf(cos(t * 5.0 * TAU)), sin(angle * 2.0) * 0.07)
	toy.rotation = Vector3(0, atan2(cos(angle) * 0.3, cos(angle * 2.0) * 0.14), beat * 0.13)
	toy.parts["foot_l"].rotation.x = beat * 0.5
	toy.parts["foot_r"].rotation.x = -beat * 0.5
	if signf(before) != signf(beat):
		sound(P + "tin_step", toy.position, -10.0, 1.0 + 0.08 * signf(beat))
	if t >= 1.0:
		toy.parts["foot_l"].rotation.x = 0.0
		toy.parts["foot_r"].rotation.x = 0.0
