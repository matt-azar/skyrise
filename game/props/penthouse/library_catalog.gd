extends Prop
## A card catalog. Every drawer opens, and A and D turn over the cards in it.

const DRAWERS: Array[Array] = [
	["a", "A - B"], ["c", "C - Do"], ["d", "Dr - Du"], ["e", "E - F"], ["g", "G - H"], ["i", "I - K"],
	["l", "L"], ["n", "M - N"], ["p", "O - R"], ["s", "S"], ["t", "T - U"], ["w", "V - Z"],
]
const COLUMNS := 4
const STEP := Vector2(0.27, 0.19)
const OPEN := 0.3
const CARD := Vector2(0.125, 0.075)

var _open := -1
var _card := 0
var _fronts: Array[Node3D] = []
var _stations: Array[PropStation] = []
var _sheet: SubViewport
var _paper: MeshInstance3D
var _data: Dictionary


func _ready() -> void:
	for i: int in DRAWERS.size():
		var at := Vector3((i % COLUMNS - 1.5) * STEP.x, 1.02 - floori(i / float(COLUMNS)) * STEP.y, 0.215)
		var drawer := pivot(at)
		_fronts.append(drawer)
		rounded(Vector3(STEP.x - 0.012, STEP.y - 0.012, 0.018), 0.004, Vector3.ZERO, "pent_walnut", drawer)
		box(Vector3(0.2, 0.012, 0.32), Vector3(0, -0.07, -0.17), "pent_walnut", drawer)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.008, 0.1, 0.32), Vector3(side * 0.1, -0.03, -0.17), "pent_walnut", drawer)
		box(Vector3(0.13, 0.066, 0.24), Vector3(0, -0.032, -0.19), "#d9c99e r0.9", drawer)
		rounded(Vector3(0.12, 0.046, 0.006), 0.003, Vector3(0, 0.035, 0.011), "pent_brass", drawer)
		box(Vector3(0.108, 0.034, 0.001), Vector3(0, 0.035, 0.0145), "#e8dcb8 r0.9", drawer)
		var label := words(DRAWERS[i][1], 0.024, Vector3(0, 0.035, 0.0155), Color("2a2622"), "typed", drawer)
		label.visibility_range_end = 6.0
		rounded(Vector3(0.05, 0.012, 0.022), 0.005, Vector3(0, -0.035, 0.019), "pent_brass", drawer)
		var made := station("Open " + DRAWERS[i][1], "", Vector3(STEP.x - 0.02, STEP.y - 0.02, 0.06), at,
				at + Vector3(0, 0.22, OPEN + 0.05), at + Vector3(0, 0.03, OPEN - 0.1))
		made.field_of_view = 48.0
		made.name = "Drawer" + String(DRAWERS[i][0]).to_upper()
		made.began.connect(_pull.bind(i))
		made.finished.connect(_shut.bind(i), CONNECT_DEFERRED)
		made.pressed.connect(_on_pressed)
		_stations.append(made)


func _pull(i: int) -> void:
	_open = i
	_card = 0
	_data = Document.find("penthouse_library/cards_" + String(DRAWERS[i][0]))
	sound("penthouse_library_drawer", _fronts[i].position, -9.0, 1.1)
	_slide(i, OPEN)
	if _sheet == null:
		_make_card()
	_paper.reparent(_fronts[i], false)
	_paper.transform = Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0, 0.035, -0.09))
	_paper.show()
	_draw_card()
	_stations[i].say_hint("[A] [D]  Turn the cards      [Esc]  Close the drawer")


func _shut(i: int) -> void:
	_open = -1
	if not is_inside_tree():
		return
	_paper.hide()
	sound("penthouse_library_drawer", _fronts[i].position, -12.0, 1.25)
	_slide(i, 0.0)


func _slide(i: int, out: float) -> void:
	create_tween().tween_property(_fronts[i], "position:z", 0.215 + out, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right") or (event.is_action_pressed(&"interact") and _stations[_open].is_held()):
		flip(1)
	elif event.is_action_pressed(&"left"):
		flip(-1)


func flip(step: int) -> void:
	var count := (_data.pages as Array).size()
	_card = posmod(_card + step, count)
	sound("page", _fronts[_open].position, -14.0, 1.4)
	_draw_card()
	var tween := create_tween()
	tween.tween_property(_paper, "position:y", 0.035, 0.18).from(0.0).set_trans(Tween.TRANS_SINE)


func _make_card() -> void:
	_sheet = SubViewport.new()
	_sheet.disable_3d = true
	_sheet.size = DocumentPage.pixels(_data)
	add_child(_sheet)
	var quad := QuadMesh.new()
	quad.size = CARD
	var material := StandardMaterial3D.new()
	material.albedo_texture = _sheet.get_texture()
	material.emission_enabled = true
	material.emission_texture = material.albedo_texture
	material.emission_energy_multiplier = 0.2
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = material
	_paper = part(quad, Vector3.ZERO)


func _draw_card() -> void:
	for old: Node in _sheet.get_children():
		old.queue_free()
	_sheet.add_child(DocumentPage.new(_data, _card))
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
