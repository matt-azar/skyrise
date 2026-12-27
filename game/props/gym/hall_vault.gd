extends GymHallRig
## The vault, with its run. Space at the springboard jumps, and Space again with
## the hands on the horse pushes off and turns over. The player lands past it.

enum Phase { IDLE, READY, RUN, UP, OVER, LAND, STOP }

const START := 8.6 # How far back the run begins, along z.
const BOARD := 1.15
const HORSE := 0.1
const LANDING := -1.9
const FAST := 5.6
const UP_SECONDS := 0.42
const OVER_SECONDS := 0.86
const FAIR := 0.6 # A jump or push timed worse than this is named after the landing.
const LATE := 0.24 # A push this long after the hands come down does nothing.

var phase := Phase.IDLE
var takeoff := 0.0 ## How well the jump was timed, 0 to 1.
var push_off := 0.0

var _z := START
var _speed := 0.0
var _clock := 0.0
var _stride := 0.0
var _press := -1.0
var _jumped_at := 0.0
var _pushed_at := 0.0 # Share of the way over the horse. A late push still counts.
var _fault := ""
var _board: Node3D


func _ready() -> void:
	# The springboard's top gives when it is jumped on.
	_board = pivot(Vector3(0, 0.05, BOARD + 0.42))
	var top := rounded(Vector3(0.6, 0.025, 1.0), 0.01, Vector3(0, 0.075, -0.46), "#7fb9e0 r0.7", _board)
	top.rotation.x = 0.15
	for x: float in [-0.18, 0.0, 0.18]:
		for z: float in [-0.72, -0.52]:
			lathe([Vector2(0.03, 0), Vector2(0.036, 0.02), Vector2(0.03, 0.04), Vector2(0.036, 0.06), Vector2(0.03, 0.08)], Vector3(x, 0.0, z), "chrome", _board)
	open_desk("Take a run at the vault", "[Space]  Go.  [Space] again on the springboard, and again on the horse", Vector3(0.9, 0.5, 0.5),
			Vector3(0, 0.25, START), Vector3(0, EYES, START), Vector3(0, 1.3, 0))


func _mount() -> void:
	phase = Phase.READY
	_z = START
	_speed = 0.0
	_clock = 0.0
	takeoff = 0.0
	push_off = 0.0
	_pushed_at = 0.0
	_fault = ""


func _dismount() -> void:
	phase = Phase.IDLE
	_board.rotation.x = 0.0


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra") and phase in [Phase.READY, Phase.RUN]:
		set_down(Vector3(0, 0.05, _z), Vector3.FORWARD)
		desk.leave()
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		match phase:
			Phase.READY:
				phase = Phase.RUN
				desk.say_hint("[Space]  Jump on the springboard     [Q]  Stop")
			Phase.RUN:
				if _z < BOARD + 1.5:
					jump()
			Phase.UP:
				_press = _clock
			Phase.OVER:
				if _press < 0.0 and _clock < LATE:
					_press = 0.0
					_push(1.3 - _clock / 0.2)


## Jumps now. Best with both feet on the end of the board.
func jump() -> void:
	takeoff = clampf(1.15 - absf(_z - BOARD - 0.1) / 0.75, 0.0, 1.0)
	if takeoff < FAIR:
		_fault = "You jumped too early." if _z > BOARD + 0.1 else "You jumped too late."
	desk.say_hint("[Space]  Push off as your hands touch the horse")
	_jumped_at = _z
	_clock = 0.0
	_press = -1.0
	phase = Phase.UP
	sound("gym_hall_board", Vector3(0, 0, BOARD), -8.0 + 8.0 * takeoff, 0.9 + 0.15 * takeoff)
	var spring := create_tween().set_trans(Tween.TRANS_BACK)
	spring.tween_property(_board, "rotation:x", -0.07, 0.05)
	spring.tween_property(_board, "rotation:x", 0.0, 0.25)


