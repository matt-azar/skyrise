class_name CathedralRoofKite
extends Prop
## A kite caught on a pinnacle. Tug its string while the wind lifts it, three times, and it comes off.
## Then it can be flown. The origin is under the pinnacle.

const CAUGHT := Vector3(-0.12, 5.05, -0.22)
const REEL := Vector3(0.62, 1.24, -0.12)
const TUGS := 3
const LONG := 15.0

var tugs := 0

var _kite: Node3D
var _tail: Array[MeshInstance3D] = []
var _string: MeshInstance3D
var _loose: MeshInstance3D
var _station: PropStation
var _pull: Interactable
var _steer := Vector2.ZERO
var _place := Vector3.ZERO
var _time := 0.0
var _shake := 0.0
var _flutter: AudioStreamPlayer3D
var _flown := 0.0


func _ready() -> void:
	remember()
	_kite = pivot(CAUGHT)
	var sail := BowlingAssembly.new()
	for q: Array in [[Vector2(0, 0.48), Vector2(-0.34, 0.12), "#1f3f94 r0.8"], [Vector2(0.34, 0.12), Vector2(0, 0.48), "#d9d3c4 r0.9"], [Vector2(-0.34, 0.12), Vector2(0, -0.52), "#d9d3c4 r0.9"], [Vector2(0, -0.52), Vector2(0.34, 0.12), "#1f3f94 r0.8"]]:
		sail.prism(PackedVector2Array([q[0], q[1], Vector2(0, 0.12)]), 0.006, Vector3.ZERO, q[2] as String)
	sail.box(Vector3(0.012, 1.0, 0.012), Vector3(0, -0.02, -0.008), CathedralRoof.ASH)
	sail.box(Vector3(0.68, 0.012, 0.012), Vector3(0, 0.12, -0.008), CathedralRoof.ASH)
	part(sail.build(), Vector3.ZERO, _kite)
	var bow := Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(-0.07, 0.035), Vector2(-0.07, -0.035), Vector2(0, 0), Vector2(0.07, -0.035), Vector2(0.07, 0.035)]), 0.004, Blocks.material("#7d1d2a r0.8"))
	for i: int in 6:
		var bit := part(bow, Vector3.ZERO)
		bit.visibility_range_end = 60.0
		_tail.append(bit)
	var thread := CathedralRoof.rope_mesh(0.0035, "#e8e2d0 r0.9")
	_string = part(thread, Vector3.ZERO)
	_loose = part(Shapes.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.03, -0.9, 0.04), Vector3(0.0, -1.6, 0.02), Vector3(0.05, -2.2, 0.05)]), 0.0035, Blocks.material("#e8e2d0 r0.9"), 5), Vector3(-0.35, 3.45, -0.42))
	var reel := BowlingAssembly.new()
	reel.cylinder(0.025, 0.16, Vector3.ZERO, "#e8e2d0 r0.9", Vector3(0, 0, 90))
	for x: float in [-0.08, 0.08]:
		reel.box(Vector3(0.012, 0.1, 0.05), Vector3(x, 0, 0), CathedralRoof.ASH)
	part(reel.build(), REEL)
	_pull = handle("Tug the string", Vector3(0.3, 1.4, 0.3), Vector3(-0.32, 1.75, -0.4), func(_player: Player) -> void: tug())
	_station = station("Fly the kite", "[A] [D] [W] [S]  Steer      [Esc]  Tie it to the parapet", Vector3(0.36, 0.3, 0.26), REEL, Vector3(0.62, 1.66, -1.0), Vector3(0.62, 4.5, 4.5))
	_station.field_of_view = 80.0
	# It is used from the building's side, so it faces that way. The view stays where it was.
	_station.rotation.y = PI
	_station.view.transform = Transform3D(_station.basis.inverse(), Vector3.ZERO) * _station.view.transform
	_flutter = loop("loop_cathedral_roof_kite", CAUGHT, -10.0, 26.0)
	MobyCraft.only_near(self, 26.0, func(near: bool) -> void:
		if near and tugs >= TUGS:
			_flutter.play()
		else:
			_flutter.stop())
	_show()


func capture() -> Variant:
	return tugs


func restore(state: Variant) -> void:
	tugs = int(state)
	_show()


