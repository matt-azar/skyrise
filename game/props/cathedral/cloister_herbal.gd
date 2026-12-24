extends Prop
## An old herbal, open on a reading desk: real pages of the Gart der Gesundheit, printed in 1485.
## The notes in the margin are Brother Anselm's. A and D turn the pages.

const SHEET := "res://art/textures/cathedral_cloister/herbal.webp"
const NOTES: Array[String] = [
	"The physicians agree on the diagnosis. There is no patient in the picture.",
	"The lily. In the margin: “Ours are better.”",
	"The onion. In the margin: “For everything. Also for supper.”",
	"Juniper. In the margin: “Against the cold. Take as a drink. Take again.”",
	"The chaste tree. The margin has been cut away, neatly.",
	"The teasel, for carding wool. In the margin: “My fingers, this week.”",
	"The elephant, for ivory. In the margin: “Not in the garden. I have looked twice.”",
	"Two sea snails, burned as incense. In the margin: “So that is what that was.”",
]

var page := 0 # Which pair is open

var _left: MeshInstance3D
var _right: MeshInstance3D
var _leaf: MeshInstance3D
var _station: PropStation
var _busy := false


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	made.box(Vector3(0.42, 0.012, 0.3), Vector3(0, 0.026, 0), "#4a2c1e r0.6")
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.196, 0.03, 0.28), Vector3(side * 0.099, 0.044, 0), "#cdbf9b r0.95", Vector3(0, 0, side * 3.0))
	part(made.build(), Vector3.ZERO)
	_left = _sheet(Vector3(-0.099, 0.0625, 0), -3.0)
	_right = _sheet(Vector3(0.099, 0.0625, 0), 3.0)
	_leaf = _sheet(Vector3.ZERO, 0.0)
	_leaf.hide()
	_station = station("Read the herbal", "A and D  Turn the page     Esc  Leave it open", Vector3(0.42, 0.1, 0.3), Vector3(0, 0.05, 0), Vector3(0, 0.44, 0.15), Vector3(0, 0.05, 0.005))
	_station.pressed.connect(_pressed)
	_station.began.connect(_say)
	_show()


func _sheet(at: Vector3, tilt: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.19, 0.267)
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.85
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.uv1_scale = Vector3(0.25, 0.5, 1)
	paper.albedo_texture = load(SHEET) as Texture2D
	paper.emission_enabled = true
	paper.emission_texture = paper.albedo_texture
	paper.emission_energy_multiplier = 0.1
	quad.material = paper
	var node := part(quad, at)
	node.rotation = Vector3(-PI / 2.0, 0, deg_to_rad(tilt))
	return node


func _paint(on: MeshInstance3D, number: int) -> void:
	var paper := (on.mesh as QuadMesh).material as StandardMaterial3D
	paper.uv1_offset = Vector3(number % 4 * 0.25, number / 4 * 0.5, 0)


func _show() -> void:
	_paint(_left, page * 2)
	_paint(_right, page * 2 + 1)


func _say() -> void:
	Captions.say(self, NOTES[page * 2] + "\n" + NOTES[page * 2 + 1], 8.0)


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"fire"):
		turn(1)
	elif event.is_action_pressed(&"left"):
		turn(-1)


func turn(way: int) -> void:
	var to := page + way
	if _busy or to < 0 or to > 3:
		return
	_busy = true
	sound("page", Vector3.UP * 0.05, -8.0)
	# The leaf in the air shows the page it leaves, and past the middle the one it brings.
	var from_right := way > 0
	_paint(_leaf, page * 2 + (1 if from_right else 0))
	_leaf.show()
	if from_right:
		_paint(_right, to * 2 + 1)
	else:
		_paint(_left, to * 2)
	var brought := to * 2 + (0 if from_right else 1)
	var swap := [false]
	var lift := create_tween()
	lift.tween_method(func(t: float) -> void:
		var a := lerpf(0.0, PI, t) if from_right else lerpf(PI, 0.0, t)
		if t > 0.5 and not swap[0]:
			swap[0] = true
			_paint(_leaf, brought)
		var over := a > PI / 2.0
		_leaf.position = Vector3(cos(a) * 0.097, 0.064 + sin(a) * 0.097, 0)
		_leaf.rotation = Vector3(-PI / 2.0, 0, 0)
		_leaf.basis = Basis(Vector3.BACK, a - PI if over else a) * _leaf.basis, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	await lift.finished
	page = to
	_leaf.hide()
	_show()
	_busy = false
	if _station.in_use():
		_say()


func capture() -> Dictionary:
	return {"page": page}


func restore(state: Dictionary) -> void:
	page = clampi(int(state.get("page", 0)), 0, 3)
	_show()
