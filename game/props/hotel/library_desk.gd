class_name HotelWritingDesk
extends HotelWriting
## A writing desk with a pen, hotel notepaper and a drawer. Bring a postcard and
## the pen writes on that instead. The writer sits at +Z.

const TOP := 0.76
const PAPER := Vector3(0, 0.768, 0.12)

var _paper: MeshInstance3D
var _pen: Node3D
var _front: Material
var _design := -1
var _drawer: Node3D
var _is_open := false
var _drawer_handle: Interactable


func _ready() -> void:
	remember()
	kind = "note"
	_paper = part(QuadMesh.new(), PAPER)
	_paper.rotation.x = -PI / 2.0
	_pen = pivot(Vector3(0.2, TOP + 0.012, 0.06))
	var barrel := tube([Vector3(0, 0, 0), Vector3(0.016, 0.014, 0.009), Vector3(0.095, 0.075, 0.05)], 0.0033, "#1a2420 r0.2", _pen)
	barrel.name = "Pen"
	_station = station("Write a note", "[Enter]  New line      [Tab]  Take the page", Vector3(0.46, 0.06, 0.34), Vector3(0, TOP + 0.03, 0.12), PAPER + Vector3(0, 0.36, 0.13), PAPER + Vector3(0, 0, 0.005))
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_station.finished.connect(func() -> void: _rest_pen())
	_drawer = pivot(Vector3(0.42, 0.64, 0.33))
	rounded(Vector3(0.4, 0.13, 0.02), 0.005, Vector3.ZERO, "hotel_walnut", _drawer)
	box(Vector3(0.36, 0.01, 0.34), Vector3(0, -0.05, -0.18), "hotel_walnut", _drawer)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, 0.08, 0.34), Vector3(side * 0.18, -0.015, -0.18), "hotel_walnut", _drawer)
	ball(0.012, Vector3(0, 0, 0.02), "hotel_gold", _drawer)
	box(Vector3(0.15, 0.03, 0.2), Vector3(-0.07, -0.03, -0.14), "#f0ead9 r0.9", _drawer)
	box(Vector3(0.09, 0.02, 0.13), Vector3(0.09, -0.035, -0.12), "hotel_velvet_red", _drawer)
	_drawer_handle = handle("Open the drawer", Vector3(0.4, 0.14, 0.06), Vector3.ZERO, func(_player: Player) -> void: _pull(), _drawer)
	_change_sheet()


func capture() -> Variant:
	return (super() as Dictionary).merged({"design": _design, "open": _is_open})


func restore(state: Variant) -> void:
	_design = state.get("design", -1)
	_front = HotelPostcards.picture_of(_design) if _design >= 0 else null
	super(state)
	if state.get("open", false):
		_is_open = true
		_drawer.position.z = 0.56


func _on_began() -> void:
	var held := Hands.carried(self)
	if held != null and held.id == &"postcard" and not has_words():
		kind = "postcard"
		lines = PackedStringArray(held.data.lines as Array)
		_design = held.data.design
		_front = HotelPostcards.picture_of(_design)
		has_paper = true
		Hands.of(_station.player).discard()
		_change_sheet()
	elif not has_paper:
		kind = "note"
		lines = PackedStringArray([""])
		_design = -1
		_front = null
		has_paper = true
		sound("page", PAPER, -10.0)
		_change_sheet()
	_move_pen()


func _held() -> Held:
	if kind != "postcard":
		return HotelSheet.make("note", lines, &"letter", "Note")
	return HotelPostcards.make(_design, lines)


func _change_sheet() -> void:
	_make_view()
	var quad := _paper.mesh as QuadMesh
	quad.size = HotelSheet.KINDS[kind].size
	quad.material = HotelSheet.ink_on(_view)
	_paper.visible = has_paper
	_station.prompt = "Write a note" if not has_words() else "Go on writing"


func _struck(letter: String, fitted: bool) -> void:
	if fitted and letter not in ["\n", "\b", " "] and randi() % 2 == 0:
		sound("hotel_lib_squeak", PAPER, -34.0, randf_range(2.2, 3.0))
	_station.prompt = "Go on writing" if has_words() else "Write a note"
	_move_pen()


func _move_pen() -> void:
	var how := HotelSheet.KINDS[kind]
	var shape: Vector2 = how.size
	var row := float(maxi(lines.size() - 1, 0))
	var width := shape.x * (0.5 if kind == "postcard" else 0.82)
	var along := lines[-1].length() / float(how.columns) if not lines.is_empty() else 0.0
	var at := PAPER + Vector3(-shape.x * 0.5 + shape.x * 0.09 + along * width, 0.003, -shape.y * 0.5 + shape.y * (how.top + (1.0 - how.top - 0.04) * (row + 0.75) / how.rows))
	create_tween().tween_property(_pen, "position", at, 0.06)


func _rest_pen() -> void:
	if is_inside_tree():
		create_tween().tween_property(_pen, "position", Vector3(0.2, TOP + 0.012, 0.06), 0.3)


func _pull() -> void:
	_is_open = not _is_open
	sound("hotel_lib_drawer", _drawer.position, -8.0)
	_drawer_handle.prompt = "Close the drawer" if _is_open else "Open the drawer"
	create_tween().tween_property(_drawer, "position:z", 0.56 if _is_open else 0.33, 0.4).set_trans(Tween.TRANS_SINE)
	if _is_open:
		Captions.say(self, "More paper, and a small red box of pen nibs. Every nib is worn on the same side.")
