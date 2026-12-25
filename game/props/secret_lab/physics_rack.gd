extends Prop
## A tall rack of instruments, warm and running. Its lamps blink while somebody is near,
## and each switch does what a switch in a rack does: a lamp goes out.

const ROWS := 4
const COLUMNS := 6

var on: Array[bool] = [true, true, true]

var _lamps: Array[MeshInstance3D] = []
var _toggles: Array[Node3D] = []
var _needles: Array[Node3D] = []
var _wait := 0.0
var _clock := 0.0
var _lit: Material
var _dark: Material


func _ready() -> void:
	remember()
	_lit = Blocks.material("#ffb347 g2")
	_dark = Blocks.material("#4a3412 r0.3")
	for row: int in ROWS:
		for column: int in COLUMNS:
			_lamps.append(ball(0.009, Vector3(-0.15 + 0.06 * column, 1.54 - 0.055 * row, 0.263), "#4a3412 r0.3"))
	for i: int in 2:
		_needles.append(LabPhysicsKit.dial(self, ["volts", "hours"][i], 0.07, Vector3(-0.1 + 0.2 * i, 1.75, 0.262)))
	for i: int in 3:
		var toggle := pivot(Vector3(-0.13 + 0.13 * i, 1.2, 0.264))
		cylinder(0.006, 0.034, Vector3(0, 0.0, 0.014), "#b9bcbd r0.2 m1", toggle).rotation.x = PI / 2.0
		_toggles.append(toggle)
		LabPhysicsKit.label(self, ["BANK A", "BANK B", "BANK C"][i], 0.016, Vector3(-0.13 + 0.13 * i, 1.158, 0.263))
		handle("Flip the switch", Vector3(0.1, 0.1, 0.08), Vector3(-0.13 + 0.13 * i, 1.2, 0.28), func(_by: Player) -> void:
			on[i] = not on[i]
			sound("lab_physics_switch", Vector3(0, 1.2, 0.27), -10.0, 1.4)
			_show()).name = "Switch%d" % (i + 1)
	_show()


func capture() -> Variant:
	return on.duplicate()


func restore(state: Variant) -> void:
	for i: int in 3:
		on[i] = bool((state as Array)[i])
	_show()


func _show() -> void:
	for i: int in 3:
		_toggles[i].rotation.x = -0.5 if on[i] else 0.5
	LabPhysicsKit.point(_needles[0], 0.76 * (on.count(true) / 3.0))
	LabPhysicsKit.point(_needles[1], fmod(Time.get_ticks_msec() / 60000.0, 8.0) / 8.0)
	_blink()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.3
	if LabPhysicsKit.is_near(self, 9.0):
		_clock += 0.3
		_blink()


func _blink() -> void:
	for i: int in _lamps.size():
		var bank := (i % COLUMNS) / 2
		_lamps[i].material_override = _lit if on[bank] and sin(i * 12.99 + floorf(_clock * (0.6 + 0.17 * (i % 5)))* 78.2) > 0.1 else _dark
