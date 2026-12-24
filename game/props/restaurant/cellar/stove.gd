class_name RestCellarStove
extends Prop
## The staff's iron stove, with a coffee pot on it that is always just made.

const POT := Vector3(-0.08, 0.86, 0.02)

var open := false

var _door: Node3D
var _use: Interactable
var _coals: Node3D
var _fire: AudioStreamPlayer3D
var _pot: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_door = pivot(Vector3(-0.13, 0.42, 0.232))
	rounded(Vector3(0.26, 0.24, 0.02), 0.006, Vector3(0.13, 0, 0), "#232427 r0.5 m0.5", _door)
	for i: int in 3: # Mica panes, lit from behind.
		box(Vector3(0.05, 0.14, 0.004), Vector3(0.06 + i * 0.07, 0.01, 0.0095), "#ff9a4e r0.5 g0.9", _door)
	ball(0.012, Vector3(0.235, 0, 0.024), "#b08a45 r0.34 m0.85", _door)
	_use = handle("", Vector3(0.28, 0.26, 0.08), Vector3(0.13, 0, 0.02), func(_player: Player) -> void: _swing(not open), _door)
	_coals = pivot(Vector3(0, 0.33, 0.1))
	for i: int in 14:
		var coal := ball(0.032 + 0.008 * (i % 3), Vector3(sin(i * 2.4) * 0.08 * (i % 4) / 2.0, 0.01 * (i % 5), 0.05 + cos(i * 2.4) * 0.04), "#ff6a24 r0.9 g1.6" if i % 3 else "#3a1a10 r0.95", _coals)
		coal.scale.y = 0.7
	_fire = loop("loop_fire", Vector3(0, 0.4, 0.1), -14.0, 7.0)
	_pot = pivot(POT)
	var enamel := "#1f6468 r0.25"
	RestCellarThings.turned(_pot, [Vector2(0, 0), Vector2(0.075, 0), Vector2(0.078, 0.01), Vector2(0.052, 0.16), Vector2(0.05, 0.165), Vector2(0.02, 0.182), Vector2(0, 0.184)], enamel)
	ball(0.011, Vector3(0, 0.192, 0), "#b08a45 r0.34 m0.85", _pot)
	tube([Vector3(0.062, 0.07, 0), Vector3(0.1, 0.1, 0), Vector3(0.115, 0.155, 0)] as Array[Vector3], 0.012, enamel, _pot)
	tube([Vector3(-0.056, 0.14, 0), Vector3(-0.11, 0.14, 0), Vector3(-0.112, 0.07, 0), Vector3(-0.068, 0.045, 0)] as Array[Vector3], 0.007, enamel, _pot)
	handle("Pour a coffee", Vector3(0.24, 0.22, 0.18), POT + Vector3(0, 0.1, 0), _pour)
	_swing(false, true)


func _swing(now: bool, instant := false) -> void:
	open = now
	_use.prompt = "Shut the stove" if now else "Open the stove"
	_coals.visible = now
	if instant:
		_door.rotation.y = -1.9 if now else 0.0
	else:
		sound("moby_chapel_stove_door", _door.position, -10.0)
		create_tween().tween_property(_door, ^"rotation:y", -1.9 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	if now:
		_fire.play()
	else:
		_fire.stop()


func _pour(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_pot, ^"position", POT + Vector3(0, 0.08, 0.06), 0.3)
	tween.parallel().tween_property(_pot, ^"rotation:z", -0.7, 0.3)
	tween.tween_callback(sound.bind("hotel_pour", POT, -8.0, 0.9))
	tween.tween_interval(0.8)
	tween.tween_callback(func() -> void:
		_busy = false
		Hands.of(player).take(_cup()))
	tween.tween_property(_pot, ^"position", POT, 0.3)
	tween.parallel().tween_property(_pot, ^"rotation:z", 0.0, 0.3)


func _cup() -> Held:
	var held := Held.new(&"coffee", "Cup of coffee", Vector3(0.1, 0.07, 0.1))
	RestCellarThings.turned(held, [Vector2(0.018, 0), Vector2(0.028, 0.008), Vector2(0.038, 0.06), Vector2(0.036, 0.061), Vector2(0.026, 0.012), Vector2(0, 0.01)], "#efeadd r0.22")
	RestCellarThings.turned(held, [Vector2(0.0384, 0.052), Vector2(0.039, 0.058)], "#1f6468 r0.35")
	var coffee := RestCellarThings.turned(held, [Vector2(0.034, 0.05), Vector2(0, 0.0502)], "#1c0f08 r0.12")
	RestCellarThings.meshed(held, Shapes.tube(PackedVector3Array([Vector3(0.034, 0.05, 0), Vector3(0.058, 0.046, 0), Vector3(0.056, 0.022, 0), Vector3(0.031, 0.02, 0)]), 0.004, Blocks.material("#efeadd r0.22"), 6))
	held.pose = Transform3D(Basis(Vector3.UP, -0.5), Vector3(0.2, -0.24, -0.45))
	held.data = {"left": 3}
	held.verb = "Drink"
	held.on_use = func(by: Player) -> void:
		var left := int(held.data.left) - 1
		held.data["left"] = left
		Sounds.play(held, "penthouse_sip", Vector3.ZERO, -8.0)
		coffee.position.y -= 0.009
		Captions.say(held, ["Grounds. They have settled into an M.", "Strong enough to hold the spoon.", "Hot, black, and just made. By whom?"][clampi(left, 0, 2)])
		if left <= 0:
			coffee.visible = false
			held.verb = ""
			held.title = "Empty cup"
			held.on_use = Callable()
			Hands.of(by).describe()
	return held


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	_swing(bool(state), true)
