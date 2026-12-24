class_name RomeHeavensRun
extends Prop
## The thunder run: iron shot let go at the top of a wooden trough that goes to and fro
## across the whole loft, and lifted back up in buckets. tools/floors/rome_heavens.py lays
## out the trough and writes its line to data/julius_caesar/heavens_run.json.

const LINE := "res://data/julius_caesar/heavens_run.json"
const BALLS := 5
const RADIUS := 0.082
const LIFT_SECONDS := 9.0
const GAP := 0.4

enum { WAITING, ROLLING, LANDED, RISING }

## How many have been let go.
var times := 0

var _points := PackedVector3Array()
var _starts := PackedFloat32Array() # How far along the line each point is.
var _drops: Array[int] = [] # The points where a ball falls from one trough to the next.
var _long := 0.0
var _balls: Array[Dictionary] = []
var _buckets: Node3D
var _gate: Node3D
var _foot := Vector3.ZERO
var _top := Vector3.ZERO
var _turned := 0.0


func _enter_tree() -> void:
	add_to_group(&"rome_heavens_run")


func _ready() -> void:
	var data := Building.read_json(LINE)
	for at: Array in data.points:
		_points.append(Vector3(at[0], at[1], at[2]) - Vector3(position.x, 0, position.z))
	for i: int in _points.size():
		_starts.append(_long)
		if i < _points.size() - 1:
			_long += _points[i].distance_to(_points[i + 1])
	for i: float in data.drops:
		_drops.append(int(i))
	_foot = Vector3(data.lift[0], 0.5, data.lift[1]) - Vector3(position.x, 0, position.z)
	_top = Vector3(_foot.x, 4.62, _foot.z)
	for i: int in BALLS:
		var node := pivot(Vector3.ZERO)
		ball(RADIUS, Vector3.ZERO, "#2f2f31 r0.42 m0.8", node)
		ball(0.02, Vector3(0, RADIUS - 0.012, 0), "#8b7a58 r0.6", node) # So that it can be seen to roll.
		ball(0.02, Vector3(RADIUS - 0.012, 0, 0), "#8b7a58 r0.6", node)
		var speaker := loop("loop_rome_heavens_roll", Vector3.ZERO, -4.0, 26.0, node)
		speaker.unit_size = 5.0
		_balls.append({"node": node, "state": WAITING, "at": 0.0, "speed": 0.0, "speaker": speaker, "place": i})
	_make_lift()
	_gate = pivot(_points[0] + Vector3(0, 0.02, 0))
	box(Vector3(0.03, 0.2, 0.24), Vector3.ZERO, "#5a3a22 r0.7", _gate)
	var pull := Vector3(data.pull[0], 1.35, data.pull[1]) - Vector3(position.x, 0, position.z)
	handle("Let go a cannonball", Vector3(0.3, 0.7, 0.3), pull, func(_player: Player) -> void: work())
	_place()
	set_process(false)


## Lets the next ball go. False if none is up there.
func work(_now := true, _kept := true) -> bool:
	var next := _first()
	if next.is_empty():
		sound("rome_heavens_tick", _points[0], -4.0)
		return false
	times += 1
	next.state = ROLLING
	next.at = 0.0
	next.speed = 0.9
	(next.speaker as AudioStreamPlayer3D).play()
	sound("rome_heavens_rope", _points[0], -10.0)
	var tween := create_tween()
	tween.tween_property(_gate, "position:y", _points[0].y + 0.22, 0.12)
	tween.tween_property(_gate, "position:y", _points[0].y + 0.02, 0.3).set_delay(0.35)
	for one: Dictionary in _balls:
		if one.state == WAITING:
			one.place = int(one.place) - 1
	set_process(true)
	return true


## For the storm that goes on by itself: only while nobody is looking at the top.
func release_unseen() -> void:
	var rome := Rome.of(self)
	if rome != null and not rome.is_watched(to_global(_points[0])):
		work()


func waiting() -> int:
	return _balls.filter(func(one: Dictionary) -> bool: return one.state == WAITING).size()


func rolling() -> int:
	return _balls.filter(func(one: Dictionary) -> bool: return one.state == ROLLING).size()


