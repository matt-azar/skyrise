class_name GymTreadmill
extends Prop
## A treadmill: the belt runs under you as fast as you ask, and past a point
## faster than you can. The end one was left running, and somebody was just on it.

const TOP_SPEED := 14.0
const TOO_FAST := 11.5
const LEFT_AT := 2.6
const MILE := 1609.34
const CONSOLE := Vector3(0, 1.19, -0.69)
const EYE := Vector3(0, 1.8, -0.02)
## The scenic route on the console's map, in bulbs, and what is passed on the way.
const ROUTE: Array[Vector2i] = [Vector2i(3, 14), Vector2i(3, 9), Vector2i(12, 9), Vector2i(12, 2), Vector2i(26, 2), Vector2i(26, 7), Vector2i(36, 7), Vector2i(36, 14), Vector2i(3, 14)]
const SIGHTS: Array[String] = [
	"Out of the door, and left on Lantern Street.", "The Paragon is showing the same picture as last week.",
	"Sixth and Quill. The man with the oranges waves.", "The park. Mind the dog.",
	"Down the steps to the river walk.", "A ferry goes by with all its lights on and nobody on deck.",
	"Back past the tower. One floor is lit.", "Home. You have not moved.",
]
const ROUTE_MILES := 0.4

@export var left_running := false

## Miles an hour, as asked and as it is.
var wanted := 0.0
var speed := 0.0
var miles := 0.0
var scenic := false

var _station: PropStation
var _board: GymBulbs
var _belt: ShaderMaterial
var _rollers: Array[Node3D] = []
var _noise: AudioStreamPlayer3D
var _gone := 0.0
var _stride := 0.0
var _back := 0.0
var _sight := -1
var _stop: Interactable
var _tick := 0.0


func _ready() -> void:
	_belt = ShaderMaterial.new()
	_belt.shader = load("res://game/props/gym/training_belt.gdshader") as Shader
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.52, 1.5)
	quad.material = _belt
	part(quad, Vector3(0, 0.186, 0.02)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z: float in [-0.73, 0.77]:
		var roller := pivot(Vector3(0, 0.146, z))
		var drum := BowlingAssembly.new()
		drum.cylinder(0.039, 0.52, Vector3.ZERO, "#16181d r0.7", Vector3(0, 0, 90), 18)
		for i: int in 3:
			drum.box(Vector3(0.09, 0.004, 0.012), Vector3((i - 1) * 0.16, 0.038, 0), "#9a968c r0.7")
		part(drum.build(), Vector3.ZERO, roller)
		_rollers.append(roller)
	_board = GymBulbs.new(Vector2i(40, 17), 0.44)
	_board.position = CONSOLE + Vector3(0, 0.026, 0.0385).rotated(Vector3.RIGHT, -0.5)
	_board.rotation.x = -0.5
	add_child(_board)
	_noise = loop("loop_gym_training_belt", Vector3(0, 0.2, 0), -7.0, 16.0)
	_station = station("Run", "[W] [S]  Speed      [1]  Manual      [2]  Scenic route      [Esc]  Step off",
			Vector3(0.56, 1.3, 0.8), Vector3(0, 0.95, -0.2), EYE, EYE + Vector3(0, -0.26, -1))
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_on_pressed)
	_stop = handle("Stop the belt", Vector3(0.12, 0.12, 0.12), CONSOLE + Vector3(0.29, 0.02, 0.05), func(_player: Player) -> void:
		sound("gym_training_lever", CONSOLE, -6.0, 1.2)
		if left_running:
			Captions.say(self, "0.99 miles. The rail is still warm.")
			left_running = false
		wanted = 0.0)
	_stop.enabled = false
	if left_running:
		wanted = LEFT_AT
		speed = LEFT_AT
		miles = 0.99
		handle("Feel the rail", Vector3(0.1, 0.1, 0.6), Vector3(-0.35, 1.0, -0.3), func(_player: Player) -> void:
			Captions.say(self, "Warm, as if a hand had just let go." if left_running else "It has gone cold."))
	_show()
	set_process(left_running)


func _begin() -> void:
	left_running = false
	_back = 0.0
	if wanted < 1.0:
		wanted = 3.0
	miles = 0.0
	_sight = -1
	set_process(true)
	fact("gym_treadmill")


func _finish() -> void:
	wanted = 0.0


