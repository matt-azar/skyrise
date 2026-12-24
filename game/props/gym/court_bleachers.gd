extends Prop
## Bleachers that roll out of the wall, four rows on steel wheels. Facing +Z, with
## the wall behind. Folded, the rows stand inside one another.

const ROWS := 4
const DEEP := 0.45
const RISE := 0.3
const LOWEST := 0.42
const LONG := 7.0
const PLACES := 8
const FOLDED := 0.5 ## How far the folded stack stands out from the wall.
const SECONDS := 2.4

var out := 0.0

var _rows: Array[Node3D] = []
var _solids: Array[CollisionShape3D] = []
var _seats: Array[Seat] = []
var _use: Interactable
var _moving := false


func _ready() -> void:
	remember()
	for row: int in ROWS:
		var top := LOWEST + row * RISE
		var node := pivot(Vector3.ZERO)
		var parts := [
			[Blocks.rounded_mesh(Vector3(LONG, 0.04, 0.27), 0.012, "maple"), Vector3(0, top - 0.02, 0.095)],
			[Blocks.box_mesh(Vector3(LONG, RISE - 0.05 if row > 0 else top - 0.06, 0.018), "#1c2b4a r0.6" if row % 2 == 1 else "#e4572e r0.5"),
				Vector3(0, top - 0.04 - (RISE - 0.05) / 2.0 if row > 0 else (top - 0.04) / 2.0 + 0.01, 0.2)],
			[Blocks.box_mesh(Vector3(LONG, 0.03, DEEP - 0.27), "#d9d3c4 r0.6"), Vector3(0, top - RISE + 0.03 if row > 0 else 0.03, -0.13)],
		]
		for end: float in [-1.0, 1.0]:
			parts.append([Blocks.box_mesh(Vector3(0.035, top - 0.05, 0.05), "#8d9296 r0.4 m0.8"), Vector3(end * (LONG / 2.0 - 0.03), (top - 0.05) / 2.0, 0.16)])
			parts.append([Blocks.box_mesh(Vector3(0.035, 0.05, DEEP), "#8d9296 r0.4 m0.8"), Vector3(end * (LONG / 2.0 - 0.03), 0.05, 0.0)])
			parts.append([Blocks.box_mesh(Vector3(0.036, 0.045, 0.275), "#f2b632 r0.5"), Vector3(end * LONG / 2.0, top - 0.02, 0.095)])
		var shown := part(GymCourtMeshes.merge(parts), Vector3.ZERO, node)
		shown.name = "Row"
		_rows.append(node)
		var solid := CollisionShape3D.new()
		solid.shape = BoxShape3D.new()
		(solid.shape as BoxShape3D).size = Vector3(LONG, top, DEEP)
		add_child(solid)
		_solids.append(solid)
	_use = handle("Pull out the bleachers", Vector3(LONG, 0.36, 0.1), Vector3(0, 0.2, FOLDED), _roll)
	_place(out)


func _place(amount: float) -> void:
	out = amount
	for row: int in ROWS:
		var steps := ROWS - 1 - row
		var z := FOLDED - 0.225 + steps * DEEP * amount - (1.0 - amount) * row * 0.012
		_rows[row].position.z = z
		_solids[row].position = Vector3(0, (LOWEST + row * RISE) / 2.0, z)
	_use.position.z = _rows[0].position.z + 0.24
	_use.prompt = "Push in the bleachers" if amount > 0.5 else "Pull out the bleachers"
	_fit_seats(amount > 0.99)


## The seats are there only while the rows are out, since folded rows leave no room for a head.
func _fit_seats(wanted: bool) -> void:
	if wanted != _seats.is_empty():
		return
	if not wanted:
		for seat: Seat in _seats:
			seat.queue_free()
		_seats.clear()
		return
	for row: int in ROWS:
		for place: int in PLACES:
			var seat := Seat.new()
			seat.size = Vector3(LONG / PLACES - 0.02, 0.5, 0.42)
			seat.position = Vector3((place - (PLACES - 1) / 2.0) * LONG / PLACES, LOWEST + row * RISE, 0.08)
			_rows[row].add_child(seat)
			for shape: Node in seat.get_children(): # Up from the plank, not from the floor.
				(shape as Node3D).position.y = 0.2
			_seats.append(seat)


func _roll(player: Player) -> void:
	if _moving:
		return
	if _seats.any(func(seat: Seat) -> bool: return seat.sitter != null):
		Captions.say(self, "Stand up first.", 2.0)
		return
	var goal := 0.0 if out > 0.5 else 1.0
	if goal > 0.5 and _in_the_way(player):
		Captions.say(self, "Stand clear of the bleachers.", 2.0)
		return
	_moving = true
	sound("gym_court_bleachers", Vector3(0, 0.4, 0.8), -3.0)
	var rolling := create_tween()
	rolling.tween_method(_place, out, goal, SECONDS).set_trans(Tween.TRANS_SINE)
	rolling.tween_callback(func() -> void: _moving = false)
	var court := GymCourt.of(self)
	if court != null and goal > 0.5:
		for ball: GymBall in court.balls:
			var at := to_local(ball.global_position)
			if absf(at.x) < LONG / 2.0 + 0.2 and at.z < FOLDED + 1.7 and at.y < 0.5:
				ball.wake()
				ball.velocity = global_basis.z * 1.9


## Steps the player back rather than leave them inside.
func _in_the_way(player: Player) -> bool:
	var at := to_local(player.global_position)
	var edge := FOLDED + DEEP * (ROWS - 1) + Player.RADIUS + 0.06
	if absf(at.x) > LONG / 2.0 + Player.RADIUS or at.z > edge or at.y > 1.0:
		return false
	var step := global_basis.z * (edge - at.z)
	if player.test_move(player.global_transform.translated(Vector3.UP * 0.05), step):
		return true
	var walk := create_tween()
	walk.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var moved := [0.0]
	walk.tween_method(func(t: float) -> void:
		player.carry(step * (t - moved[0]))
		moved[0] = t, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	return false


func capture() -> Variant:
	return out > 0.5


func restore(state: Variant) -> void:
	_place(1.0 if state else 0.0)
