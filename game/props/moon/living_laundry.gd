extends Prop
## Seven pairs of socks on a line. Push one, and it takes its time coming back.
## The origin is on the floor under the middle; the line runs along x.

const HIGH := 1.95
const LONG := 3.2

var _pairs: Array[Node3D] = []
var _swing: Array[float] = []
var _phase: Array[float] = []
var _clock := 0.0


func _ready() -> void:
	set_process(false)
	var line: Array[Vector3] = []
	for i: int in 13:
		var across := i / 12.0 * 2.0 - 1.0
		line.append(Vector3(across * LONG / 2.0, HIGH + 0.04 * across * across, 0))
	tube(line, 0.004, "#e9ebe5 r0.8")
	var colors: Array[String] = ["#23303e", "#a84e2a", "#8d8a84", "#c89a34", "#6f7a3a", "#d2571e", "#e2dcc4"]
	for i: int in 7:
		var at := (i - 3) * 0.42
		var pair := pivot(Vector3(at, HIGH + 0.04 * pow(at / LONG * 2.0, 2.0), 0))
		for side: float in [-1.0, 1.0]:
			var sock := part(Shapes.prism(PackedVector2Array([Vector2(-0.04, 0), Vector2(0.04, 0), Vector2(0.036, -0.2), Vector2(0.05, -0.24), Vector2(0.115, -0.265), Vector2(0.125, -0.295), Vector2(0.105, -0.318), Vector2(0.0, -0.318), Vector2(-0.035, -0.29), Vector2(-0.038, -0.2)]), 0.02, Blocks.material(colors[i] + " r0.95")), Vector3(side * 0.05 - 0.02, 0, side * 0.012), pair)
			sock.rotation.y = side * 0.12
			box(Vector3(0.082, 0.02, 0.022), Vector3(side * 0.05 - 0.02, -0.03, side * 0.012), "#e9ebe5 r0.95", pair)
			rounded(Vector3(0.014, 0.06, 0.03), 0.004, Vector3(side * 0.05 - 0.02, 0.005, side * 0.012), "#b08a5c r0.7", pair)
		MoonLivingKit.Squash.parts(pair)
		_pairs.append(pair)
		_swing.append(0.0)
		_phase.append(0.0)
		handle("Push the socks", Vector3(0.26, 0.38, 0.14), Vector3(0, -0.16, 0), func(player: Player) -> void:
			var side := signf(to_local(player.global_position).z)
			_swing[i] = 0.9 * (side if side != 0.0 else 1.0)
			_phase[i] = 0.0
			sound("moon_living_cloth", pair.position, -12.0, 1.3)
			if i == 6:
				Captions.say(self, "These are still wet.")
			set_process(true), pair)


func _process(delta: float) -> void:
	_clock += delta
	var moving := false
	for i: int in 7:
		if absf(_swing[i]) < 0.01:
			_pairs[i].rotation.x = 0.0
			continue
		moving = true
		_phase[i] += delta * 2.6
		_swing[i] *= exp(-0.45 * delta)
		_pairs[i].rotation.x = sin(_phase[i]) * _swing[i]
	if not moving:
		set_process(false)
