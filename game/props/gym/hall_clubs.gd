extends GymHallRig
## Three juggling clubs on a low stool of a stand. Space throws the club that
## has just come down. Early or late, it is dropped.

const HIGH := 0.95
const PAINTS: Array[String] = ["#e4572e r0.4", "#f2b632 r0.4", "#7fb9e0 r0.4"]
const WINDOW := 0.2

var catches := 0
var best := 0

var _clubs: Array[Node3D] = []
var _homes: Array[Transform3D] = []
var _air: Array[float] = [0.0, 0.0, 0.0] # Seconds until each comes down, below 0 in the hand.
var _seconds := 0.95
var _going := false
var _side := 1.0
var _sides: Array[float] = [1.0, -1.0, 1.0]
var _over := 0.0


func _ready() -> void:
	remember()
	look_limit = Vector2(0.5, 0.4)
	for i: int in 3:
		var club := pivot(Vector3.ZERO)
		lathe([Vector2(0, -0.25), Vector2(0.016, -0.25), Vector2(0.018, -0.235), Vector2(0.011, -0.21), Vector2(0.012, -0.06), Vector2(0.03, 0.06), Vector2(0.044, 0.14), Vector2(0.041, 0.19), Vector2(0.024, 0.235), Vector2(0, 0.24)],
				Vector3.ZERO, "#f1ece0 r0.4", club)
		lathe([Vector2(0.0365, 0.095), Vector2(0.0455, 0.14), Vector2(0.0435, 0.18)], Vector3.ZERO, PAINTS[i], club)
		_clubs.append(club)
		_homes.append(Transform3D(Basis(Vector3.BACK, 0.0), Vector3(-0.16 + i * 0.16, 0.85, 0)))
		club.transform = _homes[i]
	open_desk("Juggle the clubs", "[Space]  Throw, then throw each one as it comes down     [Q]  Put them back", Vector3(0.6, 0.6, 0.3), Vector3(0, 0.85, 0.02),
			Vector3(0, EYES, 0.75), Vector3(0, 1.72, 2.5))


func capture() -> Dictionary:
	return {"best": best}


func restore(state: Dictionary) -> void:
	best = int(state.best)


func _mount() -> void:
	catches = 0
	_going = false
	_seconds = 1.05
	_over = 0.0


func _dismount() -> void:
	for i: int in 3:
		_clubs[i].transform = _homes[i]


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		desk.leave()
	elif event.is_action_pressed(&"fire") and _over == 0.0:
		toss()


func toss() -> void:
	if not _going:
		_going = true
		catches = 0
		for i: int in 3:
			_air[i] = _seconds * (i + 1) / 3.0
			_sides[i] = 1.0 if i % 2 == 0 else -1.0
		sound("gym_hall_whoosh", Vector3(0, 1.3, 0.9), -14.0, 1.3)
		return
	var first := _next()
	if _air[first] < WINDOW:
		_throw(first)
	else:
		_drop()


func _next() -> int:
	var first := 0
	for i: int in 3:
		if _air[i] < _air[first]:
			first = i
	return first


func _throw(which: int) -> void:
	catches += 1
	_seconds = maxf(_seconds - 0.012, 0.72)
	_air[which] = _seconds
	_sides[which] = -_sides[which]
	sound("gym_hall_club", Vector3(_sides[which] * 0.2, 1.2, 1.2), -10.0, randf_range(0.93, 1.1))
	if catches >= 3:
		desk.say_hint(str(catches))


func _drop() -> void:
	_over = 0.001
	sound("gym_hall_clubs_fall", Vector3(0, 0, 1.4), -4.0)
	var is_best := catches > best
	best = maxi(best, catches)
	if catches >= 3:
		desk.say_hint("%d catches%s" % [catches, ".  Your best." if is_best else ""])
		fact("gym_clubs")


func _ride(delta: float) -> void:
	see(Vector3(0, EYES, 0.75), Basis(Vector3.UP, PI))
	if _over > 0.0:
		_over += delta
		for i: int in 3:
			var at := _clubs[i].position
			at.y = maxf(at.y - 5.0 * _over * delta, 0.05)
			_clubs[i].position = at
			_clubs[i].rotation.x = lerp_angle(_clubs[i].rotation.x, PI / 2.0, 1.0 - exp(-6.0 * delta))
		if _over > 1.1:
			_over = 0.0
			_going = false
			_seconds = 1.05
		return
	for i: int in 3:
		if not _going:
			_clubs[i].transform = Transform3D(Basis.from_euler(Vector3(0.3, 0, 0.3 * (i - 1))), Vector3(0.22 * (i - 1), 1.28, 1.45))
			continue
		_air[i] -= delta
		var share := clampf(1.0 - _air[i] / _seconds, 0.0, 1.1)
		var from := -_sides[i] * 0.24
		var to := _sides[i] * 0.24
		_clubs[i].position = Vector3(lerpf(from, to, share), 1.28 + HIGH * 4.0 * share * (1.0 - share) * 0.72, 1.5)
		_clubs[i].rotation = Vector3(-TAU * share + 0.4, 0, 0)
	if _going and _air[_next()] < -WINDOW * 0.6:
		_drop()
