class_name ManagerChart
extends Prop
## The house, one brass lamp to a seat: twelve rows downstairs and four in the
## balcony. It knows where the player last sat. Row F, seat 9 is always lit.

const DOWN: Array[String] = ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L"]
const UP: Array[String] = ["AA", "BB", "CC", "DD"]
const WIDE := 12
const PITCH := Vector2(0.07, 0.066)
const AISLE := 0.09
const FOOT := 1.12 # Height of row A.
const FACE := Vector2(1.26, 1.54)
const MIDDLE := 1.61
const TAKEN := "F 9"

## The seat last sat in, such as "C 4", or "".
var last := ""

var _places: Dictionary[String, Vector3] = {}
var _lit: MultiMesh
var _theater: Theater
var _sweep: Tween
var _full := false


func _ready() -> void:
	remember()
	var sheet := ManagerSheet.new(Vector2i(1260, 1540), _paint)
	add_child(sheet)
	var face := QuadMesh.new()
	face.size = FACE
	face.material = sheet.material(0.35, 0.12)
	part(face, Vector3(0, MIDDLE, 0.041))
	var sockets: Array[Transform3D] = []
	for id: String in _all():
		_places[id] = _place(id)
		sockets.append(Transform3D(Basis.IDENTITY, _places[id]))
	var turned := Basis(Vector3.RIGHT, PI / 2.0)
	var ring := Shapes.lathe(PackedVector2Array([Vector2(0.017, 0), Vector2(0.018, 0.004), Vector2(0.0135, 0.007), Vector2(0.011, 0.003)]), Blocks.material("brass"), 14)
	var rings: Array[Transform3D] = []
	for at: Transform3D in sockets:
		rings.append(Transform3D(turned, at.origin))
	ManagerParts.many(ring, rings, self)
	ManagerParts.many(Shapes.sphere(Vector3(0.022, 0.022, 0.016), Blocks.material("#3a1c0c r0.15"), 10), sockets, self)
	var glow := Shapes.sphere(Vector3(0.0235, 0.0235, 0.019), Blocks.material("#ffc873 g3.4"), 10)
	_lit = ManagerParts.many(glow, sockets, self)
	_lit.visible_instance_count = 0
	handle("Read the chart", Vector3(1.26, 1.3, 0.05), Vector3(0, 1.75, 0.05), func(_by: Player) -> void: _say())
	var lever := pivot(Vector3(0.5, 0.955, 0.045))
	lathe([Vector2(0.02, 0), Vector2(0.02, 0.004), Vector2(0.007, 0.008), Vector2(0.006, 0.03), Vector2(0.01, 0.036), Vector2(0, 0.045)], Vector3.ZERO, "brass", lever).rotation.x = PI / 2.0
	handle("Test the lamps", Vector3(0.2, 0.12, 0.07), Vector3(0.5, 0.96, 0.06), func(_by: Player) -> void:
		var push := create_tween()
		push.tween_property(lever, "position:z", 0.032, 0.06)
		push.tween_property(lever, "position:z", 0.045, 0.2)
		sound("switch", lever.position, -6.0)
		test_lamps())
	FloorManager.when_complete(_find_seats)
	_light_up()
	Blocks.light_from_probes(self)


static func _all() -> Array[String]:
	var ids: Array[String] = []
	for row: String in DOWN + UP:
		for number: int in range(1, WIDE + 1):
			ids.append("%s %d" % [row, number])
	return ids


## Seen from the screen, so seat 1 is on the left.
static func _place(id: String) -> Vector3:
	var row := id.get_slice(" ", 0)
	var number := int(id.get_slice(" ", 1)) - 1
	var x := (number - 5.5) * PITCH.x + (AISLE / 2.0 if number >= 6 else -AISLE / 2.0) * 0.6
	var y := FOOT + DOWN.find(row) * PITCH.y if row in DOWN else FOOT + (DOWN.size() + 0.85 + UP.find(row)) * PITCH.y
	return Vector3(x, y, 0.043)


func _find_seats() -> void:
	if not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(SeatRow.GROUP):
		watch(node as SeatRow)
	_theater = Theater.of(self)
	if _theater != null:
		_theater.changed.connect(_check_film)
		_check_film()


## Listens for somebody sitting down in a row of seats.
func watch(row: SeatRow) -> void:
	for node: Node in row.get_children():
		if node is Seat:
			var place := clampi(roundi(((node as Seat).position.x - SeatRow.seat_x(0)) / SeatRow.PITCH), 0, SeatRow.COUNT - 1)
			(node as Seat).used.connect(func(_by: Player) -> void: sat_in("%s %d" % [row.row, row.first + place]))


func sat_in(id: String) -> void:
	last = id if _places.has(id) else ""
	_light_up()


## With the unlabeled film on the screen, the house is full.
func _check_film() -> void:
	var full := _theater.reel == Theater.UNLABELED and _theater.is_showing()
	if full != _full:
		_full = full
		_light_up()


