class_name RomeCaesarTablet
extends Prop
## The dream, to be put together twice: once as Calpurnia tells it and once as Decius does.
## One side of the stone each. Every piece fits both sides and means something else.

const PIECES: Array[String] = ["The statue", "The hundred spouts", "The blood", "The smiling Romans", "The hands"]
const TITLES: Array[String] = ["CALPVRNIA TELLS IT", "DECIVS TELLS IT"]
## Which piece each hollow wants, from the left, and the words cut under it.
const WANTS: Array[Array] = [[2, 0, 4, 1, 3], [1, 3, 0, 4, 2]]
const MEANS: Array[Array] = [
	["It was his own", "Caesar, cold and standing still", "They were proud of it", "More wounds than one man needs", "I knew every one of them"],
	["He gives, and never runs dry", "Great men, pushing to get near", "Caesar, set up for good", "Everyone will want a souvenir", "What Rome will live on"],
]
const WRONG: Array[Array] = [
	["She remembers exactly what that was. It was not that.", "She shakes her head. It was worse.", "The house does not answer."],
	["Even Decius would not try that one.", "Too honest. Try again.", "He would lose the Senate halfway through that sentence."],
]
const TILT := deg_to_rad(-52.0)

var side := 0
## Which hollows are filled, on each side.
var filled: Array = [[false, false, false, false, false], [false, false, false, false, false]]
var finished: Array[bool] = [false, false]

var _station: PropStation
var _slab: Node3D
var _tiles: Array = [[], []]
var _voice: Voice
var _choice := 0
var _slot := -1 # The hollow under the piece in hand, or -1 with none in hand.
var _wrongs := 0
var _busy := false


func _ready() -> void:
	_station = station("Piece the dream together", "", Vector3(1.2, 0.5, 0.7), Vector3(0, 1.05, 0.02), Vector3(0, 1.72, 0.56), Vector3(0, 1.04, -0.03))
	_station.field_of_view = 52.0
	_station.pressed.connect(_press)
	_station.began.connect(_start)
	_station.finished.connect(_leave)
	_slab = pivot(Vector3(0, 1.03, 0))
	_slab.rotation.x = TILT
	rounded(Vector3(1.16, 0.78, 0.05), 0.012, Vector3.ZERO, "rome_marble_carved", _slab)
	for face: int in 2:
		var front := pivot(Vector3.ZERO, _slab)
		front.rotation.y = PI * face
		var ink := Color("4a1a14") if face == 0 else Color("4a3a12")
		words(TITLES[face], 0.05, Vector3(0, 0.33, 0.027), ink, "serif_bold", front)
		for i: int in 5:
			var x := _x(i)
			box(Vector3(0.178, 0.178, 0.004), Vector3(x, 0.175, 0.0255), "#2b2520 r0.9", front)
			var meaning := words(MEANS[face][i], 0.022, Vector3(x, 0.072, 0.027), ink, "serif", front)
			meaning.width = 560.0
			meaning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			meaning.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			meaning.pixel_size = 0.021 / 64.0
			meaning.line_spacing = -8.0
		box(Vector3(1.04, 0.006, 0.004), Vector3(0, -0.055, 0.0255), "#4a1a14 r0.8", front)
		var row: Array = _tiles[face]
		for i: int in 5:
			row.append(_tile(i, front))
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0.4))
	remember()
	_lay()


func _x(i: int) -> float:
	return (i - 2) * 0.212


func _tile(piece: int, parent: Node3D) -> Node3D:
	var stone := pivot(Vector3.ZERO, parent)
	rounded(Vector3(0.17, 0.17, 0.016), 0.004, Vector3(0, 0, 0.0), "#cfc3a6 r0.7", stone)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.158, 0.158)
	var face := StandardMaterial3D.new()
	face.albedo_texture = RomeCaesarHouse.picture("pieces")
	face.uv1_scale = Vector3(0.2, 1, 1)
	face.uv1_offset = Vector3(piece * 0.2, 0, 0)
	face.roughness = 0.5
	face.emission_enabled = true
	face.emission_texture = face.albedo_texture
	face.emission_energy_multiplier = 0.1
	face.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = face
	part(quad, Vector3(0, 0, 0.0085), stone)
	return stone


## Where a piece waits: its place in the row at the bottom.
func _waiting(piece: int) -> Vector3:
	return Vector3(_x([3, 1, 4, 0, 2][piece]), -0.2, 0.034)


func _lay(quickly := true) -> void:
	for face: int in 2:
		for piece: int in 5:
			var slot: int = WANTS[face].find(piece)
			var to := Vector3(_x(slot), 0.175, 0.034) if filled[face][slot] else _waiting(piece)
			var stone: Node3D = _tiles[face][piece]
			if face == side and _station.in_use() and not filled[face][slot] and piece == _choice:
				to = to + Vector3(0, 0.012, 0.03) if _slot < 0 else Vector3(_x(_slot), 0.135, 0.075)
			if quickly:
				stone.position = to
			else:
				create_tween().set_trans(Tween.TRANS_SINE).tween_property(stone, "position", to, 0.16)
	var turned := PI * side
	if quickly:
		_slab.basis = Basis(Vector3.RIGHT, TILT) * Basis(Vector3.UP, turned)


func _start() -> void:
	_slot = -1
	_pick_waiting(0)
	if int(RomeCaesarHouse.memory(self).get("dreams", 0)) == 0:
		Captions.say(self, "You have not dreamt it yet. That never stopped Decius.", 4.0)
	_describe()
	_lay(false)