func _first() -> Dictionary:
	for one: Dictionary in _balls:
		if one.state == WAITING and int(one.place) == 0:
			return one
	return {}


func _process(delta: float) -> void:
	var busy := false
	for one: Dictionary in _balls:
		match int(one.state):
			ROLLING:
				busy = true
				_roll(one, delta)
			LANDED:
				busy = true
				one.at = float(one.at) + delta
				if float(one.at) > 1.6 and not _balls.any(func(other: Dictionary) -> bool: return other.state == RISING and float(other.at) < 0.16):
					one.state = RISING
					one.at = 0.0
			RISING:
				busy = true
				one.at = float(one.at) + delta / LIFT_SECONDS
				if float(one.at) >= 1.0:
					one.place = waiting()
					one.state = WAITING
					sound("rome_heavens_tick", _points[0], -6.0)
	if _balls.any(func(one: Dictionary) -> bool: return one.state == RISING):
		var before := _turned
		_turned += delta * (_top.y - _foot.y) / LIFT_SECONDS
		_buckets.position.y = fposmod(_turned, 0.6)
		if floori(_turned / 0.3) > floori(before / 0.3):
			sound("rome_heavens_tick", Vector3(_foot.x, 1.4, _foot.z), -14.0, 0.8)
	_place()
	if not busy:
		set_process(false)


func _roll(one: Dictionary, delta: float) -> void:
	var before := float(one.at)
	var part_now := _part_at(before)
	var fall := (_points[part_now].y - _points[part_now + 1].y) / _points[part_now].distance_to(_points[part_now + 1])
	one.speed = clampf(float(one.speed) + (7.0 * fall - 0.055 * float(one.speed)) * delta, 0.5, 4.6)
	one.at = before + float(one.speed) * delta
	for other: Dictionary in _balls: # Nobody rolls through anybody.
		if other != one and other.state == ROLLING and float(other.at) > before and float(other.at) - GAP < float(one.at):
			one.at = maxf(float(other.at) - GAP, before)
			one.speed = minf(float(one.speed), float(other.speed))
	var now := _part_at(float(one.at))
	if now > part_now and now in _drops:
		sound("rome_heavens_step", _points[now], -2.0, randf_range(0.92, 1.1))
		one.speed = float(one.speed) * 0.8
	var speaker: AudioStreamPlayer3D = one.speaker
	speaker.pitch_scale = 0.7 + 0.16 * float(one.speed)
	speaker.volume_db = -11.0 + 2.2 * float(one.speed)
	(one.node as Node3D).rotate_object_local(Vector3.RIGHT, -float(one.speed) * delta / RADIUS)
	if float(one.at) >= _long:
		speaker.stop()
		sound("rome_heavens_box", _points[-1], 0.0, randf_range(0.94, 1.06))
		one.state = LANDED
		one.at = 0.0


func _part_at(along: float) -> int:
	for i: int in range(_points.size() - 2, -1, -1):
		if along >= _starts[i]:
			return i
	return 0


func _place() -> void:
	for one: Dictionary in _balls:
		var node: Node3D = one.node
		match int(one.state):
			WAITING: # In the rack behind the gate.
				var back := (_points[0] - _points[1]).normalized()
				node.position = _points[0] + back * (0.13 + 0.175 * int(one.place))
			ROLLING:
				var i := _part_at(float(one.at))
				node.position = _points[i].lerp(_points[i + 1], clampf((float(one.at) - _starts[i]) / (_starts[i + 1] - _starts[i]), 0.0, 1.0))
			LANDED:
				node.position = _points[-1].lerp(_foot, smoothstep(0.7, 1.6, float(one.at)))
			RISING:
				node.position = _foot.lerp(_top, float(one.at))


func _make_lift() -> void:
	_buckets = pivot(Vector3(_foot.x, 0, _foot.z))
	for i: int in 7:
		var y := 0.42 + 0.6 * i
		box(Vector3(0.2, 0.02, 0.2), Vector3(0, y - 0.09, 0), "#5a3a22 r0.7", _buckets)
		for x: float in [-0.1, 0.1]:
			box(Vector3(0.015, 0.1, 0.2), Vector3(x, y - 0.05, 0), "#5a3a22 r0.7", _buckets)
	RomeHeavensKit.merge(_buckets)