func _ride(delta: float) -> void:
	_clock += delta
	match phase:
		Phase.READY:
			see(Vector3(0, EYES, _z), Basis.IDENTITY)
		Phase.RUN:
			_speed = move_toward(_speed, FAST, delta * 4.5)
			_z -= _speed * delta
			var before := floori(_stride)
			_stride += _speed * delta / 1.25
			if floori(_stride) != before:
				sound("gym_hall_run", Vector3(0, 0, _z), -10.0, randf_range(0.92, 1.08))
			see(Vector3(sin(_stride * PI) * 0.025, EYES - 0.03 + absf(sin(_stride * PI)) * 0.06, _z), Basis(Vector3.BACK, sin(_stride * PI) * 0.012))
			if _z <= BOARD - 0.35:
				phase = Phase.STOP
				_clock = 0.0
				sound("gym_hall_mat", Vector3(0, 1.0, 0.3), -6.0)
		Phase.STOP: # Ran out of runway, both hands on the horse.
			_z = lerpf(_z, 0.62, 1.0 - exp(-9.0 * delta))
			see(Vector3(0, EYES + 0.05 * sin(minf(_clock * 9.0, PI)), _z), Basis(Vector3.RIGHT, -0.25 * exp(-_clock * 2.0)))
			if _clock > 0.9:
				Captions.say(self, "You stop with both hands on the horse.", 2.5)
				desk.leave()
		Phase.UP:
			var share := clampf(_clock / UP_SECONDS, 0.0, 1.0)
			var peak := lerpf(1.95, 2.35, takeoff)
			see(Vector3(0, lerpf(EYES, peak, sin(share * PI / 2.0)), lerpf(_jumped_at, HORSE + 0.12, share)), Basis(Vector3.RIGHT, -0.5 * share))
			if share >= 1.0:
				phase = Phase.OVER
				var early := _clock - _press
				_clock = 0.0
				sound("gym_hall_grab", Vector3(0, 1.3, 0), -4.0, 0.85)
				if _press >= 0.0:
					_push(1.3 - early / 0.2)
		Phase.OVER:
			_fly()
		Phase.LAND:
			var good := (takeoff + push_off) / 2.0
			var dip := (0.55 - 0.2 * good) * exp(-_clock * 5.0) * cos(_clock * 5.0)
			var wobble := (1.0 - good) * 0.12 * sin(_clock * 11.0) * exp(-_clock * 3.0)
			see(Vector3(wobble, EYES - dip, LANDING), Basis(Vector3.BACK, wobble))
			if _clock > 0.95:
				desk.leave()


## Pushes off the horse. `well` is how well it was timed, from 1 down.
func _push(well: float) -> void:
	push_off = clampf(well, 0.0, 1.0)
	_pushed_at = clampf(_clock / OVER_SECONDS, 0.0, 1.0)
	if push_off > 0.0:
		sound("gym_hall_whoosh", Vector3(0, 2, 0), -6.0)


## What to do better next time, or nothing after a good vault.
func fault() -> String:
	if not _fault.is_empty() or push_off >= FAIR:
		return _fault
	if _press < 0.0:
		return "You did not push off the horse."
	return "You pushed off too early." if _pushed_at == 0.0 else "You pushed off too late."


func _fly() -> void:
	var share := clampf(_clock / OVER_SECONDS, 0.0, 1.0)
	var top := lerpf(1.95, 2.35, takeoff)
	var since := clampf(inverse_lerp(_pushed_at, 1.0, share), 0.0, 1.0)
	var arch := 0.35 * share * (1.0 - share) + 0.75 * push_off * since * (1.0 - since)
	var eye := Vector3(0, lerpf(top, EYES, share) + arch * 3.0, lerpf(HORSE + 0.12, LANDING, share))
	eye.y = minf(eye.y, 3.45)
	# A good push turns the player right over. A poor one straddles the horse.
	var turned := -0.5 - (TAU - 0.5) * smoothstep(_pushed_at, 0.92, share) if push_off > 0.25 else -0.5 * (1.0 - smoothstep(0.2, 0.9, share))
	see(eye, Basis(Vector3.RIGHT, turned))
	if share >= 1.0:
		phase = Phase.LAND
		_clock = 0.0
		turn = Vector2.ZERO
		sound("gym_hall_mat", Vector3(0, 0, LANDING), 0.0)
		set_down(Vector3(0, 0.08, LANDING), Vector3.FORWARD)
		fact("gym_vault")
		if not fault().is_empty():
			Captions.say(self, fault(), 2.5)
		judged(4.6 + takeoff * 2.2 + push_off * 3.0 + randf_range(-0.1, 0.2))
