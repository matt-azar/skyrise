class_name CathedralSchoolBells
extends Prop
## Eight handbells on a cloth, and a card with a tune in numbers. Ring from the card
## with the number keys or the mouse, or pick a bell up and ring it in the hand.
##
## The tune is the Old Hundredth, from the Genevan Psalter of 1551.

const NOTES: Array[int] = [62, 64, 66, 67, 69, 71, 72, 74]
const NAMES: Array[String] = ["D", "E", "F sharp", "G", "A", "B", "C", "high D"]
const TUNE: Array[Array] = [[4, 4, 3, 2, 1, 4, 5, 6], [6, 6, 6, 5, 4, 7, 6, 5], [4, 5, 6, 5, 4, 2, 3, 4], [8, 6, 4, 5, 7, 6, 5, 4]]
const HINT := "[1] to [8] or [Click]  Ring a bell      [Esc]  Step away"
const CARD := Vector3(0, 1.075, -0.215)
const LEAN := -0.2443
const ROW := 0.066
const STEP := 0.0425

signal rang(number: int)

var line := 0
var place := 0
## Lines of the card rung right so far.
var done := 0

var _station: PropStation
var _bells: Array[Node3D] = []
var _taken: Dictionary[int, bool] = {}
var _takers: Array[Interactable] = []
var _card: Node3D
var _mark: MeshInstance3D
var _ticks: Array[Label3D] = []


func _ready() -> void:
	remember()
	for i: int in NOTES.size():
		var bell := pivot(_home(i))
		part(shape(i), Vector3.ZERO, bell)
		_bells.append(bell)
		var tall := 0.16 + 0.10 * grow(i)
		_takers.append(handle("", Vector3(0.2, tall, 0.2), _home(i) + Vector3(0, tall / 2.0, 0), func(player: Player) -> void: _pick(i, player)))
		words(str(i + 1), 0.045, _home(i) + Vector3(0, 0.002, 0.135), Color("e8dcbd"), "serif_bold").rotation.x = -PI / 2.0
	_name_all()
	_card = pivot(CARD)
	_card.rotation.x = LEAN
	box(Vector3(0.44, 0.35, 0.004), Vector3(0, 0, 0.012), "#dccfae r0.9", _card)
	var ink := Color("2a2622")
	words("OLD HUNDREDTH", 0.03, Vector3(0, 0.148, 0.0155), ink, "serif_bold", _card)
	words("G major.  Genevan Psalter, 1551", 0.018, Vector3(0, 0.12, 0.0155), ink, "serif_italic", _card)
	for row: int in TUNE.size():
		for i: int in 8:
			words(str(TUNE[row][i]), 0.042, _spot(row, i), ink, "serif", _card)
		var tick := words("✓", 0.04, _spot(row, 8), Color("7a2a22"), "", _card)
		tick.visible = false
		_ticks.append(tick)
	words("Hold every last note. F.H.", 0.024, Vector3(0, -0.153, 0.0155), Color("25356b"), "hand", _card)
	_mark = box(Vector3(0.036, 0.046, 0.001), Vector3.ZERO, "#e0b860 r0.9 g0.15", _card)
	_station = station("Ring from the card", HINT, Vector3(0.48, 0.4, 0.05), CARD, Vector3(0, 1.62, 1.12), Vector3(0, 0.98, -0.02))
	_station.wants_mouse = true
	_station.field_of_view = 62.0
	_station.pressed.connect(_on_pressed)
	_show()


static func grow(i: int) -> float:
	return 1.0 - i / 7.0


static func _home(i: int) -> Vector3:
	return Vector3(-1.06 + i * 0.302, 0.859, 0.12)


static func _spot(row: int, i: int) -> Vector3:
	return Vector3(-0.17 + i * STEP, 0.07 - row * ROW * 0.92, 0.0155)


## A bell standing on its mouth, its strap on top.
static func shape(i: int) -> ArrayMesh:
	var k := 0.68 + 0.42 * grow(i)
	var bronze := Blocks.material("#b98f45 r0.24 m0.95")
	var strap := PackedVector3Array()
	for j: int in 9:
		var t := j / 8.0
		strap.append(Vector3(sin(t * PI) * 0.032 * cos(t * PI) * 2.0, 0.118 + sin(t * PI) * 0.11, 0) * k)
	return Ironwork.join([
		[Shapes.lathe(_sized([Vector2(0.0, 0.012), Vector2(0.066, 0.004), Vector2(0.074, 0.0), Vector2(0.078, 0.004), Vector2(0.066, 0.028), Vector2(0.054, 0.06), Vector2(0.046, 0.09), Vector2(0.034, 0.107), Vector2(0.012, 0.114), Vector2(0, 0.115)], k), bronze), Vector3.ZERO],
		[Shapes.lathe(_sized([Vector2(0, 0.112), Vector2(0.03, 0.112), Vector2(0.03, 0.118), Vector2(0, 0.119)], k), Blocks.material("#16181f r0.4"), 16), Vector3.ZERO],
		[Shapes.tube(strap, 0.008 * k, Blocks.material("#1f3f94 r0.6"), 6), Vector3.ZERO],
	], "cathedral_school_bell_%d" % i)


