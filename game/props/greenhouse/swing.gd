extends Prop
## A bench hung in an iron arch. It swings while someone sits in it, and is
## swinging a little when somebody first comes near.

const NEAR := 9.0

## From the prop's origin to the point it hangs from.
var hook := Vector3(0, 2.12, 0)
## The angle it settles at while in use.
var full_swing := deg_to_rad(9.0)
var creak := "greenhouse_creak"
var axis := Vector3.RIGHT

var _hung: Node3D
var _seats: Array[Seat] = []
var _rests: Array[Vector3] = []
var _angle := 0.0
var _speed := 0.0
var _greeting: Timer


func _ready() -> void:
	_hung = pivot(hook)
	_build()
	for node: Node in get_children():
		if node is Seat:
			var seat := node as Seat
			_seats.append(seat)
			_rests.append(seat.position - hook)
			seat.used.connect(func(_player: Player) -> void:
				_speed += 0.25
				set_process(true))
	set_process(false)
	_greeting = Timer.new()
	_greeting.wait_time = 0.6
	_greeting.autostart = true
	_greeting.timeout.connect(_look_for_company)
	add_child(_greeting)


## Hangs the bench from the pivot.
func _build() -> void:
	const WIDE := 1.3
	var pieces: Array[Array] = []
	var low := -1.66
	for i: int in 5:
		pieces.append([Ironwork.box(Vector3(WIDE, 0.024, 0.078), 0.008, "#7b5637 r0.6"), Vector3(0, low, 0.2 - i * 0.09)])
	for i: int in 4:
		pieces.append([Ironwork.box(Vector3(WIDE, 0.075, 0.022), 0.008, "#7b5637 r0.6"),
				Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-10)), Vector3(0, low + 0.12 + i * 0.095, -0.23 - i * 0.016))])
	for side: float in [-1.0, 1.0]:
		var x := side * (WIDE / 2.0 - 0.04)
		var frame := PackedVector3Array([Vector3(x, low + 0.25, 0.25), Vector3(x, low - 0.02, 0.25), Vector3(x, low - 0.025, -0.18), Vector3(x, low + 0.45, -0.3)])
		pieces.append([Shapes.tube(frame, 0.013, Blocks.material(Ironwork.IRON), 8), Vector3.ZERO])
		pieces.append([Ironwork.rod(Vector3(x, low + 0.25, 0.27), Vector3(x, low + 0.27, -0.26), 0.014, Ironwork.IRON), Vector3.ZERO])
		pieces.append([Ironwork.rod(Vector3(x, low + 0.25, 0.25), Vector3(x * 0.98, 0, 0), 0.006, Ironwork.DARK_IRON, 6), Vector3.ZERO])
		pieces.append([Ironwork.rod(Vector3(x, low + 0.45, -0.3), Vector3(x * 0.98, 0, 0), 0.006, Ironwork.DARK_IRON, 6), Vector3.ZERO])
		pieces.append([Ironwork.rod(Vector3(x * 0.98, 0, 0), Vector3(x * 0.98, 0.06, 0), 0.01, Ironwork.IRON), Vector3.ZERO])
	var cushion := Ironwork.box(Vector3(WIDE - 0.14, 0.07, 0.42), 0.03, "#d9d2b9 r0.95")
	pieces.append([cushion, Vector3(0, low + 0.045, 0.02)])
	part(Ironwork.join(pieces, "swing"), Vector3.ZERO, _hung)


func is_swinging() -> bool:
	return is_processing()


func swing_angle() -> float:
	return _angle


func _look_for_company() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null and player.global_position.distance_to(global_position) < NEAR:
		_greeting.queue_free()
		_speed = full_swing * 0.6 * _pace()
		set_process(true)


func _pace() -> float:
	return sqrt(9.8 / maxf(absf(_rests[0].y) if not _rests.is_empty() else 1.6, 0.4))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var pace := _pace()
	var taken := _seats.any(func(seat: Seat) -> bool: return seat.sitter != null)
	var before := _speed
	_speed -= pace * pace * sin(_angle) * delta
	var reach := Vector2(_angle, _speed / pace).length()
	if taken and reach < full_swing:
		_speed += signf(_speed) * full_swing * pace * 0.18 * delta
	else:
		_speed *= exp(-0.12 * delta)
	_angle += _speed * delta
	if signf(before) != signf(_speed) and reach > full_swing * 0.35:
		sound(creak, hook, -20.0 + 8.0 * minf(reach / full_swing, 1.0), randf_range(0.92, 1.08))
	if not taken and reach < 0.003:
		_angle = 0.0
		_speed = 0.0
		set_process(false)
	_hung.basis = Basis(axis, _angle)
	for i: int in _seats.size():
		_seats[i].position = hook + _hung.basis * _rests[i]
