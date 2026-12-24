class_name RomeStreetBarber
extends Prop
## A barber's stool. Nobody is in the shop. Sit facing the street and the shears start,
## close behind. They stop when anyone turns to look.

const SNIPS := 6
const HAIR: Array[String] = ["#2a1c14 r0.8", "#3a281c r0.8", "#1d1512 r0.8"]

var cuts := 0

var _shears: Node3D
var _locks: Node3D
var _seat: Seat
var _wait := 0.0
var _snips := 0


func _ready() -> void:
	remember()
	_shears = pivot(Vector3(0.62, 0.925, -0.98)) # On the shelf behind.
	var made := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]: # One springy piece of iron, as Roman shears were.
		made.tube([Vector3(0.0, 0, 0.1), Vector3(side * 0.028, 0, 0.09), Vector3(side * 0.03, 0, 0.05), Vector3(side * 0.012, 0, -0.01)], 0.005, "#6f6e6b r0.35 m0.75")
		made.prism(PackedVector2Array([Vector2(side * 0.004, 0), Vector2(side * 0.02, 0), Vector2(side * 0.003, 0.13)]), 0.003, Vector3(0, 0.002 * side, -0.01), "#8d8c88 r0.3 m0.75", Vector3(-90, 0, 0))
	part(made.build(), Vector3.ZERO, _shears)
	_locks = pivot(Vector3.ZERO)
	handle("Try the shears", Vector3(0.3, 0.2, 0.3), Vector3(0.62, 0.97, -0.95), func(_player: Player) -> void:
		sound("rome_street_shears", Vector3(0.62, 0.95, -0.95), -6.0)
		Captions.say(self, "Sharp. Warm, too, as if someone had just put them down."))
	_seat = find_children("*", "Seat", true, false)[0] as Seat
	_seat.prompt = "Sit for a haircut"
	_seat.used.connect(func(_player: Player) -> void:
		_snips = 0
		_wait = 3.0
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	var player := _seat.sitter
	if player == null:
		set_process(false)
		_shears.show()
		_shears.rotation.y = cuts * 1.3
		if _snips >= SNIPS:
			cuts += 1
			_sweep()
			Captions.say(self, "Shorter. There’s air on your neck where there wasn’t any." if cuts == 1 else "Shorter still.")
		return
	var turned := absf(wrapf(player.yaw - _seat.facing(), -PI, PI))
	if turned > 1.25: # Looking round. Everything is where it was.
		_shears.show()
		_wait = maxf(_wait, 2.2)
		return
	if turned < 0.8:
		_wait -= delta
	if _wait < 0.0:
		_shears.hide()
		_snips += 1
		_wait = randf_range(0.7, 2.0) if _snips % 4 != 0 else 3.2
		var side := -1.0 if _snips % 2 == 0 else 1.0
		sound("rome_street_shears", _seat.position + Vector3(0.14 * side, 0.85, -0.2), -11.0, randf_range(0.95, 1.08))
		if _snips == SNIPS:
			_sweep(1)


## Hair on the floor, a little more each time.
func _sweep(more := 0) -> void:
	for old: Node in _locks.get_children():
		old.queue_free()
	var many := mini((cuts + more) * 16, 90)
	if many == 0:
		return
	var made := BowlingAssembly.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for i: int in many:
		var turn := dice.randf() * TAU
		var out := dice.randf_range(0.26, 0.6)
		var bend := dice.randf_range(0.01, 0.03)
		var way := Vector3(cos(turn + 1.3), 0, sin(turn + 1.3)) * dice.randf_range(0.015, 0.035)
		var at := Vector3(cos(turn) * out, 0.004, sin(turn) * out)
		var aside := way.cross(Vector3.UP).normalized() * bend
		made.tube([at - way, at - way * 0.6 + aside * 0.65, at + aside, at + way * 0.6 + aside * 0.65, at + way], 0.0018, HAIR[i % 3], 4)
	part(made.build(), Vector3.ZERO, _locks)


func capture() -> Variant:
	return cuts


func restore(state: Variant) -> void:
	cuts = int(state)
	_sweep()
