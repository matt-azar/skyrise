extends Prop
## A bicycle wheel held up by one end of its axle. While it spins it does not fall: it
## goes round instead, faster as it slows, until it cannot any more.

const TOP := 0.5
const ARM := 0.16 # From the string to the wheel.
const ROUND := 0.17 # The wheel's radius.
const HANGS := 1.25 # Radians it droops by when it does not spin.

var spin := 0.0

var _yaw: Node3D
var _droop: Node3D
var _wheel: Node3D
var _down := 1.0
var _whir: AudioStreamPlayer3D


func _ready() -> void:
	_yaw = pivot(Vector3(0, TOP, 0))
	_droop = pivot(Vector3.ZERO, _yaw)
	cylinder(0.005, ARM + 0.06, Vector3((ARM + 0.06) / 2.0, 0, 0), "#b9bcbd r0.3 m0.9", _droop).rotation.z = PI / 2.0
	ball(0.012, Vector3.ZERO, "#17130f r0.4", _droop)
	_wheel = pivot(Vector3(ARM, 0, 0), _droop)
	LabPhysicsKit.piece(_wheel, "lab_physics_wheel")
	_whir = loop("loop_lab_physics_wheel", Vector3(0, TOP, 0), -60.0, 8.0)
	handle("Spin the wheel", Vector3(0.45, 0.55, 0.45), Vector3(0, 0.34, 0), func(_by: Player) -> void:
		spin = 34.0
		sound("lab_physics_slide", Vector3(0, TOP, 0), -6.0, 1.3)
		if not _whir.playing:
			_whir.play()
		set_process(true))
	_show()
	set_process(false)


## Turns round the string in a second, in radians: weight times arm over spin.
func round_speed() -> float:
	return 9.81 * ARM / (ROUND * ROUND * spin) if spin > 1.0 else 0.0


func _process(delta: float) -> void:
	spin = maxf(spin - delta * (0.55 + spin * 0.012), 0.0)
	var wanted := smoothstep(13.0, 5.0, spin)
	_down = lerpf(_down, wanted, 1.0 - exp(-delta * 2.6))
	_yaw.rotation.y += round_speed() * delta * (1.0 - _down)
	_wheel.rotate_x(spin * delta)
	_whir.pitch_scale = clampf(spin / 28.0, 0.15, 1.4)
	_whir.volume_db = lerpf(-40.0, -16.0, sqrt(clampf(spin / 30.0, 0.0, 1.0)))
	_show()
	if spin < 0.05 and absf(_down - wanted) < 0.01 or not LabPhysicsKit.is_near(self, 10.0):
		spin = 0.0
		_down = 1.0
		_whir.stop()
		_show()
		set_process(false)


func _show() -> void:
	_droop.rotation.z = -HANGS * _down
