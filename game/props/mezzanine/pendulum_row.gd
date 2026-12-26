class_name PendulumRow
extends Prop
## Fifteen brass balls on wires of different lengths, in one frame. In a minute the
## longest swings 27 times and each of the others once more than the one before it.
## Let go together, they drift apart into waves, and after a minute they are in line.
##
## A bar draws the whole row back and lets it go, and each ball can be pushed by hand.

const BALLS := 15
const SLOWEST := 27.0 ## Swings of the longest in one minute.
const MINUTE := 60.0
const FIRST := -1.54
const STEP := 0.22
const HANGS := 2.0 ## The height of the rail they hang from.
const RADIUS := 0.055
const DRAWN := 0.3 ## Radians the bar draws them back.
const LOW := 0.15 ## How far under the balls the bar rests.
const PUSH := 0.17
const MOST := 0.36
const FADES := 170.0 ## Seconds until a swing is about a third as wide.
const BRASS := "#c39a55 r0.22 m0.8"

## Each ball's swing: its angle, and its speed over its own rate, so that one turns into the other.
var swings: Array[Vector2] = []

var _hangers: Array[Node3D] = []
var _rates := PackedFloat32Array()
var _bar: Node3D
var _handle: Interactable
var _drawing := -1.0 # Seconds since the bar was pulled, or -1.
var _from := PackedFloat32Array()


func _ready() -> void:
	remember()
	add_to_group(&"bridge_pendulums")
	for i: int in BALLS:
		var rate := TAU * (SLOWEST + i) / MINUTE
		_rates.append(rate)
		swings.append(Vector2.ZERO)
		var hanger := pivot(Vector3(FIRST + i * STEP, HANGS, 0))
		part(_ball_mesh(_long(i)), Vector3.ZERO, hanger)
		_hangers.append(hanger)
		handle("Push the ball", Vector3.ONE * 0.15, Vector3(0, -_long(i), 0), _push.bind(i), hanger)
	_from.resize(BALLS)
	_bar = pivot(Vector3(0, HANGS, 0))
	part(_bar_mesh(), Vector3.ZERO, _bar)
	_handle = handle("Draw the row back", Vector3(0.16, 0.2, 0.16), Vector3(FIRST - 0.2, -_long(0) - 0.02, 0.13), func(_player: Player) -> void: draw_back(), _bar)
	_place_bar(0.0, 0.0)
	set_process(false)


func capture() -> Dictionary:
	return {"swings": swings.map(func(swing: Vector2) -> Array: return [snappedf(swing.x, 0.0001), snappedf(swing.y, 0.0001)])}


func restore(state: Dictionary) -> void:
	var kept: Array = state.get("swings", [])
	for i: int in mini(kept.size(), BALLS):
		swings[i] = Vector2(float(kept[i][0]), float(kept[i][1])).limit_length(MOST)
	set_process(true)


## Pulls every ball back to the same angle and lets them all go at once.
func draw_back() -> void:
	if _drawing >= 0.0:
		return
	_drawing = 0.0
	for i: int in BALLS:
		_from[i] = swings[i].x
	_handle.enabled = false
	sound("gym_training_lever", to_local(_handle.global_position), -16.0, 1.25)
	set_process(true)


## True while the row has not come to rest.
func is_swinging() -> bool:
	return swings.any(func(swing: Vector2) -> bool: return swing.length() > 0.0015)


## A ball's length of wire, from its number of swings in a minute.
static func _long(index: int) -> float:
	var rate := TAU * (SLOWEST + index) / MINUTE
	return 9.81 / (rate * rate)


func _push(player: Player, index: int) -> void:
	if _drawing >= 0.0:
		return
	var way := signf(to_local(_hangers[index].global_position).z - to_local(player.global_position).z)
	swings[index] = (swings[index] + Vector2(0, -way * PUSH)).limit_length(MOST)
	sound("casino_pool_clack", _hangers[index].position + Vector3.DOWN * _long(index), -24.0, 0.9 + index * 0.03)
	set_process(true)