func lit() -> Array[String]:
	if _full:
		return _all()
	var seats: Array[String] = [TAKEN]
	if not last.is_empty() and last != TAKEN:
		seats.append(last)
	return seats


func _light_up() -> void:
	if _sweep != null:
		_sweep.kill()
	_show(lit())


func _show(seats: Array[String]) -> void:
	for i: int in seats.size():
		_lit.set_instance_transform(i, Transform3D(Basis.IDENTITY, _places[seats[i]]))
	_lit.visible_instance_count = seats.size()


## Row after row comes on, and goes out again.
func test_lamps() -> void:
	if _sweep != null:
		_sweep.kill()
	var ids := _all()
	_show(ids)
	_lit.visible_instance_count = 0
	_sweep = create_tween()
	for row: int in ids.size() / WIDE:
		_sweep.tween_callback(func() -> void:
			_lit.visible_instance_count = (row + 1) * WIDE
			sound("click", _places[ids[row * WIDE]], -16.0, 0.9 + row * 0.04))
		_sweep.tween_interval(0.07)
	_sweep.tween_interval(1.2)
	_sweep.tween_callback(func() -> void:
		sound("switch", Vector3(0, MIDDLE, 0), -8.0, 0.8)
		_light_up())


func _say() -> void:
	if _full:
		Captions.say(self, "Every seat in the house.")
	elif last == TAKEN:
		Captions.say(self, "Row F, seat 9. That was you. It was lit before you sat down.")
	elif last.is_empty():
		Captions.say(self, "One lamp is lit. Row F, seat 9.")
	else:
		Captions.say(self, "Row F, seat 9. And yours: row %s, seat %s." % [last.get_slice(" ", 0), last.get_slice(" ", 1)])


func _paint(on: Control) -> void:
	const INK := Color(0.93, 0.78, 0.48)
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(0.13, 0.018, 0.026))
	var to_page := func(at: Vector3) -> Vector2: return Vector2(630 + at.x * 1000.0, 770 - (at.y - MIDDLE) * 1000.0)
	for edge: float in [18.0, 30.0]:
		on.draw_rect(Rect2(edge, edge, 1260 - edge * 2, 1540 - edge * 2), INK, false, 5.0 if edge < 20.0 else 2.0)
	for corner: Vector2 in [Vector2(30, 30), Vector2(1230, 30), Vector2(30, 1510), Vector2(1230, 1510)]: # Deco steps.
		var way := (Vector2(630, 770) - corner).sign()
		for i: int in 3:
			on.draw_rect(Rect2(corner, way * (66.0 - i * 18.0)).abs(), INK, false, 2.5)
	ManagerSheet.text(on, "THE HALCYON", Vector2(630, 118), "deco", 72, INK, HORIZONTAL_ALIGNMENT_CENTER, 900)
	ManagerSheet.text(on, "SEATS TAKEN TONIGHT", Vector2(630, 172), "sign", 40, INK, HORIZONTAL_ALIGNMENT_CENTER, 900)
	for row: String in DOWN + UP:
		var y: float = (to_page.call(_place(row + " 1")) as Vector2).y
		for x: float in [118.0, 1142.0]:
			ManagerSheet.text(on, row, Vector2(x, y + 12), "deco", 36, INK, HORIZONTAL_ALIGNMENT_CENTER, 100)
	var first: Vector2 = to_page.call(_place("A 1"))
	for number: int in range(1, WIDE + 1):
		ManagerSheet.text(on, str(number), Vector2((to_page.call(_place("A %d" % number)) as Vector2).x, first.y + 54), "sign_light", 24, INK, HORIZONTAL_ALIGNMENT_CENTER, 60)
	var split: float = ((to_page.call(_place("L 1")) as Vector2).y + (to_page.call(_place("AA 1")) as Vector2).y) / 2.0
	on.draw_line(Vector2(180, split), Vector2(480, split), INK, 2.5)
	on.draw_line(Vector2(780, split), Vector2(1080, split), INK, 2.5)
	ManagerSheet.text(on, "BALCONY", Vector2(630, split + 11), "deco", 34, INK, HORIZONTAL_ALIGNMENT_CENTER, 300)
	# The screen, with its light coming off it.
	var screen := first.y + 128.0
	for i: int in 15:
		var way := (i - 7) / 7.0
		on.draw_line(Vector2(630 + way * 290, screen - 14), Vector2(630 + way * 360, screen - 44), Color(INK, 0.5), 2.0, true)
	on.draw_rect(Rect2(320, screen - 8, 620, 12), INK)
	ManagerSheet.text(on, "SCREEN", Vector2(630, screen + 52), "deco", 40, INK, HORIZONTAL_ALIGNMENT_CENTER, 400)
	ManagerSheet.text(on, "TEST", Vector2(1130, screen + 62), "sign_light", 22, INK, HORIZONTAL_ALIGNMENT_CENTER, 100)


func capture() -> String:
	return last


func restore(state: String) -> void:
	sat_in(state)
