extends Prop
## A filing cabinet. The drawers pull out, and hold folders or something else.

@export var papers := 0

const TITLES: Array[String] = ["A to C", "D to K", "L to R", "S to Z"]
const FOUND: Array[String] = [
	"Folders for people who never came back for a hat.",
	"Nothing but paper clips, linked in one long chain.",
	"Forms in triplicate. The third copies are signed already.",
	"Every folder has the same name on it. It is not yours.",
	"A sandwich, filed under S.",
	"Maps of the stacks. No two agree.",
	"Receipts for other receipts.",
	"An empty drawer, warm at the back.",
]

var _drawers: Array[Node3D] = []
var _out: Array[bool] = [false, false, false, false]


func _ready() -> void:
	remember()
	for i: int in 4:
		var drawer := pivot(Vector3(0, 0.99 - i * 0.31, 0.3))
		var m := FreightMesh.new()
		m.look(0.2, 0.5).box(Vector3(0.41, 0.285, 0.02), Vector3(0, 0, 0), "#6d7a6a")
		m.look(0.8, 0.35).box(Vector3(0.12, 0.016, 0.022), Vector3(0, 0.12, 0.02), "#a9abad").box(Vector3(0.1, 0.045, 0.004), Vector3(0, 0.18, 0.011), "#a9abad")
		m.look(0.0, 0.8).box(Vector3(0.086, 0.034, 0.005), Vector3(0, 0.185, 0.011), "#e6dcc0")
		m.look(0.2, 0.6).box(Vector3(0.38, 0.01, 0.5), Vector3(0, 0.02, -0.26), "#565f54")
		for side: float in [-1.0, 1.0]:
			m.box(Vector3(0.008, 0.14, 0.5), Vector3(side * 0.186, 0.02, -0.26), "#565f54")
		m.look(0.0, 0.9)
		for j: int in 9:
			m.box(Vector3(0.33, 0.2 + 0.015 * ((j * 7) % 3), 0.012), Vector3(0, 0.03, -0.05 - j * 0.048), ["#c9a868", "#d6c39a", "#b9a07a"][j % 3], Vector3(-8, 0, 0))
		part(m.mesh(), Vector3.ZERO, drawer)
		words(TITLES[i], 0.017, Vector3(0, 0.202, 0.015), Color("2a2320"), "typed", drawer).visibility_range_end = 5.0
		_drawers.append(drawer)
		handle("Pull the drawer", Vector3(0.4, 0.27, 0.08), Vector3(0, 0.14, 0.03), _pull.bind(i), drawer)


func capture() -> Variant:
	return _out


func restore(state: Variant) -> void:
	for i: int in 4:
		_out[i] = bool(state[i])
		_drawers[i].position.z = 0.74 if _out[i] else 0.3


func _pull(_player: Player, i: int) -> void:
	_out[i] = not _out[i]
	sound("hotel_drawer", _drawers[i].position, -9.0, 0.85 if _out[i] else 1.0)
	create_tween().tween_property(_drawers[i], "position:z", 0.74 if _out[i] else 0.3, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _out[i]:
		Captions.say(self, FOUND[(papers * 3 + i) % FOUND.size()])