func _on_pressed(event: InputEvent) -> void:
	var step := 0.0
	if event.is_action_pressed(&"forward"):
		step = 0.5
	elif event.is_action_pressed(&"back"):
		step = -0.5
	if step != 0.0:
		wanted = clampf(wanted + step, 1.0, TOP_SPEED)
		sound("gym_training_pin", CONSOLE, -16.0, 1.5)
	var program := Captions.picked(event)
	if program == 0 or program == 1:
		scenic = program == 1
		_sight = -1
		sound("gym_training_pin", CONSOLE, -14.0, 1.2)


func _process(delta: float) -> void:
	speed = move_toward(speed, wanted, delta * (2.2 if wanted > speed else 3.6))
	var meters := speed * 0.44704 * delta
	_gone = fposmod(_gone + meters, 3.1)
	_belt.set_shader_parameter(&"gone", _gone)
	for roller: Node3D in _rollers:
		roller.rotation.x = fposmod(roller.rotation.x - meters / 0.039, TAU) # The top runs back, toward +Z.
	if speed > 0.05:
		if not _noise.playing:
			_noise.play()
		_noise.pitch_scale = 0.5 + speed * 0.075
		_noise.volume_db = -18.0 + minf(speed, 12.0) * 0.9
	else:
		_noise.stop()
	_stop.enabled = speed > 0.1 and not _station.in_use()
	if _station.in_use():
		miles += meters / MILE
		_run(delta, meters)
	elif speed <= 0.0 and wanted <= 0.0:
		_show()
		set_process(false)
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.1
		_show()


func _run(delta: float, meters: float) -> void:
	var before := floori(_stride)
	_stride += meters / lerpf(0.68, 1.15, clampf(speed / 10.0, 0.0, 1.0))
	if floori(_stride) != before:
		sound("step_hard_%d" % randi_range(0, 7), Vector3(0, 0.2, 0), -13.0 + speed * 0.7, 0.85)
	# Past what anyone can hold, the belt wins slowly, and then all at once.
	_back = maxf(_back + (speed - TOO_FAST) * 0.09 * delta * (1.0 + _back * 3.0), 0.0) if speed > TOO_FAST else maxf(_back - delta * 0.3, 0.0)
	if _back > 0.62:
		sound("gym_training_thud", Vector3(0, 0.2, 1.0), -2.0)
		Captions.say(self, "The treadmill wins. It has had more practice.")
		_station.leave()
		return
	var bob := sin(_stride * PI)
	var up := absf(bob) * lerpf(0.02, 0.055, clampf(speed / 9.0, 0.0, 1.0)) if Settings.head_bob else 0.0
	var sway := sin(_stride * PI) * 0.012 if Settings.head_bob else 0.0
	_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(-0.25 + up * 0.15, 0, sway * 0.3)), EYE + Vector3(sway, up - _back * 0.05, _back)))
	if scenic:
		var next := floori(fposmod(miles / ROUTE_MILES, 1.0) * SIGHTS.size())
		if next != _sight:
			_sight = next
			Captions.say(self, SIGHTS[next], 4.5)


func _show() -> void:
	if scenic and (_station.in_use() or speed > 0.0):
		_show_map()
	elif speed <= 0.0 and miles <= 0.0:
		_board.say(["LAPWING", "STEP UP"], GymBulbs.DIM)
	else:
		_board.say(["%.1f MPH" % speed, "%.2f MI" % miles])


## The way round the block: dim streets, the route, and one bright dot.
func _show_map() -> void:
	_board.clear()
	for x: int in 40:
		for y: int in 17:
			if x in [3, 12, 19, 26, 36] or y in [2, 7, 9, 14]:
				_board.dot(Vector2i(x, y), Color(0.05, 0.10, 0.16))
	var along := fposmod(miles / ROUTE_MILES, 1.0)
	var long := 0.0
	for i: int in ROUTE.size() - 1:
		long += Vector2(ROUTE[i]).distance_to(Vector2(ROUTE[i + 1]))
	var gone := 0.0
	var here := Vector2i(ROUTE[0])
	for i: int in ROUTE.size() - 1:
		var way := (ROUTE[i + 1] - ROUTE[i]).sign()
		var at := ROUTE[i]
		while at != ROUTE[i + 1]:
			var past := gone / long
			_board.dot(at, Color(0.55, 0.32, 0.08) if past <= along else Color(0.22, 0.13, 0.04))
			if past <= along:
				here = at
			gone += 1.0
			at += way
	_board.dot(here, Color(1, 0.95, 0.8))
	for spot: Vector2i in [Vector2i(6, 4), Vector2i(8, 5), Vector2i(7, 3), Vector2i(9, 4), Vector2i(6, 6)]: # The park.
		_board.dot(spot, Color(0.1, 0.35, 0.12))
	_board.show_now()
