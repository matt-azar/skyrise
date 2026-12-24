class_name DinerYardSeesaw
extends Prop
## A seesaw for two. Sit down on one end, and after a while somebody sits on the
## other. They push off in their turn, and they never let go suddenly.

const TILT := 0.26 # Radians, with one end on the ground.
const HALF := 1.42
const PIVOT := 0.52
const ARRIVE := 5.0 # Seconds until the other end is taken.

## How far it leans: positive is +Z down.
var lean := TILT
var speed := 0.0
var seats: Array[PierSeat] = []
var is_shared := false

var _board: Node3D
var _alone := 0.0
var _wait := 0.0
var _down := 1.0 # Which end is on the ground: 1 for +Z.


func _ready() -> void:
	remember()
	process_priority = -2
	_board = pivot(Vector3(0, PIVOT, 0))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.24, 0.045, HALF * 2 + 0.3), 0.014, Vector3(0, 0.05, 0), DinerYard.TURQUOISE)
	made.rounded(Vector3(0.2, 0.004, 0.34), 0.001, Vector3(0, 0.074, 0), "#9b8a68 r0.7")
	made.cylinder(0.035, 0.34, Vector3(0, 0.012, 0), DinerYard.IRON, Vector3(0, 0, 90), 14)
	for end: float in [-1.0, 1.0]:
		made.rounded(Vector3(0.21, 0.004, 0.36), 0.001, Vector3(0, 0.074, end * (HALF - 0.02)), "#b39a70 r0.6") # Bare wood, polished by sitting.
		made.tube([Vector3(-0.17, 0.32, end * (HALF - 0.36)), Vector3(0.17, 0.32, end * (HALF - 0.36))], 0.014, DinerYard.STEEL, 10)
		made.tube([Vector3(0, 0.06, end * (HALF - 0.4)), Vector3(0, 0.32, end * (HALF - 0.36))], 0.014, DinerYard.STEEL, 8)
		for side: float in [-1.0, 1.0]:
			made.cylinder(0.019, 0.09, Vector3(side * 0.14, 0.32, end * (HALF - 0.36)), DinerYard.CHERRY, Vector3(0, 0, 90), 12)
	made.prism(PackedVector2Array([Vector2(-0.07, 0.02), Vector2(-0.02, 0.025), Vector2(0, 0.075), Vector2(0.02, 0.025), Vector2(0.07, 0.02), Vector2(0.03, -0.015), Vector2(0.045, -0.065), Vector2(0, -0.035), Vector2(-0.045, -0.065), Vector2(-0.03, -0.015)]), 0.004, Vector3(0, 0.0735, 0.7), DinerYard.BUTTER, Vector3(-90, 0, 0))
	part(made.build(), Vector3.ZERO, _board)
	for i: int in 2:
		var end := -1.0 if i == 0 else 1.0
		var mount := pivot(Vector3(0, 0.08, end * HALF), _board)
		mount.rotation.y = 0.0 if end > 0.0 else PI # Facing each other.
		var seat := PierSeat.add(self, "Sit on the seesaw", "[Space]  Push off      [Esc]  Get off", Vector3(0.5, 0.9, 0.5), Vector3(0, 0.55, end * HALF), mount, Vector3(0, 0.74, 0.04))
		seat.name = "End%d" % (i + 1)
		seat.began.connect(func() -> void:
			_alone = 0.0
			is_shared = false
			set_process(true))
		seat.finished.connect(func() -> void: is_shared = false)
		seat.pressed.connect(func(event: InputEvent) -> void:
			if event.is_action_pressed(&"fire") and not event.is_echo():
				push(end))
		seats.append(seat)
	handle("Tip the seesaw", Vector3(0.34, 0.24, 0.6), Vector3(0, PIVOT + 0.08, 0), func(_by: Player) -> void:
		speed -= signf(lean) * 1.5
		set_process(true)).name = "Tip"
	var shy := Timer.new()
	shy.wait_time = 47.0
	shy.autostart = true
	shy.timeout.connect(_tip_unseen)
	add_child(shy)
	_board.rotation.x = lean
	set_process(false)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return signf(lean)


func restore(state: Variant) -> void:
	lean = TILT * (1.0 if float(state) >= 0.0 else -1.0)
	_down = signf(lean)
	_board.rotation.x = lean


func rider() -> float:
	return -1.0 if seats[0].in_use() else 1.0 if seats[1].in_use() else 0.0


## Kicks off the ground at one end.
func push(end: float) -> void:
	if lean * end > TILT * 0.8:
		speed = -end * (1.75 if is_shared else 0.95)
		sound("diner_yard_seesaw", Vector3(0, 0.1, end * HALF), -14.0, 1.25)


func _tip_unseen() -> void:
	var diner := Diner.of(self)
	if rider() == 0.0 and diner != null and not is_processing() and randf() < 0.5 and not diner.is_watched(to_global(Vector3(0, 0.6, 0))):
		lean = -lean
		_down = signf(lean)
		_board.rotation.x = lean


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var me := rider()
	if me != 0.0:
		_alone += delta
		if not is_shared and _alone > ARRIVE:
			is_shared = true
			_wait = 0.9
			sound("creak", Vector3(0, 0.5, -me * HALF), -20.0, 1.5)
			fact("diner_seesaw_shared")
	# With both ends taken it nearly balances, so whoever is up comes down slowly.
	var heavy := 0.0
	if is_shared:
		heavy = signf(lean) * 0.55 if absf(lean) > 0.02 else 0.0
	elif me != 0.0:
		heavy = me * 3.4
	else:
		heavy = signf(lean if absf(lean) > 0.01 else 1.0) * 1.6
	speed = (speed + heavy * delta) * exp(-0.25 * delta)
	var before := lean
	lean += speed * delta
	if absf(lean) >= TILT:
		lean = signf(lean) * TILT
		if absf(before) < TILT:
			sound("diner_yard_seesaw", Vector3(0, 0.1, signf(lean) * HALF), -9.0 - 8.0 * clampf(1.0 - absf(speed), 0.0, 1.0), randf_range(0.95, 1.05))
			_down = signf(lean)
			_wait = 0.45
		speed = 0.0
		if is_shared and _down == -me: # Their turn.
			_wait -= delta
			if _wait <= 0.0:
				push(_down)
		elif is_shared and _wait > 0.0 and before == lean: # The first time, they sit down hard enough to lift you.
			_wait -= delta
			if _wait <= 0.0 and _alone < ARRIVE + 1.5:
				speed = -me * 1.6
	elif is_shared and _down == me and _alone < ARRIVE + 1.5:
		speed += -me * delta * 1.2
	_board.rotation.x = lean
	if me == 0.0 and absf(lean) >= TILT and speed == 0.0:
		set_process(false)
