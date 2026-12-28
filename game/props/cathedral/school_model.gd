class_name CathedralSchoolModel
extends Prop
## The cathedral at a twentieth of its size, cut open down the nave. A brass pointer
## chooses a storey, whose candles light, and the eye goes down to look into it.
##
## tools/cathedral/school_sculpt.py makes the cathedral, and its table is in
## tools/floors/cathedral_school.py. Both use the same numbers.

const BASE := 0.80
const SMALL_BY := 1.0 / 20.0
const FLOORS: Array[float] = [0.0, 4.0, 9.0, 13.4, 18.4]
const HINT := "[W] [S]  Another storey      [A] [D]  Look along      [Esc]  Step away"
const REACH := 0.72
## Where the flames of each storey are: [x, height above its floor, z] in the model.
const FLAMES: Array[Array] = [
	[[-0.8, 0.047, 0.36], [-0.6, 0.047, 0.36], [-0.03, 0.058, 0.39], [0.03, 0.058, 0.39], [0.3, 0.05, 0.2], [0.7, 0.03, 0.34], [-0.3, 0.05, 0.2]],
	[[-0.665, 0.115, 0.325], [-0.475, 0.115, 0.325], [-0.285, 0.115, 0.325], [-0.095, 0.115, 0.325], [0.095, 0.115, 0.325], [0.285, 0.115, 0.325], [0.475, 0.115, 0.325], [0.962, 0.083, 0.375], [0.962, 0.083, 0.445]],
	[[-0.79, 0.046, 0.47], [-0.57, 0.07, 0.15], [-0.30, 0.066, 0.145], [0.0, 0.07, 0.15], [0.31, 0.1, 0.15], [0.9, 0.07, 0.2]],
	[[-0.9, 0.07, 0.15], [-0.45, 0.07, 0.15], [-0.17, 0.07, 0.2], [0.17, 0.07, 0.15], [0.45, 0.07, 0.15], [0.62, 0.07, 0.15]],
	[[-0.52, 0.05, 0.4], [-0.3, 0.05, 0.36], [0.2, 0.05, 0.36], [0.7, 0.05, 0.36]],
]

var storey := 1

var _station: PropStation
var _lit: Array[Node3D] = []
var _pointer: Node3D
var _along := 0.0
var _eye := Vector3.ZERO


func _ready() -> void:
	remember()
	for i: int in FLOORS.size():
		var pieces: Array[Array] = []
		for flame: Array in FLAMES[i]:
			var at := Vector3(flame[0], height(i) + float(flame[1]), flame[2])
			pieces.append([Shapes.sphere(Vector3(0.006, 0.013, 0.006), Blocks.material("#ffd48a g4"), 6), at])
		# Light on the wall behind, as candles would throw it. The roof slopes down to where that wall would be.
		if i < 4:
			pieces.append([Blocks.box_mesh(Vector3(1.95, (4.3 if i != 1 else 4.6) * SMALL_BY, 0.001), "#c98d4e r1 g0.55"), Vector3(0, height(i) + 2.3 * SMALL_BY, 0.109)])
		var lights := part(Ironwork.join(pieces), Vector3.ZERO)
		_lit.append(lights)
	_pointer = pivot(Vector3(1.055, height(storey), 0.47))
	var brass := "#a8843f r0.32 m0.9"
	part(Ironwork.join([[Ironwork.box(Vector3(0.036, 0.05, 0.05), 0.004, brass), Vector3(0, 0.05, 0)], [Ironwork.rod(Vector3(-0.012, 0.05, 0.02), Vector3(-0.055, 0.05, 0.034), 0.004, brass), Vector3.ZERO], [Shapes.sphere(Vector3(0.02, 0.02, 0.02), Blocks.material("#1f3f94 r0.3"), 10), Vector3(0, 0.05, 0.03)]]), Vector3.ZERO, _pointer)
	for i: int in FLOORS.size():
		words(str(75 + i), 0.03, Vector3(1.088, height(i) + 0.05, 0.502), Color("c79a45"), "serif_bold")
	_station = station("Look into the model", HINT, Vector3(2.1, 1.2, 0.1), Vector3(0, BASE + 0.6, 0.5), _view(), _view() - Vector3(0, 0.03, 1))
	_station.field_of_view = 62.0
	_station.began.connect(func() -> void:
		_eye = _view()
		_tell()
		set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	_station.pressed.connect(_on_pressed)
	handle("Move the pointer", Vector3(0.12, 1.2, 0.14), Vector3(1.06, BASE + 0.6, 0.5), func(_player: Player) -> void:
		choose((storey + 1) % FLOORS.size())
		_tell())
	set_process(false)
	choose(storey, true)


static func height(i: int) -> float:
	return BASE + FLOORS[i] * SMALL_BY


func _view() -> Vector3:
	return Vector3(_along, height(storey) + 0.17, 0.98)


func choose(to: int, instant := false) -> void:
	storey = clampi(to, 0, FLOORS.size() - 1)
	for i: int in _lit.size():
		_lit[i].visible = i == storey
	if instant:
		_pointer.position.y = height(storey)
		return
	sound("cathedral_school_lift", _pointer.position, -8.0)
	create_tween().tween_property(_pointer, "position:y", height(storey), 0.5).set_trans(Tween.TRANS_SINE)


func _tell() -> void:
	Captions.say(self, (CathedralSchoolKit.words().model as Array)[storey], 6.0)


func _on_pressed(event: InputEvent) -> void:
	var by := int(event.is_action_pressed(&"forward")) - int(event.is_action_pressed(&"back"))
	if by != 0 and storey + by >= 0 and storey + by < FLOORS.size():
		choose(storey + by)
		_tell()


func _process(delta: float) -> void:
	_along = clampf(_along + _station.stick().x * delta * 0.55, -REACH, REACH)
	_eye = _eye.lerp(_view(), 1.0 - exp(-5.0 * delta))
	_station.aim(global_transform * Transform3D(Basis.looking_at(Vector3(0, -0.12, -1)), _eye))


func capture() -> Variant:
	return storey


func restore(state: Variant) -> void:
	choose(int(state), true)
