class_name HospitalSurgeryLost
extends Prop
## Dr. Amsel's card drawers. She has not lost a patient: she keeps a list of the ones
## who were mislaid, and all of them were found again. Five drawers open, and the sixth
## wants the small key from Mr. Pemberton's knee. The front is +z.

const CARDS := "res://data/hospital/surgery_lost.json"
const LOCKED := 5
const DEEP := 0.3

var opened := false ## The locked one.

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _station: PropStation
var _card: Node3D
var _title: Label3D
var _lost: Label3D
var _found: Label3D
var _drawer := 0
var _page := 0
var _data: Array = []


func _ready() -> void:
	_data = Building.read_json(CARDS).drawers
	for i: int in 6:
		var at := Vector3(-0.29 + (i % 3) * 0.29, 0.87 - (i / 3) * 0.18, 0.0)
		var drawer := pivot(at)
		rounded(Vector3(0.27, 0.16, 0.022), 0.006, Vector3(0, 0, 0.19), "hospital_birch", drawer)
		box(Vector3(0.24, 0.006, DEEP), Vector3(0, -0.06, 0.03), HospitalSurgery.WOOD_DARK, drawer)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.008, 0.12, DEEP), Vector3(side * 0.118, -0.005, 0.03), HospitalSurgery.WOOD_DARK, drawer)
		for j: int in 14: # Cards
			box(Vector3(0.21, 0.1 + 0.004 * (j % 3), 0.003), Vector3(0, -0.003, 0.16 - j * 0.016), HospitalSurgery.PAPER if j % 5 else "#7f9ad8 r0.9", drawer)
		HospitalSurgery.bar(drawer, [Vector3(-0.034, -0.035, 0.2), Vector3(-0.03, -0.05, 0.224), Vector3(0.03, -0.05, 0.224), Vector3(0.034, -0.035, 0.2)], 0.005, HospitalSurgery.BRASS, 8)
		box(Vector3(0.13, 0.045, 0.003), Vector3(0, 0.028, 0.2025), HospitalSurgery.BRASS, drawer)
		box(Vector3(0.118, 0.035, 0.003), Vector3(0, 0.028, 0.2035), HospitalSurgery.PAPER, drawer)
		HospitalSurgery.weld(drawer)
		words(String(_data[i].label), 0.0165, Vector3(0, 0.028, 0.2055), HospitalSurgery.INK, "typed", drawer)
		_drawers.append(drawer)
		_handles.append(handle("", Vector3(0.27, 0.16, 0.08), at + Vector3(0, 0, 0.21), func(player: Player) -> void: _open(player, i)))
	_station = station("", "Click or Space: next card     [Esc]  Shut the drawer", Vector3(0.01, 0.01, 0.01), Vector3(0, 0.3, 0), Vector3(0, 1.46, 0.62), Vector3(0, 1.17, 0.18))
	_station.collision_layer = 0
	_station.pressed.connect(_on_event)
	_station.finished.connect(_shut)
	_card = pivot(Vector3(0, 1.17, 0.18))
	_card.basis = Basis.looking_at(Vector3(0, -0.29, -0.44).normalized(), Vector3.UP)
	rounded(Vector3(0.36, 0.22, 0.002), 0.0009, Vector3.ZERO, "#efe7cf r0.9", _card)
	box(Vector3(0.36, 0.0012, 0.0006), Vector3(0, 0.063, 0.0012), "#b0302a r0.9", _card)
	for i: int in 6:
		box(Vector3(0.36, 0.0008, 0.0006), Vector3(0, 0.038 - i * 0.024, 0.0012), "#9db0d6 r0.9", _card)
	_title = words("", 0.02, Vector3(0, 0.083, 0.002), HospitalSurgery.INK, "typed", _card)
	_lost = words("", 0.0165, Vector3(-0.16, 0.052, 0.002), HospitalSurgery.INK, "typed", _card)
	_found = words("", 0.027, Vector3(-0.16, -0.035, 0.002), HospitalSurgery.HANDWRITING, "hand", _card)
	for label: Label3D in [_lost, _found]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.width = 0.32 / label.pixel_size
	_lost.offset = Vector2.ZERO
	for label: Label3D in [_lost, _found]:
		label.position.x = 0.0
	_card.hide()
	HospitalSurgery.small_print(self)
	remember()
	_show()


func capture() -> Variant:
	return {"opened": opened}


func restore(state: Variant) -> void:
	opened = bool((state as Dictionary).get("opened", false)) if state is Dictionary else false
	_show()


## The cards in a drawer.
func cards(drawer: int) -> Array:
	return _data[drawer].cards


func read(drawer: int, page: int) -> void:
	_drawer = drawer
	_page = posmod(page, cards(drawer).size())
	var card: Dictionary = cards(drawer)[_page]
	_title.text = card.name
	_lost.text = "LOST.  " + String(card.lost)
	_found.text = "Found.  " + String(card.found)
	_card.show()


func _open(player: Player, drawer: int) -> void:
	if drawer == LOCKED and not opened:
		if not Hands.has(self, "surgery_key"):
			sound("hospital_surgery_lever", _drawers[drawer].position, -14.0, 1.3)
			Captions.say(self, "Locked. It would take a very small key.")
			return
		Hands.of(player).discard()
		opened = true
		sound("hospital_surgery_latch", _drawers[drawer].position, -8.0)
		_show()
	sound("drawer_open", _drawers[drawer].position, -10.0)
	create_tween().tween_property(_drawers[drawer], "position:z", 0.2, 0.35).set_trans(Tween.TRANS_SINE)
	read(drawer, 0)
	_card.position.y = 1.0
	create_tween().tween_property(_card, "position:y", 1.17, 0.35).set_trans(Tween.TRANS_BACK)
	_station.use(player)


func _on_event(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if event.is_action_pressed(&"fire") or event.is_action_pressed(&"right") or (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT):
		_turn(1)
	elif event.is_action_pressed(&"left"):
		_turn(-1)


func _turn(by: int) -> void:
	sound("hotel_card", _card.position, -12.0, randf_range(0.9, 1.1))
	read(_drawer, _page + by)
	_card.rotation.z = 0.03 * (1 if _page % 2 == 0 else -1)


func _shut() -> void:
	_card.hide()
	sound("drawer_close", _drawers[_drawer].position, -12.0)
	create_tween().tween_property(_drawers[_drawer], "position:z", 0.0, 0.3)


func _show() -> void:
	for i: int in 6:
		_handles[i].prompt = "Open the small drawer" if i == LOCKED and not opened else "Look through %s" % String(_data[i].label)
