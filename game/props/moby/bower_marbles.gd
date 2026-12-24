extends Prop
## A ring on the ground where the priests' children play marbles with the last
## few bones of the tail. Anyone may.

const RING := 0.34
const FIELD := 0.62
const BONE := 0.021
const COUNT := 9
const SLOW := 0.42 # Meters per second lost each second

## x and z of each bone. The first is the shooter's.
var at: Array[Vector2] = []
var speed: Array[Vector2] = []
var aim := 0.0
var power := 0.0
var shots := 0

var _station: PropStation
var _balls: Array[MeshInstance3D] = []
var _pointer: MeshInstance3D
var _shooting := false
var _click := 0.0


func _ready() -> void:
	remember()
	var ring: Array[Vector3] = []
	for i: int in 33:
		ring.append(Vector3(cos(TAU * i / 32.0) * RING, 0.022 + 0.004 * sin(i * 2.6), sin(TAU * i / 32.0) * RING) * Vector3(1 + 0.02 * sin(i * 1.7), 1, 1 + 0.02 * cos(i * 2.3)))
	cylinder(FIELD + 0.03, 0.02, Vector3(0, 0.01, 0), "moby_sand_loose") # Sand, raked smooth
	tube(ring, 0.007, "#5f7f30 r0.7")
	for i: int in COUNT:
		_balls.append(ball(BONE if i else BONE * 1.35, Vector3.ZERO, "#ddd2b8 r0.35" if i else "#8a3a2a r0.35"))
	_pointer = box(Vector3(0.006, 0.004, 0.16), Vector3.ZERO, "#d9a441 g0.5")
	_pointer.hide()
	_set_out()
	_station = station("Play marbles with the tail", "", Vector3(1.2, 0.3, 1.2), Vector3(0, 0.12, 0), Vector3(0, 1.12, 0.72), Vector3(0, 0, 0.05))
	_station.field_of_view = 55.0
	_station.began.connect(func() -> void:
		_describe()
		_pointer.show())
	_station.finished.connect(func() -> void:
		_pointer.hide()
		power = 0.0)
	set_physics_process(false)
	_station.began.connect(set_physics_process.bind(true))


func _set_out() -> void:
	at = [Vector2(0, RING + 0.14)]
	speed = [Vector2.ZERO]
	for i: int in COUNT - 1:
		at.append(Vector2.from_angle(TAU * i / 7.0) * 0.105 if i < 7 else Vector2.ZERO)
		speed.append(Vector2.ZERO)
	shots = 0
	_show()


func out() -> int:
	var count := 0
	for i: int in range(1, COUNT):
		if at[i].length() > RING:
			count += 1
	return count


func _describe() -> void:
	_station.say_hint("[A] [D]  Aim      Hold [Space]  Flick      %d of %d out in %d" % [out(), COUNT - 1, shots])


func _physics_process(delta: float) -> void:
	var rolling := false
	for i: int in COUNT:
		if speed[i].length() > 0.004:
			rolling = true
	if rolling:
		for step: int in 3:
			_roll(delta / 3.0)
	elif _shooting: # Everything has come to rest.
		_shooting = false
		if out() == COUNT - 1:
			sound("moby_bower_rattle", Vector3.ZERO, -8.0)
			Captions.say(self, "All out in %d. “Thus we see how that the spine of even the hugest of living things tapers off at last into simple child’s play.”" % shots, 7.0)
			fact("moby_bower_marbles")
			_set_out()
		else:
			at[0] = Vector2(0, RING + 0.14)
			speed[0] = Vector2.ZERO
		_describe()
	if _station.in_use() and not rolling and not _shooting:
		aim = clampf(aim + _station.stick().x * delta * 0.9, -0.75, 0.75)
		if _station.is_held():
			power = minf(power + delta * 0.9, 1.0)
		elif power > 0.0:
			flick(power)
			power = 0.0
	elif not _station.in_use() and not rolling:
		set_physics_process(false)
	_click = maxf(_click - delta, 0.0)
	_show()


func flick(force: float) -> void:
	shots += 1
	_shooting = true
	speed[0] = Vector2(sin(aim), -cos(aim)) * (0.25 + 1.0 * force)
	sound("moby_bower_marble", Vector3(at[0].x, 0.03, at[0].y), -12.0, 1.25)
	set_physics_process(true)


func _roll(delta: float) -> void:
	for i: int in COUNT:
		at[i] += speed[i] * delta
		speed[i] = speed[i].move_toward(Vector2.ZERO, SLOW * delta)
		if at[i].length() > FIELD: # The edge of the sand
			at[i] = at[i].normalized() * FIELD
			speed[i] = Vector2.ZERO
	for i: int in COUNT:
		for j: int in range(i + 1, COUNT):
			var way := at[j] - at[i]
			var touch := BONE * (2.0 if i else 2.35)
			if way.length() < touch and way.length() > 0.0001:
				var n := way.normalized()
				var hit := (speed[i] - speed[j]).dot(n)
				at[j] += n * (touch - way.length()) * 0.5
				at[i] -= n * (touch - way.length()) * 0.5
				if hit > 0.0:
					speed[i] -= n * hit * 0.92
					speed[j] += n * hit * (0.92 if i else 1.1)
					if _click <= 0.0:
						_click = 0.05
						sound("moby_bower_marble", Vector3(at[i].x, 0.03, at[i].y), linear_to_db(clampf(hit, 0.05, 1.0)) - 6.0, randf_range(0.95, 1.1))


func _show() -> void:
	for i: int in COUNT:
		var moved := Vector3(at[i].x, 0.02 + BONE * (1.0 if i else 1.35), at[i].y) - _balls[i].position
		moved.y = 0.0
		if moved.length() > 0.0005 and moved.length() < 0.2:
			_balls[i].global_rotate(global_basis * Vector3(moved.z, 0, -moved.x).normalized(), moved.length() / BONE)
		_balls[i].position = Vector3(at[i].x, 0.02 + BONE * (1.0 if i else 1.35), at[i].y)
	_pointer.position = Vector3(at[0].x, 0.026, at[0].y) + Vector3(sin(aim), 0, -cos(aim)) * (0.13 + 0.05 * power)
	_pointer.rotation.y = -aim
	_pointer.scale.z = 1.0 + power


func capture() -> Dictionary:
	return {"at": at.map(func(p: Vector2) -> Array: return [snappedf(p.x, 0.001), snappedf(p.y, 0.001)]), "shots": shots}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("at", [])
	if saved.size() == COUNT:
		for i: int in COUNT:
			at[i] = Vector2(saved[i][0], saved[i][1])
			speed[i] = Vector2.ZERO
		at[0] = Vector2(0, RING + 0.14)
	shots = int(state.get("shots", 0))
	_show()