func is_free() -> bool:
	return tugs >= TUGS


## From 0 to 1, how hard the wind blows at this moment.
func gust() -> float:
	return clampf(0.5 + 0.55 * sin(_time * 1.15) + 0.2 * sin(_time * 2.9), 0.0, 1.0)


func _show() -> void:
	_station.enabled = is_free()
	_pull.enabled = not is_free()
	_loose.visible = not is_free()
	_string.visible = is_free()
	_place = _kite.position if is_free() else CAUGHT
	_move(0.0)


func tug() -> void:
	_shake = 1.0
	if gust() < 0.55:
		sound("cathedral_roof_string", CAUGHT, -8.0, 0.85)
		Captions.say(self, "It holds. Wait for the wind to get under it.", 2.5)
		return
	tugs += 1
	sound("cathedral_roof_string", CAUGHT, -4.0, 1.0 + 0.12 * tugs)
	if not is_free():
		Captions.say(self, "It lifts, and catches again lower down." if tugs == 1 else "Once more.", 2.5)
		return
	sound("cathedral_roof_gust", CAUGHT, 0.0)
	Captions.say(self, "Free. The string runs out through your fingers and holds.", 4.0)
	fact("cathedral_kite")
	_show()
	_flutter.play()


func _process(delta: float) -> void:
	_time += delta
	_shake = move_toward(_shake, 0.0, delta * 1.4)
	_move(delta)
	if _station.in_use():
		_flown += delta
		_steer = (_steer + _station.stick() * delta * 0.9).limit_length(1.0)
		var way := _place - _station.transform * _station.view.position
		var goal := _station.basis.inverse() * Basis.looking_at(way.normalized(), Vector3.UP)
		_station.view.basis = _station.view.basis.orthonormalized().slerp(goal, 1.0 - exp(-3.0 * delta))


func _move(delta: float) -> void:
	if not is_free():
		_kite.position = CAUGHT + Vector3(0, 0.08 * tugs + 0.07 * gust(), 0.0)
		_kite.rotation = Vector3(-0.35 + 0.14 * gust(), 0.5, 0.55 - 0.22 * tugs + 0.12 * gust() + 0.25 * _shake * sin(_time * 40.0))
		_trail(Vector3(0.25, -1, 0).normalized(), 0.2)
		return
	var blows := global_basis.inverse() * CathedralRoofVane.wind(self)
	blows.z = absf(blows.z) * 0.6 + 0.55 # Never back into the building.
	blows = blows.normalized()
	var side := blows.cross(Vector3.UP)
	var sway := Vector2(sin(_time * 0.43) * 0.18, sin(_time * 0.71) * 0.1)
	var angle := clampf(0.72 - _steer.y * 0.42 + sway.y, 0.32, 1.25)
	var way := (blows * cos(angle) + Vector3.UP * sin(angle) + side * (_steer.x * 0.75 + sway.x)).normalized()
	var goal := REEL + way * LONG
	var was := _place
	_place = _place.lerp(goal, 1.0 - exp(-1.3 * delta))
	if delta <= 0.0 and _place.distance_to(CAUGHT) < 1.0 and not is_processing():
		_place = goal # It was flying when the floor was saved.
	var out := (_place - REEL).normalized()
	_kite.position = _place
	_kite.basis = Basis.looking_at(-out, Vector3.UP) * Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.FORWARD, clampf((_place - was).dot(side) * 14.0, -0.7, 0.7) + 0.08 * sin(_time * 9.0))
	CathedralRoof.stretch(_string, REEL, _place)
	_flutter.position = _place
	_trail((blows * 0.8 + Vector3.DOWN * 0.6).normalized(), 0.3)


func _trail(way: Vector3, step: float) -> void:
	var foot := _kite.transform * Vector3(0, -0.52, 0)
	for i: int in _tail.size():
		var along := step * (i + 1)
		_tail[i].position = foot + way * along + Vector3(sin(_time * 6.0 - i * 0.9) * 0.05 * (i + 1), 0, cos(_time * 5.0 - i) * 0.03 * i)
		_tail[i].rotation = Vector3(0.3 * sin(_time * 7.0 - i), 0.5 * sin(_time * 4.0 - i), way.x * 0.8)
