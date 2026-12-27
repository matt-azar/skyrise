class_name GymRingRope
extends GymRingProp
## A skipping rope on its hook. Each press jumps, and the rope comes faster the
## longer it lasts.
##
## The origin is on the floor at the wall. The player skips at `stand`, looking
## at the wall.

const EYE := 1.67
const HINT := "[Space]  Jump as the rope comes down in front of you      [Esc]  Hang it up"
const GRIP := 0.98
const SLOW := 0.62
const FAST := 0.36
const AIR := 0.34

@export var stand := Vector3(-0.8, 0, 1.5)

var jumps := 0
var best := 0

var _turn := 0.0
var _beat := SLOW
var _air := 0.0 # Seconds of the jump still to come.
var _stopped := 0.0
var _going := false
var _hung: Node3D
var _arc: Node3D
var _station: PropStation


func _ready() -> void:
	remember()
	_hung = pivot(Vector3(0, 1.66, 0.05))
	var grips := Blocks.material("#e4572e r0.45")
	var cord := Blocks.material("#f1ece0 r0.55")
	var loops: Array[Array] = []
	for i: int in 3:
		var path := PackedVector3Array()
		for k: int in 25:
			var angle := TAU * k / 24.0
			path.append(Vector3(sin(angle) * (0.075 + i * 0.012), -0.27 + cos(angle) * (0.27 + i * 0.012), i * 0.011))
		loops.append([Shapes.tube(path, 0.0045, cord, 6), Vector3.ZERO])
	for side: float in [-1.0, 1.0]:
		loops.append([Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.014, 0.002), Vector2(0.016, 0.07), Vector2(0.012, 0.14), Vector2(0, 0.142)]), grips, 14), Vector3(side * 0.04, -0.3, 0.04)])
	part(joined(loops), Vector3.ZERO, _hung)
	_arc = pivot(stand + Vector3(0, GRIP, 0))
	var bow := PackedVector3Array()
	for k: int in 33:
		var x := k / 16.0 - 1.0
		bow.append(Vector3(x * 0.5, -(GRIP - 0.015) * (1.0 - pow(absf(x), 2.6)), 0))
	var rope_parts: Array[Array] = [[Shapes.tube(bow, 0.0045, cord, 6), Vector3.ZERO]]
	for side: float in [-1.0, 1.0]:
		rope_parts.append([Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.014, 0.002), Vector2(0.016, 0.07), Vector2(0.012, 0.14), Vector2(0, 0.142)]), grips, 14),
				Transform3D(Basis(Vector3.BACK, PI / 2.0 * -side), Vector3(side * 0.5, 0, 0))])
	part(joined(rope_parts), Vector3.ZERO, _arc)
	_arc.visible = false
	_station = station("Skip rope", HINT, Vector3(0.24, 0.7, 0.14), Vector3(0, 1.42, 0.07),
			stand + Vector3(0, EYE, 0), Vector3(stand.x, 1.45, 0))
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") or event.is_action_pressed(&"forward"):
			jump())
	set_process(false)


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = int(state)


func jump() -> void:
	if _stopped > 0.0:
		return
	if not _going: # The first swing comes over from behind.
		_going = true
		_turn = 0.45
		return
	if _air <= 0.0:
		_air = AIR


func _process(delta: float) -> void:
	_stopped = maxf(_stopped - delta, 0.0)
	_air = maxf(_air - delta, 0.0)
	if _going:
		var before := _turn
		_turn += delta / _beat
		if floori(_turn) > floori(before):
			_pass()
	# It starts behind the heels, goes over, and comes down in front.
	_arc.rotation.x = -_turn * TAU if _going else lerp_angle(_arc.rotation.x, 0.35, 1.0 - exp(-6.0 * delta))
	var up := sin(PI * _air / AIR) * 0.13
	_station.aim(global_transform * Transform3D(Basis.looking_at(Vector3(stand.x, 1.4, 0) - stand - Vector3(0, EYE, 0)), stand + Vector3(0, EYE + up, 0)))


func _pass() -> void:
	if _air <= 0.02:
		sound(S + "trip", stand, -4.0)
		if jumps > 0:
			tell("%d jumps.%s" % [jumps, " Your best so far." if jumps > best else ""], 2.0)
		best = maxi(best, jumps)
		jumps = 0
		_beat = SLOW
		_going = false
		_stopped = 0.5
		return
	jumps += 1
	_beat = maxf(_beat * 0.985, FAST)
	sound(S + "skip", stand, -8.0, 0.9 + (SLOW - _beat) * 0.8)
	if jumps % 10 == 0:
		tell("%d jumps." % jumps, 1.0)


func _begin() -> void:
	jumps = 0
	_beat = SLOW
	_going = false
	_air = 0.0
	_hung.visible = false
	_arc.visible = true
	_station.say_hint(("Best: %d      " % best if best > 0 else "") + HINT)
	set_process(true)


func _finish() -> void:
	best = maxi(best, jumps)
	_hung.visible = true
	_arc.visible = false
	set_process(false)
	fact("gym_ring_rope")
