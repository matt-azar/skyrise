class_name HotelReservedTable
extends Prop
## Table four. When the player sits down, dinner comes, one course at a time,
## and only while they look somewhere else. Something eats at the other place.

const COURSES: PackedStringArray = ["soup", "main", "dessert"]
const TITLES: PackedStringArray = ["Clear soup", "Roast beef", "Lemon custard"]
const SETTLE := 4.0 # Seconds at the table before the kitchen notices.
const HEIGHT := 0.745

var course := 0 ## The next one to come. At the end comes the bill.
var plates: Array[HotelCloche] = [null, null] ## The player's, then the guest's.

var _seats: Array[Seat] = []
var _side := 0
var _waited := 0.0
var _busy := false
var _bill: Node3D
var _music_tried := false


func _ready() -> void:
	for i: int in 2:
		var seat := get_node_or_null("Seat%d" % (i + 1)) as Seat
		if seat != null:
			_seats.append(seat)
			seat.used.connect(_on_seated.bind(i))
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"dining_bell":
				_waited = 100.0)


func _on_seated(_player: Player, side: int) -> void:
	if not plates.any(func(plate: HotelCloche) -> bool: return plate != null):
		_side = side
	if course > COURSES.size(): # They came back for another evening.
		course = 0
		_clear_table()
	_waited = 0.0
	if not _busy:
		_wait_on()


## Looks in on the table twice a second for as long as somebody sits there.
func _wait_on() -> void:
	_busy = true
	while is_inside_tree() and is_taken():
		await get_tree().create_timer(0.5, false).timeout
		if is_inside_tree():
			look_in(0.5)
	_busy = false


func is_taken() -> bool:
	return _seats.any(func(seat: Seat) -> bool: return seat.sitter != null)


## One check on the table, `seconds` after the last.
func look_in(seconds: float) -> void:
	if course > COURSES.size():
		return
	var mine := plates[0]
	if mine != null and mine.has_food():
		_waited = 0.0
		return
	_waited += seconds
	if _waited > SETTLE * 0.5 and course == 0 and not _music_tried:
		_music_tried = true # Something to look at.
		var piano := Piano.near(self)
		if piano != null and piano.global_position.distance_to(global_position) < 14.0 and not piano.playing:
			piano.play_roll("prelude_in_c")
	if plates[1] != null and plates[1].has_food() and not _is_watched(1):
		if not plates[1].is_open:
			plates[1].set_open(true)
		plates[1].clear()
	if _waited >= SETTLE and not _is_watched(0) and not _is_watched(1):
		_serve()


func _place(which: int) -> Vector3:
	var toward := -1.0 if (_side == 0) == (which == 0) else 1.0
	return Vector3(0, HEIGHT, toward * 0.3)


func _is_watched(which: int) -> bool:
	var hotel := Hotel.of(self)
	return hotel != null and hotel.is_watched(to_global(_place(which) + Vector3.UP * 0.08))


func _clear_table() -> void:
	for i: int in 2:
		if plates[i] != null:
			plates[i].queue_free()
			plates[i] = null
	if _bill != null:
		_bill.queue_free()
		_bill = null


func _serve() -> void:
	_clear_table()
	_waited = 0.0
	if course == COURSES.size():
		_bring_bill()
		course += 1
		return
	for i: int in 2:
		var plate := HotelCloche.new()
		plate.contents = COURSES[course]
		plate.position = _place(i)
		plate.rotation.y = 0.0 if plate.position.z > 0.0 else PI
		var china := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.085, 0), Vector2(0.142, 0.012), Vector2(0.142, 0.015), Vector2(0.085, 0.007), Vector2(0, 0.007)]), Blocks.material("hotel_china"))
		Blocks.add_mesh(plate, "China", china, Vector3.ZERO)
		add_child(plate)
		plates[i] = plate
	sound("hotel_silver", _place(0), -14.0, 1.1)
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.memory["dinner"] = course + 1
		hotel.tell(&"dinner_served", {"course": COURSES[course]})
	HotelBarTab.add(self, "%s, for two" % TITLES[course])
	course += 1


func _bring_bill() -> void:
	_bill = pivot(_place(0))
	_bill.rotation.y = 0.0 if _bill.position.z > 0.0 else PI
	rounded(Vector3(0.17, 0.008, 0.22), 0.004, Vector3(0, 0.004, 0), "#d4d2cc r0.2 m1", _bill)
	var paper := Document.new()
	paper.name = "Bill"
	paper.text = "hotel_bar/bill"
	paper.position = Vector3(0, 0.011, 0)
	_bill.add_child(paper)
	for i: int in 2:
		ball(0.012, Vector3(0.05, 0.016, 0.085 - i * 0.03), "#e8f0e4 r0.5", _bill).scale.y = 0.6
	sound("page", _place(0), -14.0)
	Blocks.light_from_probes(_bill)
