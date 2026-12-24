extends Prop
## A doctor's scale with two sliding weights. It does not tell: the beam has to be
## balanced by hand.

const OWN := 151
const BEAM := Vector3(0, 1.42, -0.16)
const LEFT := -0.2
const RIGHT := 0.24

var big := 0 # Fifties.
var small := 0 # Pounds.

var _station: PropStation
var _beam: Node3D
var _big: MeshInstance3D
var _small: MeshInstance3D
var _tilt := 0.05
var _speed := 0.0
var _load := 0.0
var _repeat := 0.0
var _said := false
var _level_for := 0.0


func _ready() -> void:
	remember()
	_beam = pivot(BEAM)
	var made := BowlingAssembly.new()
	made.box(Vector3(0.52, 0.022, 0.008), Vector3(0.02, 0.028, 0), "#f1ece0 r0.4")
	made.box(Vector3(0.52, 0.018, 0.008), Vector3(0.02, -0.024, 0), "#f1ece0 r0.4")
	made.box(Vector3(0.012, 0.09, 0.012), Vector3(LEFT - 0.045, 0, 0), "#cfd2d6 r0.26 m0.5")
	made.box(Vector3(0.012, 0.09, 0.012), Vector3(RIGHT + 0.045, 0, 0), "#cfd2d6 r0.26 m0.5")
	made.box(Vector3(0.05, 0.004, 0.006), Vector3(RIGHT + 0.075, 0, 0), "#e4572e r0.5")
	made.cylinder(0.02, 0.03, Vector3(LEFT - 0.045, 0, 0), "#cfd2d6 r0.26 m0.5", Vector3(90, 0, 0))
	for i: int in 6:
		made.text(str(i * 50), 0.013, Vector3(_big_at(i), 0.031, 0.0046), "#1c2b4a r0.6", "bold")
	for i: int in range(0, 51):
		var x := _small_at(i)
		made.box(Vector3(0.0009, 0.009 if i % 5 == 0 else 0.005, 0.0004), Vector3(x, -0.0195, 0.0044), "#1c2b4a r0.6")
		if i % 10 == 0:
			made.text(str(i), 0.009, Vector3(x, -0.029, 0.0046), "#1c2b4a r0.6", "bold")
	part(made.build(), Vector3.ZERO, _beam)
	_big = part(_weight_mesh(0.024, 0.052), Vector3.ZERO, _beam)
	_small = part(_weight_mesh(0.012, 0.03), Vector3.ZERO, _beam)
	_station = station("Step on the scale", "[W] [S]  Big weight      [A] [D]  Small weight      [Esc]  Step off", Vector3(0.5, 1.6, 0.6), Vector3(0, 0.85, 0.05), Vector3(0, 1.6, 0.34), BEAM)
	_station.field_of_view = 50.0
	_station.began.connect(func() -> void:
		var held := Hands.carried(self)
		_load = OWN + (roundf(held.mass / GymIron.POUND) if held != null else 0.0)
		_said = false
		sound("gym_training_plate", Vector3.ZERO, -16.0, 0.7)
		set_process(true))
	_station.finished.connect(func() -> void:
		_load = 0.0
		if is_inside_tree():
			sound("gym_training_plate", Vector3.ZERO, -18.0, 0.8))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"forward"):
			_slide(clampi(big + 1, 0, 5), small)
		elif event.is_action_pressed(&"back"):
			_slide(clampi(big - 1, 0, 5), small)
		elif event.is_action_pressed(&"right"):
			_slide(big, clampi(small + 1, 0, 50))
			_repeat = 0.35
		elif event.is_action_pressed(&"left"):
			_slide(big, clampi(small - 1, 0, 50))
			_repeat = 0.35)
	_place()
	set_process(true)


func capture() -> Variant:
	return [big, small]


func restore(state: Variant) -> void:
	big = int(state[0])
	small = int(state[1])
	_place()
	set_process(true)


func _big_at(i: float) -> float:
	return LEFT + 0.01 + i * 0.082


func _small_at(i: float) -> float:
	return LEFT + 0.01 + i * 0.0084


func _slide(new_big: int, new_small: int) -> void:
	if new_big == big and new_small == small:
		return
	sound("gym_training_beam", BEAM, -8.0 if new_big != big else -18.0, 0.8 if new_big != big else 1.3)
	big = new_big
	small = new_small
	_place()


func _place() -> void:
	_big.position = Vector3(_big_at(big), 0.052, 0)
	_small.position = Vector3(_small_at(small), -0.004, 0)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _station.in_use():
		_repeat -= delta
		var push := _station.stick().x
		if absf(push) > 0.5 and _repeat <= 0.0:
			_repeat = 0.045
			_slide(big, clampi(small + int(signf(push)), 0, 50))
	var off := _load - big * 50.0 - small # Too much on the plate lifts the pointer.
	_speed += (clampf(off * 0.012, -0.07, 0.07) - _tilt) * 60.0 * delta
	_speed *= 1.0 - 3.5 * delta
	_tilt = clampf(_tilt + _speed * delta, -0.075, 0.075)
	if absf(_tilt) >= 0.075:
		_speed *= -0.25
	_beam.rotation.z = _tilt
	_level_for = _level_for + delta if absf(off) < 0.5 and absf(_tilt) < 0.01 else 0.0
	if _station.in_use():
		if _level_for > 0.7 and not _said:
			_said = true
			Captions.say(self, "Level at %d pounds." % (big * 50 + small) + (" That includes what you are holding." if Hands.carried(self) != null else ""))
	elif absf(_speed) < 0.001 and absf(off) > 0.5:
		set_process(false)


func _weight_mesh(wide: float, tall: float) -> Mesh:
	var made := BowlingAssembly.new()
	made.rounded(Vector3(wide, tall, 0.03), 0.004, Vector3.ZERO, "#1c2b4a r0.35")
	made.box(Vector3(0.002, 0.008, 0.002), Vector3(0, -tall / 2.0 - 0.001, 0.0145), "#e4572e r0.5")
	return made.build()