static func _sized(points: Array[Vector2], k: float) -> PackedVector2Array:
	var made := PackedVector2Array()
	for point: Vector2 in points:
		made.append(point * k)
	return made


## Rings bell 1 to 8. It counts toward the card wherever it is rung.
func ring(number: int, from: Node3D = null) -> void:
	var i := number - 1
	if from == null and _taken.has(i):
		Captions.say(self, "There is only the mark it left on the cloth.", 2.0)
		return
	Sounds.play(from if from != null else self, "cathedral_school_bell_%d" % NOTES[i], Vector3.ZERO if from != null else _home(i), -4.0)
	if from == null:
		var bell := _bells[i]
		var tween := create_tween()
		tween.tween_property(bell, "position:y", _home(i).y + 0.07, 0.07).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(bell, "rotation:x", -0.7, 0.07)
		tween.tween_property(bell, "rotation:x", 0.25, 0.09)
		tween.tween_property(bell, "rotation:x", 0.0, 0.2)
		tween.parallel().tween_property(bell, "position:y", _home(i).y, 0.24)
	rang.emit(number)
	if number == TUNE[line][place]:
		place += 1
		if place == 8:
			_finish_line()
	elif place > 0 or number != TUNE[line][0]: # Wrong, but the card waits.
		var tween := create_tween()
		for way: float in [0.006, -0.006, 0.0]:
			tween.tween_property(_mark, "position:x", _spot(line, place).x + way, 0.05)
		return
	_show()


func _finish_line() -> void:
	done = maxi(done, line + 1)
	place = 0
	line = (line + 1) % TUNE.size()
	if line == 1:
		Cathedral.keep(self, "handbells")
	elif line == 0:
		Captions.say(self, CathedralSchoolKit.words().bells_done, 6.0)
		await get_tree().create_timer(1.6, false).timeout
		if not is_inside_tree():
			return
		for i: int in [0, 3, 5, 7]: # The bells nobody touched ring on together.
			Sounds.play(self, "cathedral_school_bell_%d" % NOTES[i], _home(i), -10.0)
			await get_tree().create_timer(0.09, false).timeout


func _show() -> void:
	_mark.position = _spot(line, place) - Vector3(0, 0, 0.0008)
	for row: int in _ticks.size():
		_ticks[row].visible = row < done


func _pick(i: int, player: Player) -> void:
	var held := Hands.of(player).item
	if _taken.has(i):
		if held != null and held.id == StringName("handbell:%d" % (i + 1)):
			Hands.of(player).discard()
			_taken.erase(i)
			_bells[i].visible = true
			sound("cathedral_school_tin", _home(i), -14.0, 0.6)
			_name_all()
		return
	_taken[i] = true
	_bells[i].visible = false
	_name_all()
	var bell := Held.new(StringName("handbell:%d" % (i + 1)), "Handbell %d" % (i + 1), Vector3(0.15, 0.22, 0.15))
	bell.verb = "Ring"
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape(i)
	bell.add_child(mesh)
	bell.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0, -0.2)), Vector3(0.24, -0.3, -0.52))
	bell.on_use = func(_player: Player) -> void:
		ring(i + 1, bell)
		var tween := bell.create_tween()
		tween.tween_property(mesh, "rotation:x", -0.9, 0.08)
		tween.tween_property(mesh, "rotation:x", 0.0, 0.25)
	# Wherever it is left, it is back on the cloth when nobody has it.
	bell.tree_exited.connect(func() -> void:
		if bell.is_queued_for_deletion() and _taken.has(i) and is_inside_tree():
			_taken.erase(i)
			_bells[i].visible = true
			_name_all())
	Hands.of(player).take(bell)


func _name_all() -> void:
	for i: int in _takers.size():
		_takers[i].prompt = ("Put back bell %d" if _taken.has(i) else "Take bell %d") % (i + 1)


func _on_pressed(event: InputEvent) -> void:
	var number := Captions.picked(event) + 1
	if number >= 1 and number <= 8:
		ring(number)
		return
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var camera := get_viewport().get_camera_3d()
	var best := 90.0
	var found := -1
	for i: int in _bells.size():
		var away := camera.unproject_position(to_global(_home(i) + Vector3(0, 0.09, 0))).distance_to(click.position)
		if away < best:
			best = away
			found = i
	if found >= 0:
		ring(found + 1)


func capture() -> Dictionary:
	return {"done": done, "line": line}


func restore(state: Dictionary) -> void:
	done = clampi(int(state.get("done", 0)), 0, TUNE.size())
	line = clampi(int(state.get("line", 0)), 0, TUNE.size() - 1)
	place = 0
	_show()
