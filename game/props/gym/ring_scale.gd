extends GymRingProp
## A doctor's scale. It weighs whoever steps on it, and what they carry.

const POUNDS := 167.0

var _beam: Node3D
var _big: Node3D
var _small: Node3D


func _ready() -> void:
	_beam = pivot(Vector3(0, 1.39, 0.0))
	box(Vector3(0.42, 0.028, 0.012), Vector3(0.02, 0, 0.03), "#f1ece0 r0.5", _beam)
	box(Vector3(0.42, 0.012, 0.014), Vector3(0.02, -0.03, 0.03), "chrome", _beam)
	for i: int in 13:
		box(Vector3(0.002, 0.012 if i % 2 == 0 else 0.007, 0.001), Vector3(-0.16 + i * 0.03, 0.004, 0.0365), "#1c2b4a r0.6", _beam)
	_big = pivot(Vector3(-0.15, -0.045, 0.034), _beam)
	rounded(Vector3(0.036, 0.05, 0.034), 0.006, Vector3.ZERO, "#e4572e r0.4", _big)
	_small = pivot(Vector3(-0.15, 0.022, 0.034), _beam)
	rounded(Vector3(0.018, 0.024, 0.026), 0.004, Vector3.ZERO, "chrome", _small)
	_beam.rotation.z = 0.06
	handle("Weigh yourself", Vector3(0.5, 0.9, 0.3), Vector3(0, 1.1, 0.02), func(by: Player) -> void: weigh(by))


func weigh(by: Player) -> void:
	var held := Hands.of(by).item
	var pounds := POUNDS + (held.mass * 2.2 if held != null else 0.0)
	Facts.put("gym.weight", pounds)
	sound(S + "scale", Vector3(0, 1.4, 0), -4.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_big, "position:x", 0.05, 0.35)
	tween.tween_property(_small, "position:x", -0.15 + fmod(pounds, 50.0) * 0.0072, 0.45)
	for swing: float in [-0.05, 0.03, -0.015, 0.0]:
		tween.tween_property(_beam, "rotation:z", swing, 0.28)
	await tween.finished
	var words_now := "%d pounds, with shoes. Middleweight, without." % roundi(pounds)
	if held != null:
		words_now = "%d pounds, with shoes and the %s." % [roundi(pounds), held.title.to_lower()]
	tell(words_now, 4.0)
	GymClub.tell(self, &"weighed", {"pounds": pounds})
	await get_tree().create_timer(3.0).timeout
	var back := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	back.tween_property(_big, "position:x", -0.15, 0.6)
	back.tween_property(_small, "position:x", -0.15, 0.6)
	back.tween_property(_beam, "rotation:z", 0.06, 0.6)
