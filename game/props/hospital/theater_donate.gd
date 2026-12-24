extends Prop
## A penny machine for the hospital's fund. A coin rolls down, and a small tin patient
## who cannot sleep lies down, and the lamp by the bed goes out. When nobody looks, he
## sits up again.

const LAMP_ON := "#ffd890 r0.4 g2.0"
const LAMP_OFF := "#6a5a40 r0.5"

var coins := 0
var is_asleep := false

var _sleeper: Node3D
var _coin: MeshInstance3D
var _bulb: MeshInstance3D
var _slot: Interactable
var _count: Label3D
var _busy := false


func _ready() -> void:
	remember()
	_sleeper = pivot(Vector3(-0.055, 1.165, 0.0))
	rounded(Vector3(0.05, 0.075, 0.035), 0.014, Vector3(0, 0.045, 0), "#7a8cc8 r0.5", _sleeper)
	ball(0.021, Vector3(0, 0.103, 0), "#e8c8a0 r0.5", _sleeper)
	lathe([Vector2(0.022, 0), Vector2(0.02, 0.014), Vector2(0.004, 0.05), Vector2(0, 0.052)], Vector3(0, 0.108, 0), "#d8402a r0.6", _sleeper).rotation.z = 0.35
	for side: float in [-1.0, 1.0]:
		ball(0.0028, Vector3(0.018, 0.106, side * 0.008), "#1c1a19 r0.4", _sleeper)
	_bulb = ball(0.013, Vector3(-0.135, 1.262, -0.03), LAMP_ON)
	_bulb.visibility_range_end = 0.0
	_coin = cylinder(0.016, 0.004, Vector3.ZERO, "#c08a3a r0.25 m0.9")
	_coin.rotation.x = PI / 2.0
	_coin.hide()
	_count = words("0", 0.028, Vector3(0.0, 0.992, 0.147), Color("2a1c08"), "typed")
	_count.visibility_range_end = 5.0
	_slot = handle("Give a coin", Vector3(0.42, 0.5, 0.32), Vector3(0, 1.2, 0), _give)
	_show()


func _give(_by: Player) -> void:
	if _busy:
		return
	_busy = true
	coins += 1
	sound("hotel_coin", Vector3(0.14, 1.4, 0), -10.0)
	_coin.show()
	var tween := create_tween()
	var path: Array[Vector3] = [Vector3(0.15, 1.40, 0.1), Vector3(0.15, 1.36, 0.1), Vector3(-0.13, 1.325, 0.1), Vector3(-0.13, 1.29, 0.1), Vector3(0.13, 1.255, 0.1), Vector3(0.13, 1.1, 0.1)]
	_coin.position = path[0]
	for i: int in range(1, path.size()):
		var next := path[i]
		tween.tween_property(_coin, ^"position", next, 0.7 if i % 2 == 0 else 0.13).set_trans(Tween.TRANS_QUAD if i % 2 == 0 else Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		_coin.hide()
		_show()
		sound("clink", Vector3(0.1, 1.0, 0), -14.0, 1.3))
	if is_asleep:
		tween.tween_callback(func() -> void: Captions.say(self, "He is asleep already. It goes to the lamps."))
	else:
		tween.tween_property(_sleeper, ^"rotation:z", PI / 2.0, 0.9).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(func() -> void:
			is_asleep = true
			sound("click", Vector3(-0.1, 1.2, 0), -14.0, 1.4)
			_show())
		tween.tween_interval(0.5)
		tween.tween_callback(func() -> void: Captions.say(self, "Thank you. That is one night."))
	tween.tween_callback(func() -> void:
		_busy = false
		_wait())


## He sits up when nobody is looking.
func _wait() -> void:
	var hospital := Hospital.of(self)
	if hospital == null or not is_asleep:
		return
	await get_tree().create_timer(25.0, false).timeout
	hospital.when_unseen(self, Vector3(0, 1.2, 0), func() -> void:
		if not _busy:
			is_asleep = false
			_show())


func _show() -> void:
	_count.text = "%05d" % (41388 + coins)
	_sleeper.rotation.z = PI / 2.0 if is_asleep else 0.0
	_bulb.mesh.surface_set_material(0, Blocks.material(LAMP_OFF if is_asleep else LAMP_ON))


func capture() -> Variant:
	return coins


func restore(state: Variant) -> void:
	coins = int(state)
	_show()
