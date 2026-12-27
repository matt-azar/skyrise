extends GymHallRig
## A strip of mats to tumble along. Each number is a move, and one can follow
## another. At the end the player turns and comes back.

enum Move { NONE, ROLL, CARTWHEEL, SPRING, HANDSTAND, TURN, RISE }

const HALF := 2.9
const HINT := "[1]  Roll     [2]  Cartwheel     [3]  Back handspring     [4]  Handstand     [Q]  Stop"
const HINT_HAND := "[A] [D]  Balance     [Q]  Come down"
const SECONDS: Array[float] = [0.0, 1.35, 1.2, 1.0, 0.8, 0.9, 0.7]
const GOES: Array[float] = [0.0, 1.5, 1.9, -1.6, 0.0, 0.0, 0.0]

var move := Move.NONE
var pass_length := 0 ## Moves one after another without a rest.

var _z := HALF
var _from := HALF
var _way := 1.0 # 1 going toward -Z.
var _clock := 0.0
var _rested := 9.0
var _wait := Move.NONE
var _lean := 0.0
var _lean_speed := 0.0
var _held := 0.0


func _ready() -> void:
	look_limit = Vector2(0.8, 0.8)
	open_desk("Use the mats", HINT, Vector3(1.1, 0.12, 1.0), Vector3(0, 0.06, HALF - 0.3), Vector3(0, EYES, HALF), Vector3(0, EYES - 0.3, 0))


func _mount() -> void:
	move = Move.NONE
	_wait = Move.NONE
	_z = HALF - 0.2
	_way = 1.0
	pass_length = 0
	_rested = 9.0


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		if move == Move.HANDSTAND:
			begin(Move.RISE)
		elif move == Move.NONE:
			set_down(Vector3(0, 0.05, _z), Vector3(0, 0, -_way))
			desk.leave()
		return
	var pick := Captions.picked(event)
	if pick >= 0 and pick < 4:
		var wanted: Move = [Move.ROLL, Move.CARTWHEEL, Move.SPRING, Move.HANDSTAND][pick]
		if move == Move.NONE:
			begin(wanted)
		elif move != Move.HANDSTAND:
			_wait = wanted


func begin(wanted: Move) -> void:
	var goes := _z - GOES[wanted] * _way
	if absf(goes) > HALF: # No room: turn round first.
		if wanted != Move.TURN:
			_wait = wanted
		wanted = Move.TURN
	move = wanted
	_clock = 0.0
	_from = _z
	turn *= 0.3
	match wanted:
		Move.ROLL:
			sound("gym_hall_roll", Vector3(0, 0, _z), -8.0)
		Move.CARTWHEEL, Move.SPRING:
			sound("gym_hall_whoosh", Vector3(0, 1, _z), -10.0)
		Move.HANDSTAND:
			_lean = 0.0
			_lean_speed = 0.0
			_held = 0.0
			sound("gym_hall_grab", Vector3(0, 0, _z), -10.0)
			desk.say_hint(HINT_HAND)
	if wanted in [Move.ROLL, Move.CARTWHEEL, Move.SPRING]:
		pass_length = pass_length + 1 if _rested < 0.6 else 1
		if pass_length >= 3:
			desk.say_hint("%d in a row     %s" % [pass_length, HINT])


func _ride(delta: float) -> void:
	_clock += delta
	var facing := Basis(Vector3.UP, 0.0 if _way > 0.0 else PI)
	if move == Move.NONE:
		if _rested < 0.6 and _rested + delta >= 0.6 and pass_length >= 2:
			judged(5.2 + minf(pass_length, 6) * 0.7)
			fact("gym_tumbling")
		_rested += delta
		see(Vector3(0, EYES, _z), facing)
		if _wait != Move.NONE:
			var next := _wait
			_wait = Move.NONE
			begin(next)
		return
	var share := clampf(_clock / SECONDS[move], 0.0, 1.0)
	_z = _from - GOES[move] * _way * share
	var eye := Vector3(0, EYES, _z)
	match move:
		Move.ROLL:
			eye.y = EYES - (EYES - 0.42) * pow(sin(share * PI), 0.6)
			see(eye, facing * Basis(Vector3.RIGHT, -TAU * smoothstep(0.1, 0.9, share)))
		Move.CARTWHEEL: # The head goes round the hips.
			var angle := -TAU * smoothstep(0.0, 1.0, share)
			eye = Vector3(sin(angle) * 0.35 * -_way, 1.02 + cos(angle) * 0.65, _z)
			see(eye, facing * Basis(Vector3.BACK, angle))
		Move.SPRING:
			var back := TAU * smoothstep(0.05, 0.95, share)
			eye.y = 1.0 + cos(back) * 0.67 + 0.25 * sin(share * PI)
			see(eye, facing * Basis(Vector3.RIGHT, back))
			if share > 0.48 and _clock - delta < SECONDS[move] * 0.48:
				sound("gym_hall_mat", Vector3(0, 0, _z), -14.0, 1.3)
		Move.HANDSTAND, Move.RISE:
			var over := smoothstep(0.0, 1.0, share)
			if move == Move.RISE:
				over = 1.0 - over
			elif share >= 1.0 and _balance(delta):
				over = 1.0
			eye.y = lerpf(EYES, 0.45, over)
			eye.x = _lean * 0.8 * _way
			see(eye, facing * Basis(Vector3.BACK, _lean * over) * Basis(Vector3.RIGHT, -(PI - 0.35) * over))
			if move == Move.HANDSTAND:
				return
		Move.TURN:
			see(eye, facing * Basis(Vector3.UP, PI * smoothstep(0.0, 1.0, share)))
	if share >= 1.0:
		if move == Move.TURN:
			_way = -_way
		elif move != Move.RISE:
			sound("gym_hall_mat", Vector3(0, 0, _z), -8.0)
		else:
			desk.say_hint(HINT)
			_lean = 0.0
		move = Move.NONE
		if _wait == Move.NONE and pass_length > 0:
			_rested = 0.0


func _balance(delta: float) -> bool:
	_held += delta
	_lean_speed += (_lean * 2.4 + sin(_held * 2.1) * 0.35 + randf_range(-1.0, 1.0) * 1.2 + desk.stick().x * 3.4 - _lean_speed) * delta
	_lean += _lean_speed * delta
	if fmod(_held, 5.0) < delta:
		desk.say_hint("%d seconds     %s" % [roundi(_held), HINT_HAND])
	if absf(_lean) > 0.55 or _held > 60.0:
		sound("gym_hall_slip", Vector3(0, 0.4, _z), -10.0)
		if _held > 5.0:
			judged(5.0 + minf(_held, 25.0) * 0.18)
			fact("gym_handstand")
		pass_length = 0
		_rested = 9.0
		begin(Move.RISE)
		return false
	return true
