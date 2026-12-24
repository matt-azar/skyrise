extends GymRingProp
## The spit bucket and a corner man's bottle.

const SAID: Array[String] = ["Dead center.", "Rim. It counts.", "Rooster says you spit like a dentist."]

var _times := 0
var _bottle: Node3D
var _busy := false


func _ready() -> void:
	_bottle = pivot(Vector3(0.26, 0, 0.02))
	lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.01), Vector2(0.036, 0.13), Vector2(0.028, 0.16), Vector2(0.018, 0.17), Vector2(0, 0.172)], Vector3.ZERO, "#dfeef5 r0.2", _bottle)
	lathe([Vector2(0.0365, 0.05), Vector2(0.037, 0.052), Vector2(0.037, 0.09), Vector2(0.0365, 0.092)], Vector3.ZERO, "#e4572e r0.5", _bottle)
	tube([Vector3(0, 0.17, 0), Vector3(0, 0.215, 0), Vector3(0.012, 0.235, 0)], 0.004, "#f1ece0 r0.5", _bottle)
	handle("Spit", Vector3(0.32, 0.3, 0.32), Vector3(0, 0.15, 0), func(_by: Player) -> void:
		sound(S + "spit", Vector3(0, 0.2, 0), -4.0)
		await get_tree().create_timer(0.5).timeout
		tell(SAID[_times % SAID.size()], 2.2)
		_times += 1)
	handle("Drink from the corner bottle", Vector3(0.1, 0.26, 0.1), Vector3(0.26, 0.12, 0.02), _drink)


func _drink(by: Player) -> void:
	if _busy:
		return
	_busy = true
	var mouth := to_local(by.camera.global_position - by.camera.global_basis.z * 0.2 - Vector3.UP * 0.12)
	var home := _bottle.position
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_bottle, "position", mouth, 0.35)
	tween.parallel().tween_property(_bottle, "rotation:z", 0.9, 0.35)
	tween.tween_callback(func() -> void: sound("glug", mouth, -6.0))
	tween.tween_interval(0.9)
	tween.tween_property(_bottle, "position", home, 0.4)
	tween.parallel().tween_property(_bottle, "rotation:z", 0.0, 0.4)
	tween.tween_callback(func() -> void: _busy = false)