func _leave() -> void:
	_slot = -1
	_lay(false)
	var fountain := _fountain()
	if fountain != null and not fountain.dreaming:
		fountain.answer(0.0)


func _describe() -> void:
	var turn := "      [W]  Turn the stone over      [Esc]  Leave"
	if finished[side]:
		_station.say_hint("[E]  Lift the pieces out" + turn)
	elif _slot < 0:
		_station.say_hint("[A] [D]  %s      [E]  Pick it up" % PIECES[_choice] + turn)
	else:
		_station.say_hint("[A] [D]  Choose what it meant      [E]  Set it down      [S]  Put it back")


func _press(event: InputEvent) -> void:
	if _busy:
		return
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0 and not finished[side]:
		if _slot < 0:
			_pick_waiting(step)
		else:
			_slot = _next_hollow(_slot, step)
		sound("rome_caesar_tile", Vector3(0, 1.1, 0), -20.0, 1.4)
	elif event.is_action_pressed(&"forward"):
		await _turn_over()
	elif event.is_action_pressed(&"back") and _slot >= 0:
		_slot = -1
	elif event.is_action_pressed(&"fire"):
		if finished[side]:
			filled[side] = [false, false, false, false, false]
			finished[side] = false
			_pick_waiting(0)
			sound("rome_caesar_tile", Vector3(0, 1.1, 0), -8.0, 0.8)
		elif _slot < 0:
			_slot = _next_hollow(-1, 1)
			sound("rome_caesar_tile", Vector3(0, 1.1, 0), -14.0, 1.2)
		else:
			_set_down()
	else:
		return
	_describe()
	_lay(false)


func _pick_waiting(step: int) -> void:
	var row: Array[int] = [3, 1, 4, 0, 2] # Pieces from the left are those with places 0, 1, 2...
	var order: Array[int] = []
	for place: int in 5:
		order.append(row.find(place)) # The piece waiting at this place.
	var at := order.find(_choice)
	for i: int in 5:
		at = posmod(at + (step if step != 0 else (0 if i == 0 else 1)), 5)
		if not filled[side][WANTS[side].find(order[at])]:
			_choice = order[at]
			return


func _next_hollow(from: int, step: int) -> int:
	for i: int in 5:
		from = posmod(from + step, 5)
		if not filled[side][from]:
			return from
	return -1


func _set_down() -> void:
	if WANTS[side][_slot] != _choice:
		Captions.say(self, WRONG[side][_wrongs % 3], 3.4)
		_wrongs += 1
		sound("rome_caesar_tile", Vector3(0, 1.1, 0), -10.0, 0.6)
		_slot = -1
		return
	filled[side][_slot] = true
	sound("rome_caesar_tile", Vector3(0, 1.1, 0), -4.0)
	_slot = -1
	var done: int = filled[side].count(true)
	var fountain := _fountain()
	if fountain != null:
		fountain.answer((-1.0 if side == 0 else 1.0) * done / 5.0)
	sound("rome_caesar_gust" if side == 0 else "rome_caesar_shine", Vector3(0, 1.6, -3.0), -14.0 + done * 2.0, 0.9 + done * 0.05)
	if done < 5:
		_pick_waiting(0)
		return
	finished[side] = true
	_answer()


func _answer() -> void:
	var rome := Rome.of(self)
	var was := side
	if was == 0:
		_voice.speak("rome_caesar/fear")
		if rome != null:
			rome.strike(0.7)
	else:
		_voice.speak("rome_caesar/amiss")
	fact("rome_reading_%d" % was)
	if finished[0] and finished[1]:
		RomeCaesarHouse.memory(self)["readings"] = 2
		await get_tree().create_timer(7.0, false).timeout
		if is_inside_tree():
			_voice.speak("rome_caesar/expounded")
		await get_tree().create_timer(4.5, false).timeout
		if is_inside_tree():
			Rome.play(self, "2.2")
		return
	await get_tree().create_timer(6.5, false).timeout
	if is_inside_tree() and _station.in_use() and side == was and not _busy:
		await _turn_over()
		_describe()
		_lay(false)


func _turn_over() -> void:
	_busy = true
	_slot = -1
	side = 1 - side
	_pick_waiting(0)
	sound("rome_caesar_grind", Vector3(0, 1.0, 0), -8.0)
	var from := PI * (1 - side)
	var turning := create_tween().set_trans(Tween.TRANS_SINE)
	turning.tween_method(func(turn: float) -> void:
		_slab.basis = Basis(Vector3.RIGHT, TILT) * Basis(Vector3.UP, turn), from, from + PI, 0.9)
	await turning.finished
	var fountain := _fountain()
	if fountain != null and _station.in_use():
		fountain.answer((-1.0 if side == 0 else 1.0) * filled[side].count(true) / 5.0)
	_busy = false


func _fountain() -> RomeCaesarFountain:
	return get_tree().get_first_node_in_group(&"caesar_fountain") as RomeCaesarFountain if is_inside_tree() else null


func capture() -> Dictionary:
	return {"side": side, "filled": filled, "finished": finished}


func restore(state: Dictionary) -> void:
	side = clampi(int(state.get("side", 0)), 0, 1)
	var old: Array = state.get("filled", filled)
	for face: int in 2:
		for i: int in 5:
			filled[face][i] = bool(old[face][i])
		finished[face] = not (filled[face] as Array).has(false)
	_lay()
