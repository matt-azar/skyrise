extends Prop
## It stopped at 5:06 with the others. Wind it and it runs for a little while,
## then thinks better of it.

const DIAL := Vector3(0, 1.74, 0.171)
const STOPPED := 5.0 + 6.0 / 60.0
const RUN := 26.0

var _pendulum: Node3D
var _long: Node3D
var _short: Node3D
var _left := 0.0
var _swing := 0.0
var _phase := 0.0
var _ahead := 0.0


func _ready() -> void:
	cylinder(0.142, 0.004, DIAL, "#efe6cc r0.5").rotation.x = PI / 2.0
	var figures: Array[String] = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
	for i: int in 12:
		var figure := words(figures[i], 0.026, DIAL + Vector3(0, 0.112, 0.003).rotated(Vector3.BACK, -TAU * i / 12.0), Office80Brandt.INK, "serif_bold")
		figure.rotation.z = -TAU * i / 12.0
	var marks := pivot(DIAL)
	for i: int in 60:
		box(Vector3(0.0014, 0.006 if i % 5 else 0.009, 0.0006), Vector3(0, 0.135, 0.0023).rotated(Vector3.BACK, TAU * i / 60.0), "#2a2622 r0.6", marks).rotation.z = TAU * i / 60.0
	Office80Brandt.fuse(marks)
	words("ALDERMAN & SON", 0.0105, DIAL + Vector3(0, -0.055, 0.003), Office80Brandt.INK, "serif")
	_short = _hand(0.07, 0.009, 0.006)
	_long = _hand(0.11, 0.007, 0.009)
	cylinder(0.007, 0.006, DIAL + Vector3(0, 0, 0.011), Office80Brandt.BRASS).rotation.x = PI / 2.0
	_pendulum = pivot(Vector3(0, 1.5, 0.045))
	cylinder(0.004, 0.62, Vector3(0, -0.31, 0), Office80Brandt.BRASS, _pendulum)
	var disc := lathe([Vector2(0, -0.012), Vector2(0.04, -0.01), Vector2(0.062, -0.003), Vector2(0.062, 0.003), Vector2(0.04, 0.01), Vector2(0, 0.012)], Vector3(0, -0.62, 0), "#c8a050 r0.18 m1", _pendulum)
	disc.rotation.x = PI / 2.0
	Office80Brandt.fuse(_pendulum)
	handle("Wind the clock", Vector3(0.5, 0.5, 0.12), DIAL + Vector3(0, 0, 0.0), _wind)
	_set_hands()
	set_process(false)


func _hand(long: float, wide: float, out: float) -> Node3D:
	var node := pivot(DIAL + Vector3(0, 0, out))
	part(Shapes.prism(PackedVector2Array([Vector2(-wide * 0.4, -0.015), Vector2(wide * 0.4, -0.015), Vector2(wide * 0.3, long * 0.55), Vector2(wide, long * 0.72), Vector2(0, long), Vector2(-wide, long * 0.72), Vector2(-wide * 0.3, long * 0.55)]), 0.0014, Blocks.material("#1a1512 r0.4")), Vector3.ZERO, node)
	return node


func _set_hands() -> void:
	var hours := STOPPED + _ahead / 60.0
	_long.rotation.z = -TAU * fposmod(hours, 1.0)
	_short.rotation.z = -TAU * hours / 12.0


func _wind(_player: Player) -> void:
	sound("office80_clock_wind", DIAL, -5.0)
	if _left <= 0.0:
		_phase = 0.0
	_left = RUN + 1.4
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	var running := _left > 0.0 and _left < RUN
	_swing = move_toward(_swing, 1.0 if running else 0.0, delta * (0.8 if running else 0.25))
	if _swing > 0.0:
		var before := _phase
		_phase += delta
		_pendulum.rotation.z = sin(_phase * PI) * 0.085 * _swing
		if running and floori(_phase + 0.5) > floori(before + 0.5): # At each end of the swing.
			sound("office80_clock_tick", DIAL, -7.0, 1.0 if floori(_phase + 0.5) % 2 else 0.92)
	if running:
		_ahead = minf(_ahead + delta / 22.0, 1.0)
	elif _left <= 0.0 and _ahead > 0.0:
		if _ahead >= 0.99:
			sound("office80_clock_stop", DIAL, -6.0)
		_ahead = maxf(_ahead - delta / 1.6, 0.0)
	_set_hands()
	if _left <= 0.0 and _swing <= 0.0 and _ahead <= 0.0:
		_pendulum.rotation.z = 0.0
		Captions.say(self, "5:06.", 2.0)
		set_process(false)
