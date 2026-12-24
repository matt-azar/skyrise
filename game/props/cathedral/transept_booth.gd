class_name CathedralTranseptBooth
extends Prop
## The listening booth. Each seat has its own list of recordings: psalms on the left, and the
## story of Saint Maren on the right. They are in data/cathedral/transept.json.

enum { PSALMS, STORY }

const PLACES: Array[float] = [-0.625, 0.625] ## x of the two seats.
const SETTLE := 0.8 ## Seconds after sitting down before the list appears.

var side := -1 ## Where the player sits, or -1.

var _seats: Array[Seat] = []
var _voice: Voice
var _curtains: Array[MeshInstance3D] = []
var _drawn: Array[bool] = [false, false]
var _left: Array = [] # Lines of the recording still to come.
var _visit := 0 # Counts sittings, so an old one's timer falls silent.


func _ready() -> void:
	remember()
	for node: Node in get_children():
		if node is Seat:
			_seats.append(node as Seat)
			(node as Seat).used.connect(func(_player: Player) -> void: _sit(PSALMS if (node as Seat).position.x < 0.0 else STORY))
	_voice = Voice.add_to(self, Vector3(0.4, 1.5, 0.3), -6.0)
	_voice.said.connect(func(_id: String) -> void: _go_on())
	for i: int in 2:
		_build_curtain(i)
	set_process(false)
	set_process_unhandled_input(false)


func _build_curtain(i: int) -> void:
	var points := PackedVector2Array()
	for k: int in 33: # Pleats, drawn out along x and seen from above.
		points.append(Vector2(k / 32.0, 0.022 * sin(k * PI / 2.0)))
	for k: int in range(32, -1, -1):
		points.append(Vector2(k / 32.0, 0.022 * sin(k * PI / 2.0) + 0.006))
	tube([Vector3(PLACES[i] - 0.55, 2.13, 0.86), Vector3(PLACES[i] + 0.55, 2.13, 0.86)], 0.008, CathedralTransept.BRASS)
	var cloth := part(Shapes.prism(points, 1.86, Blocks.material("cathedral_transept_blue")), Vector3(PLACES[i] - 0.54, 1.19, 0.86))
	cloth.rotation.x = PI / 2.0
	_curtains.append(cloth)
	_hang(0.16, i)
	var pull := handle("Draw the curtain", Vector3(0.2, 1.7, 0.1), Vector3(PLACES[i] - 0.46, 1.1, 0.86), func(_player: Player) -> void:
		_drawn[i] = not _drawn[i]
		sound("cathedral_transept_curtain", Vector3(PLACES[i], 1.4, 0.86), -6.0)
		create_tween().set_trans(Tween.TRANS_SINE).tween_method(_hang.bind(i), 0.92 if not _drawn[i] else 0.16, 0.92 if _drawn[i] else 0.16, 0.8))
	pull.name = "Curtain%d" % i


func _hang(share: float, i: int) -> void:
	_curtains[i].scale.x = share * 1.09


func _sit(where: int) -> void:
	side = where
	_left = []
	_visit += 1
	var visit := _visit
	set_process(true)
	set_process_unhandled_input(true)
	_voice.position.x = PLACES[side]
	await get_tree().create_timer(SETTLE, false).timeout
	if visit == _visit and side >= 0:
		_offer()


## The recordings for this seat: [{"title", "lines"}].
func recordings() -> Array:
	return (CathedralTransept.data().booth as Array)[side]


func _offer() -> void:
	Captions.offer(self, recordings().map(func(each: Dictionary) -> String: return each.title))


func play(which: int) -> void:
	if side < 0 or which < 0 or which >= recordings().size():
		return
	Captions.offer(self, [])
	_left = (recordings()[which].lines as Array).duplicate()
	fact("cathedral_booth")
	_go_on()


## The next line of the recording, or the list again after the last.
func _go_on() -> void:
	if side < 0:
		return
	if _left.is_empty():
		_offer()
	else:
		_voice.speak("cathedral_transept/" + String(_left.pop_front()))


func _unhandled_input(event: InputEvent) -> void:
	if Captions.is_asking(self):
		var which := Captions.picked(event)
		if which >= 0 and which < recordings().size():
			get_viewport().set_input_as_handled()
			play(which)


func _process(_delta: float) -> void:
	for seat: Seat in _seats:
		if seat.sitter != null:
			return
	# They have got up.
	side = -1
	_visit += 1
	_left = []
	_voice.quiet()
	Captions.offer(self, [])
	set_process(false)
	set_process_unhandled_input(false)


func capture() -> Dictionary:
	return {"drawn": _drawn}


func restore(state: Dictionary) -> void:
	var drawn: Array = state.get("drawn", [false, false])
	for i: int in 2:
		_drawn[i] = bool(drawn[i])
		_hang(0.92 if _drawn[i] else 0.16, i)
