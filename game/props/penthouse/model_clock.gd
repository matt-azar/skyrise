extends Prop
## A wall clock that stopped at 9:40. Wound, it runs for a few seconds and stops
## again at the same minute.

var _hour: Node3D
var _minute: Node3D
var _left := 0.0


func _ready() -> void:
	_hour = pivot(Vector3(0, 0, 0.052))
	rounded(Vector3(0.016, 0.13, 0.004), 0.002, Vector3(0, 0.05, 0), "#1c1510 r0.4", _hour)
	_minute = pivot(Vector3(0, 0, 0.058))
	rounded(Vector3(0.01, 0.19, 0.004), 0.002, Vector3(0, 0.075, 0), "#1c1510 r0.4", _minute)
	cylinder(0.012, 0.012, Vector3(0, 0, 0.06), "pent_brass").rotation.x = PI / 2.0
	for i: int in 12:
		var turn := TAU * i / 12.0
		var mark := box(Vector3(0.008, 0.036 if i % 3 == 0 else 0.02, 0.002), Vector3(sin(turn) * 0.19, cos(turn) * 0.19, 0.046), "#1c1510 r0.6")
		mark.rotation.z = -turn
	handle("Wind the clock", Vector3(0.46, 0.46, 0.08), Vector3(0, 0, 0.05), func(_player: Player) -> void:
		if _left <= 0.0:
			sound("penthouse_mini_clock", Vector3(0, 0, 0.1), -6.0)
			_left = 4.6
			set_process(true))
	Blocks.light_from_probes(self)
	_show(580.0)
	set_process(false)


func _process(delta: float) -> void:
	_left -= delta
	# The hands go once round to the same minute.
	_show(580.0 + 720.0 * smoothstep(0.0, 1.0, 1.0 - maxf(_left, 0.0) / 4.6))
	if _left <= 0.0:
		_show(580.0)
		set_process(false)


func _show(minutes: float) -> void:
	_minute.rotation.z = -fposmod(minutes / 60.0, 1.0) * TAU
	_hour.rotation.z = -fposmod(minutes / 720.0, 1.0) * TAU
