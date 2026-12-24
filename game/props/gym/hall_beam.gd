class_name GymHallBeam
extends GymHallRig
## The balance beam. W walks, S backs up, and A and D lean against the wobble,
## which never quite stops. Off either side is a mat.

const LENGTH := 5.0
const TOP := 1.2
const OVER := 0.62 # Lean past this, in radians, and off they go.

enum Phase { IDLE, WALK, TURN, FALL }

var phase := Phase.IDLE
var along := 0.0 ## From the near end.
var lean := 0.0
var lean_speed := 0.0
var way := 1.0 ## 1 walking away from where they got on.
var crossings := 0

var _clock := 0.0
var _noise := FastNoiseLite.new()
var _stride := 0.0
var _hop := 0.0
var _hop_speed := 0.0
var _seconds := 0.0


func _ready() -> void:
	look_limit = Vector2(0.9, 1.0)
	_noise.frequency = 0.5
	open_desk("Walk the beam", "[W]  Walk     [A] [D]  Balance     [Space]  Jump     [Q]  Hop down", Vector3(0.34, 0.5, 1.5),
			Vector3(0, TOP - 0.05, LENGTH / 2.0 - 0.6), Vector3(0, TOP + EYES, 2.4), Vector3(0, TOP + 1.2, -2))


func _mount() -> void:
	phase = Phase.WALK
	along = 0.15
	lean = 0.0
	lean_speed = 0.0
	way = 1.0
	crossings = 0
	_hop = 0.0
	_hop_speed = 0.0
	_seconds = 0.0
	_noise.seed = randi()
	turn = Vector2(0, -0.3)


func _dismount() -> void:
	phase = Phase.IDLE


func _key(event: InputEvent) -> void:
	if phase != Phase.WALK:
		return
	if event.is_action_pressed(&"extra"):
		_step_off(1.0 if lean >= 0.0 else -1.0, false)
	elif event.is_action_pressed(&"fire") and _hop == 0.0:
		_hop_speed = 2.4
		_hop = 0.001
		sound("gym_hall_beam", Vector3(0, TOP, _z()), -10.0, 1.1)


func _z() -> float:
	return LENGTH / 2.0 - along


func _ride(delta: float) -> void:
	_clock += delta
	match phase:
		Phase.WALK:
			_walk(delta)
		Phase.TURN:
			var share := smoothstep(0.0, 1.0, _clock / 1.3)
			_show(-way * PI * 0.5 + PI * 0.5 + way * PI * share)
			if _clock >= 1.3:
				way = -way
				phase = Phase.WALK
		Phase.FALL:
			var drop := minf(_clock / 0.42, 1.0)
			var side := signf(lean)
			var eye := Vector3(side * lerpf(0.2, 0.75, drop), TOP + EYES - TOP * drop * drop, _z())
			see(eye, Basis.from_euler(Vector3(0, _facing(), -side * way * 0.5 * (1.0 - drop))))
			if _clock >= 0.42:
				sound("gym_hall_mat", Vector3(eye.x, 0, eye.z), -4.0)
				set_down(Vector3(side * 0.75, 0.05, _z()), Vector3(0, 0, -way))
				desk.leave()


func _facing() -> float:
	return 0.0 if way > 0.0 else PI


func _walk(delta: float) -> void:
	var stick := desk.stick()
	var pace := -stick.y * (0.95 if stick.y < 0.0 else 0.5)
	_seconds += delta
	along += pace * delta * way
	var before := floori(_stride)
	_stride += absf(pace) * delta / 0.42
	if floori(_stride) != before and _hop == 0.0:
		sound("gym_hall_beam", Vector3(0, TOP, _z()), -20.0, randf_range(0.92, 1.08))
	var gust := _noise.get_noise_1d(_clock * 2.4) * (1.1 + absf(pace) * 1.7)
	lean_speed += (lean * 2.6 + gust * 1.5 + stick.x * 3.6 - lean_speed * 0.9) * delta
	if _hop > 0.0:
		_hop_speed -= 9.8 * delta
		_hop += _hop_speed * delta
		if _hop <= 0.0:
			_hop = 0.0
			lean_speed += randf_range(-0.55, 0.55)
			sound("gym_hall_beam", Vector3(0, TOP, _z()), -6.0, 0.85)
	lean += lean_speed * delta
	_show(_facing())
	if absf(lean) > OVER:
		_step_off(signf(lean), true)
	elif (along > LENGTH - 0.12 and way > 0.0) or (along < 0.12 and way < 0.0):
		along = clampf(along, 0.12, LENGTH - 0.12)
		crossings += 1
		phase = Phase.TURN
		_clock = 0.0
		lean *= 0.4
		lean_speed = 0.0
		fact("gym_beam")
		desk.say_hint("Across.  Turn round." if crossings == 1 else "%d times across.     [Q]  Hop down" % crossings)
	along = clampf(along, 0.08, LENGTH - 0.08)


func _show(facing: float) -> void:
	var bob := sin(_stride * PI) * 0.012
	var eye := Vector3(sin(lean) * EYES * 0.8 * way, TOP + cos(lean) * EYES + bob + _hop, _z())
	see(eye, Basis.from_euler(Vector3(0, facing, 0)) * Basis(Vector3.BACK, -lean))


func _step_off(side: float, slipped: bool) -> void:
	lean = side * maxf(absf(lean), 0.05) * way
	phase = Phase.FALL
	_clock = 0.0
	if slipped:
		sound("gym_hall_slip", Vector3(0, TOP, _z()), -8.0)
	if crossings > 0 or not slipped:
		judged(5.0 + minf(crossings, 4) * 0.9 + (1.2 if not slipped else 0.0))
