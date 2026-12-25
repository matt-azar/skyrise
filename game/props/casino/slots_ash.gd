class_name CasinoSlotsAsh
extends Prop
## An ash stand with a plunger: press the knob, and the tray drops open, spins and shuts.

const LID := 0.61

var _lid: Node3D
var _speed := 0.0
var _pressed := 0.0


func _ready() -> void:
	_lid = pivot(Vector3(0, LID, 0))
	lathe([Vector2(0.105, 0.0), Vector2(0.1, 0.006), Vector2(0.06, -0.004), Vector2(0.012, 0.004)], Vector3.ZERO, "chrome", _lid)
	for i: int in 4: # The fins that fling the ash out.
		var fin := box(Vector3(0.07, 0.006, 0.008), Vector3(0.055, 0.006, 0).rotated(Vector3.UP, TAU * i / 4.0), "#c8452f r0.4", _lid)
		fin.rotation.y = TAU * i / 4.0
	cylinder(0.006, 0.09, Vector3(0, 0.045, 0), "chrome", _lid)
	ball(0.016, Vector3(0, 0.095, 0), "#17130f r0.3", _lid)
	handle("Spin the ash stand", Vector3(0.26, 0.26, 0.26), Vector3(0, LID + 0.05, 0), func(_player: Player) -> void:
		_speed = 26.0
		_pressed = 0.25
		sound("casino_slots_ash", Vector3(0, LID, 0), -8.0, randf_range(0.95, 1.05))
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	_pressed = maxf(_pressed - delta, 0.0)
	_lid.position.y = LID - 0.03 * sin(PI * _pressed / 0.25)
	_speed = move_toward(_speed, 0.0, delta * (4.0 + _speed * 0.9))
	_lid.rotate_y(_speed * delta)
	if _speed <= 0.0 and _pressed <= 0.0:
		set_process(false)
