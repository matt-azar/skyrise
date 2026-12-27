extends Prop
## A filing cabinet with four drawers that slide. Some have something in them.

const WIDE := 0.44
const DEEP := 0.5
const HIGH := 0.29
const REACH := 0.4

## Four labels from the top, with | between them.
@export var labels := "A-C|D-F|G-K|L-N"
## What lies in each drawer: a document's name, "tomorrow" for the
## advance copy, or nothing.
@export var inside := "|||"

var open: Array[bool] = [false, false, false, false]

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _notes: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in 4:
		_make_drawer(i, labels.get_slice("|", i), inside.get_slice("|", i))
		_slide(i, false, true)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	for i: int in 4:
		_slide(i, bool(state[i]), true)


func _make_drawer(i: int, label: String, content: String) -> void:
	var drawer := pivot(Vector3(0, 0.07 + (3 - i) * 0.3 + HIGH / 2.0, 0.26))
	_drawers.append(drawer)
	rounded(Vector3(WIDE, HIGH, 0.018), 0.006, Vector3(0, 0, 0.009), "#1f4a4c r0.45", drawer)
	rounded(Vector3(0.16, 0.05, 0.004), 0.0015, Vector3(0, 0.06, 0.02), "#e8dcc0 r0.7", drawer)
	words(label, 0.026 if label.length() < 8 else 0.019, Vector3(0, 0.06, 0.0235), RadioNews.INK, "typed", drawer)
	rounded(Vector3(0.15, 0.016, 0.022), 0.006, Vector3(0, -0.01, 0.034), "chrome", drawer)
	var insides := pivot(Vector3.ZERO, drawer)
	insides.name = "Insides"
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.008, 0.2, DEEP - 0.06), Vector3(side * (WIDE / 2.0 - 0.02), -0.03, -DEEP / 2.0 + 0.03), "metal_dark", insides)
	box(Vector3(WIDE - 0.04, 0.008, DEEP - 0.06), Vector3(0, -0.13, -DEEP / 2.0 + 0.03), "metal_dark", insides)
	for folder: int in 9:
		var leaf := box(Vector3(WIDE - 0.07, 0.19 + 0.012 * (folder % 3), 0.02), Vector3(0, -0.03, -0.06 - folder * 0.043), ["#d8b878 r0.8", "#caa564 r0.8", "#e0c890 r0.8"][folder % 3], insides)
		leaf.rotation.x = -0.1
		box(Vector3(0.09, 0.02, 0.021), Vector3(-0.11 + 0.11 * (folder % 3), 0.082 + 0.006 * (folder % 3), -0.052 - folder * 0.043), "#e8dcc0 r0.8", insides)
	_handles.append(handle("", Vector3(WIDE, HIGH, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void: _slide(i, not open[i]), drawer))
	if content == "tomorrow":
		var paper := pivot(Vector3(0, 0.1, -0.2), insides)
		paper.name = "Tomorrow"
		box(Vector3(0.2, 0.002, 0.25), Vector3.ZERO, RadioNews.PAPER, paper)
		var heading := words("TOMORROW", 0.024, Vector3(0, 0.002, -0.09), RadioNews.RED, "typed", paper)
		heading.rotation.x = -PI / 2.0
		var seen: Array[Node3D] = []
		seen.assign(paper.get_children())
		_notes.append(handle("Take the advance copy", Vector3(0.24, 0.05, 0.28), Vector3.ZERO, func(player: Player) -> void:
			sound("page", drawer.position, -8.0)
			Hands.of(player).take(RadioNews.bulletin(17)), paper))
		KeptPlace.of(_notes[-1], seen, "bulletin:17")
	elif not content.is_empty():
		var note := Document.new()
		note.text = content
		note.position = Vector3(0, 0.1, -0.2)
		insides.add_child(note)
		_notes.append(note)
	else:
		_notes.append(null)


func _slide(i: int, now: bool, instant := false) -> void:
	open[i] = now
	_handles[i].prompt = "Close the drawer" if now else "Open the drawer"
	var insides := _drawers[i].get_node(^"Insides") as Node3D
	if _notes[i] != null:
		_notes[i].enabled = now
		_notes[i].collision_layer = Interactable.LAYER if now else 0
	var goal := 0.26 + (REACH if now else 0.0)
	if instant:
		_drawers[i].position.z = goal
		insides.visible = now
		return
	insides.show()
	sound("radio_drawer", _drawers[i].position, -8.0, 1.0 if now else 1.12)
	var tween := create_tween()
	tween.tween_property(_drawers[i], "position:z", goal, 0.45).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: insides.visible = open[i])