func _process(delta: float) -> void:
	if _drawing >= 0.0:
		_draw_row(delta)
	else:
		var fade := exp(-delta / FADES)
		for i: int in BALLS:
			swings[i] = swings[i].rotated(-_rates[i] * delta) * fade
		if not is_swinging():
			swings.fill(Vector2.ZERO)
			set_process(false)
	for i: int in BALLS:
		_hangers[i].rotation.x = -swings[i].x


func _draw_row(delta: float) -> void:
	const LIFT := 0.45
	const BACK := 1.5 # When each part of it ends.
	const HOLD := 1.95
	const DROP := 2.12
	const HOME := 3.0
	var was := _drawing
	_drawing += delta
	if _drawing < HOLD:
		var lift := smoothstep(0.0, 1.0, minf(_drawing / LIFT, 1.0))
		var share := smoothstep(LIFT, BACK, _drawing)
		for i: int in BALLS:
			swings[i] = Vector2(_from[i] * (1.0 - lift) + DRAWN * share, 0)
		_place_bar(lift, share)
		return
	if was < HOLD:
		sound("gym_training_lever", to_local(_handle.global_position), -12.0, 0.95)
	# It drops first, so they are all free at the same moment.
	_place_bar(1.0 - minf(pow((_drawing - HOLD) / (DROP - HOLD), 2.0), 1.0), 1.0 - smoothstep(DROP, HOME, _drawing))
	for i: int in BALLS:
		swings[i] = swings[i].rotated(-_rates[i] * delta)
	if _drawing >= HOME:
		_drawing = -1.0
		_handle.enabled = true


## `lift` brings the bar up behind the balls, and `share` is how far they are drawn.
func _place_bar(lift: float, share: float) -> void:
	_bar.basis = Basis(Vector3.RIGHT, -DRAWN * share)
	_bar.position = Vector3(0, HANGS, 0) - _bar.basis.y * LOW * (1.0 - lift)


## One ball with its two wires and the clamps that hold them. The origin is where it hangs from.
static func _ball_mesh(long: float) -> Mesh:
	var made := BowlingAssembly.new()
	made.ball(Vector3.ONE * RADIUS * 2.0, Vector3(0, -long, 0), BRASS, Vector3.ZERO, 28)
	made.cylinder(0.006, 0.018, Vector3(0, -long + RADIUS + 0.004, 0), BRASS, Vector3.ZERO, 10)
	for side: float in [-1.0, 1.0]:
		made.tube([Vector3(side * 0.07, 0, 0), Vector3(0, -long + RADIUS + 0.012, 0)], 0.0011, "#d8d2c4 r0.4 m0.3", 4)
	return made.build()


## The bar runs along the balls, behind them, on a rod at each end. The origin is on the
## line they hang from.
static func _bar_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	var behind := -RADIUS - 0.011
	var path: Array[Vector3] = [Vector3(FIRST - 0.2, -_long(0) - 0.02, behind)]
	for i: int in BALLS:
		path.append(Vector3(FIRST + i * STEP, -_long(i) - 0.02, behind))
	path.append(Vector3(FIRST + STEP * (BALLS - 1) + 0.16, -_long(BALLS - 1), behind))
	made.tube(path, 0.009, BRASS, 10)
	for end: Vector3 in [path[0], path[-1]]:
		made.tube([Vector3(end.x, LOW + 0.03, 0), Vector3(end.x, end.y + 0.12, 0), end], 0.0075, BRASS, 10)
		made.ball(Vector3.ONE * 0.026, end, BRASS, Vector3.ZERO, 14)
		made.ball(Vector3.ONE * 0.022, Vector3(end.x, LOW + 0.03, 0), BRASS, Vector3.ZERO, 14)
	made.tube([path[0], path[0] + Vector3(0, 0, 0.17)], 0.0075, BRASS, 10)
	made.lathe([Vector2(0.011, 0), Vector2(0.017, 0.012), Vector2(0.02, 0.05), Vector2(0.016, 0.085), Vector2(0, 0.092)], path[0] + Vector3(0, 0, 0.15), "#4a2c1a r0.35", Vector3(90, 0, 0), 20)
	return made.build()
