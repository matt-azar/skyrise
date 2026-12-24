class_name RomeStreetVerse
extends Prop
## Cinna's desk, and a verse he hasn't finished. The last word of every line is
## missing. Any word will do, and the mob will hear about it.

const TITLE := "To Caesar, Who Was Kind Enough to Dine"
const LINES: Array[Array] = [
	["I dreamt I supped with Caesar, and the", ["feast", "soup", "fish"], ""],
	["Was forty dishes long, to say the", ["least", "most", "leeks"], "."],
	["He bade me sit. He filled my cup with", ["wine", "gravy", "care"], ","],
	["And called my verses very nearly", ["fine", "finished", "verses"], "."],
	["The lamps burned low. He drew his mantle", ["red", "damply", "out"], ","],
	["And not another syllable was", ["said", "sausage", "short"], "."],
]
const HINT := "[W] [S]  Line      [A] [D]  Another word      [Space]  Sign it"

var chosen: Array[int] = [1, 2, 1, 2, 1, 1]
var line := 0
var signed := false
var torn := false

var _station: PropStation
var _lines: Array[Label3D] = []
var _name: Label3D
var _quill: Node3D
var _page: Node3D


func _ready() -> void:
	remember()
	_station = station("Finish the verse", HINT, Vector3(0.7, 0.4, 0.5), Vector3(0, 0.88, 0.05), Vector3(0, 1.3, 0.24), Vector3(0, 0.78, 0.03))
	_station.field_of_view = 48.0
	_station.pressed.connect(_press)
	_station.began.connect(func() -> void:
		if torn:
			torn = false
			signed = false
		_show())
	_station.finished.connect(_show)
	_page = pivot(Vector3(0, 0.774, 0.05))
	_page.rotation = Vector3(-PI / 2.0, 0, 0)
	box(Vector3(0.46, 0.27, 0.001), Vector3.ZERO, "#e4d6b2 r0.95", _page)
	var title := _write(TITLE, 0.0165, Vector3(0, 0.108, 0.002), "serif_bold")
	title.modulate = Color("5a1a16")
	for i: int in LINES.size():
		_lines.append(_write("", 0.0185, Vector3(-0.205, 0.072 - i * 0.027, 0.002), "hand"))
		_lines[i].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name = _write("Cinna", 0.026, Vector3(0.12, -0.108, 0.002), "hand")
	_quill = pivot(Vector3(0.27, 0.8, 0.12))
	var made := BowlingAssembly.new()
	made.tube([Vector3.ZERO, Vector3(0.012, 0.09, 0), Vector3(0.05, 0.2, 0)], 0.002, "#e8e0cc r0.7", 5)
	made.prism(PackedVector2Array([Vector2(0.012, 0.07), Vector2(0.036, 0.1), Vector2(0.066, 0.2), Vector2(0.056, 0.225), Vector2(0.03, 0.17), Vector2(0.004, 0.1)]), 0.002, Vector3.ZERO, "#dcd4c0 r0.8")
	part(made.build(), Vector3.ZERO, _quill)
	_show()


func _write(text: String, tall: float, at: Vector3, font: String) -> Label3D:
	return RomeStreet.paint(words(text, tall, at, Color("2a211c"), font, _page))


func _press(event: InputEvent) -> void:
	if event.is_action_pressed(&"back"):
		line = posmod(line + 1, LINES.size())
	elif event.is_action_pressed(&"forward"):
		line = posmod(line - 1, LINES.size())
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"left"):
		var step := 1 if event.is_action_pressed(&"right") else -1
		chosen[line] = posmod(chosen[line] + step, 3)
		sound("pen_scratch", _page.position, -12.0, randf_range(0.95, 1.05))
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		sign_it()
		return
	else:
		return
	_show()


## How many of its lines end as they ought to.
func good() -> int:
	return chosen.count(0)


func sign_it() -> void:
	signed = true
	_show()
	sound("pen_scratch", _page.position, -6.0, 0.8)
	var rhymes := good()
	Captions.say(self, "It rhymes. It scans. Somebody is bound to object." if rhymes == 6 else "Bad verses. People have been torn for less. Nobody can think of who." if rhymes < 3 else "Parts of it are nearly verse.", 4.0)
	_station.say_hint("[Esc]  Put down the pen")
	var rome := Rome.of(self)
	if rome != null:
		rome.memory["street_verse"] = rhymes
	await get_tree().create_timer(2.6, false).timeout
	if _station.in_use():
		_station.leave()
	var door := get_tree().get_first_node_in_group(RomeStreetDoor.GROUP) as RomeStreetDoor
	if door != null:
		door.pound()


## What the crowd leaves of it.
func tear() -> void:
	if signed:
		torn = true
		_show()


func _show() -> void:
	for i: int in LINES.size():
		var here := i == line and _station.in_use() and not signed
		var word: String = LINES[i][1][chosen[i]]
		_lines[i].text = "%s %s%s" % [LINES[i][0], ("‹ %s ›" % word) if here else word, LINES[i][2]]
		_lines[i].modulate = Color("9a1c18") if here else Color("2a211c")
		_lines[i].offset = Vector2.ZERO
	_name.visible = signed
	_page.rotation = Vector3(-PI / 2.0, 0.5 if torn else 0.0, 0)
	_page.position = Vector3(0.05, 0.776, 0.1) if torn else Vector3(0, 0.774, 0.05)
	for i: int in LINES.size(): # Torn across: the lower half has gone.
		_lines[i].visible = not torn or i < 3
	_page.get_child(0).set(&"scale", Vector3(1, 0.62, 1) if torn else Vector3.ONE)
	_page.get_child(0).set(&"position", Vector3(0, 0.051, 0) if torn else Vector3.ZERO)
	if torn:
		_name.hide()


func capture() -> Dictionary:
	return {"chosen": chosen, "signed": signed, "torn": torn}


func restore(state: Dictionary) -> void:
	chosen.assign((state.get("chosen", chosen) as Array).map(func(one: Variant) -> int: return clampi(int(one), 0, 2)))
	signed = bool(state.get("signed", false))
	torn = bool(state.get("torn", false))
	_show()
