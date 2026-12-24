extends PenthouseTerraceProp
## Six brass tubes around a walnut clapper. They ring when touched, when somebody
## brushes past, and now and then by themselves. The origin is the hook they hang on.

const NOTES: Array[float] = [1.0, 1.122, 1.26, 1.498, 1.682, 2.0]
const RADIUS := 0.075

var _tubes: Array[Node3D] = []
var _swing: Array[Vector2] = [] # Each tube's angle and speed.
var _wait := 6.0


func _ready() -> void:
	tube([Vector3.ZERO, Vector3(0, -0.16, 0)], 0.003, "#2a2018 r0.9")
	cylinder(0.1, 0.018, Vector3(0, -0.17, 0), "pent_walnut")
	for i: int in 6:
		var angle := TAU * i / 6.0
		var hang := pivot(Vector3(cos(angle) * RADIUS, -0.18, sin(angle) * RADIUS))
		hang.rotation.y = -angle
		var long := 0.52 - i * 0.05
		tube([Vector3.ZERO, Vector3(0, -0.07, 0)], 0.0015, "#2a2018 r0.9", hang)
		cylinder(0.0125, long, Vector3(0, -0.07 - long / 2.0, 0), "pent_brass", hang)
		_tubes.append(hang)
		_swing.append(Vector2.ZERO)
	tube([Vector3(0, -0.17, 0), Vector3(0, -0.72, 0)], 0.0015, "#2a2018 r0.9")
	cylinder(0.034, 0.022, Vector3(0, -0.42, 0), "pent_walnut")
	rounded(Vector3(0.07, 0.1, 0.006), 0.002, Vector3(0, -0.76, 0), "pent_walnut")
	handle("Ring the chimes", Vector3(0.34, 0.75, 0.34), Vector3(0, -0.45, 0), func(_player: Player) -> void:
		push(1.0)
		fact("terrace_chimes"))


## Sets some of the tubes swinging, and each that moves rings.
func push(force: float) -> void:
	set_process(true)
	var order := range(6)
	order.shuffle()
	for i: int in ceili(6 * force):
		var one: int = order[i]
		get_tree().create_timer(i * randf_range(0.07, 0.2), false).timeout.connect(func() -> void:
			if is_inside_tree():
				_swing[one].y += force * randf_range(1.0, 2.0)
				sound("penthouse_terrace_chime", _tubes[one].position + Vector3.DOWN * 0.3, -9.0 - 9.0 * (1.0 - force), NOTES[one]))


func _process(delta: float) -> void:
	_wait -= delta
	if _wait < 0.0:
		_wait = randf_range(9.0, 24.0)
		if near(14.0):
			push(randf_range(0.15, 0.4))
	var player := someone()
	if player != null and _wait < 8.0 and player.velocity.length() > 1.0 \
			and player.camera.global_position.distance_to(to_global(Vector3(0, -0.5, 0))) < 0.75:
		_wait = 9.0
		push(0.6)
	for i: int in 6:
		_swing[i].y += (-_swing[i].x * 60.0 - _swing[i].y * 1.1) * delta
		_swing[i].x += _swing[i].y * delta
		_tubes[i].rotation.z = _swing[i].x
