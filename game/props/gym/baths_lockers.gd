class_name GymBathsLockers
extends Prop
## Eight steel lockers, four across and two high. Every one opens. What is inside
## is made when its door opens and goes when it shuts, and is listed by number in
## data/gym/baths.json. The doors and number plates are one draw each.

const PITCH := 0.38
const DOOR := Vector3(0.366, 0.9, 0.016)
const LOW := 0.12
const TIER := 0.92
const FRONT := 0.232
const SWING := -1.92
const PAINTS: Dictionary[String, String] = {
	"W": "#f1ece0", "G": "#3f8f5f", "Y": "#f2b632", "O": "#e4572e", "S": "#7fb9e0", "C": "#1f57b8",
}

@export var first := 1
## One letter for each door, the upper row first: White, Green, Yellow, Orange, Sky or Cobalt.
@export var paint := "WWWWWWWW"
## The numbers of the doors that stand open when the player first comes, such as "28 30".
@export var ajar := ""

var is_open: Array[bool] = []
var solved: Array[bool] = []
var taken: Dictionary = {} ## Things carried off, as "number:index".

var _doors: MultiMesh
var _plates: MultiMesh
var _handles: Array[Interactable] = []
var _angles: Array[float] = []
var _insides: Array[Node3D] = []
var _dials: Dictionary[int, GymBathsDial] = {}

static var _door_mesh: ArrayMesh
static var _plate_mesh: QuadMesh


func _ready() -> void:
	remember()
	is_open.resize(8)
	solved.resize(8)
	_angles.resize(8)
	_insides.resize(8)
	if _door_mesh == null:
		_door_mesh = _make_door()
		_plate_mesh = QuadMesh.new()
		_plate_mesh.size = Vector2(0.105, 0.06)
		_plate_mesh.material = GymBaths.shader("plate", {"digits": GymBaths.picture("digits")})
	_doors = _many(_door_mesh, true)
	_plates = _many(_plate_mesh, false)
	for i: int in 8:
		_doors.set_instance_color(i, Color(PAINTS[paint[i]]))
		_plates.set_instance_custom_data(i, Color((first + i) / 255.0, 0, 0))
		_handles.append(handle("", Vector3(DOOR.x, DOOR.y, 0.05), Vector3.ZERO, _use.bind(i)))
		if contents(i).has("combination"):
			_add_dial(i)
		is_open[i] = str(number(i)) in ajar.split(" ")
		if is_open[i]:
			_fill(i)
		_place(SWING if is_open[i] else 0.0, i)
		_show(i)


func capture() -> Variant:
	return {"open": is_open, "solved": solved, "taken": taken}


func restore(state: Variant) -> void:
	solved.assign(state.solved)
	taken = (state.taken as Dictionary).duplicate()
	for i: int in 8:
		is_open[i] = bool(state.open[i])
		_empty(i)
		if is_open[i]:
			_fill(i)
		_place(SWING if is_open[i] else 0.0, i)
		_show(i)


func number(i: int) -> int:
	return first + i


## What the data says about a locker, or nothing.
func contents(i: int) -> Dictionary:
	return (GymBaths.data().lockers as Dictionary).get(str(number(i)), {})


## The lower left corner of a door.
func corner(i: int) -> Vector3:
	return Vector3((i % 4 - 2) * PITCH + 0.007, LOW + (TIER if i < 4 else 0.0), FRONT)


func open(i: int, now: bool) -> void:
	if is_open[i] == now:
		return
	is_open[i] = now
	if now:
		_fill(i)
	_show(i)
	sound("bowling_locker_open" if now else "bowling_locker_close", corner(i) + DOOR / 2.0, -9.0, 0.96 + 0.02 * (number(i) % 5))
	var tween := create_tween()
	tween.tween_method(_place.bind(i), _angles[i], SWING if now else 0.0, 0.5 if now else 0.35).set_trans(Tween.TRANS_SINE)
	if not now:
		tween.tween_callback(_empty.bind(i))


func _use(_player: Player, i: int) -> void:
	open(i, not is_open[i])


func _show(i: int) -> void:
	_handles[i].prompt = ("Close locker %d" if is_open[i] else "Open locker %d") % number(i)
	var locked := _dials.has(i) and not solved[i]
	_handles[i].enabled = not locked
	if _dials.has(i):
		_dials[i].station.enabled = locked


func _place(angle: float, i: int) -> void:
	_angles[i] = angle
	var hinge := Transform3D(Basis(Vector3.UP, angle), corner(i))
	_doors.set_instance_transform(i, hinge)
	_plates.set_instance_transform(i, hinge * Transform3D(Basis.IDENTITY, Vector3(DOOR.x / 2.0, 0.6, DOOR.z / 2.0 + 0.0035)))
	_handles[i].transform = hinge * Transform3D(Basis.IDENTITY, Vector3(DOOR.x / 2.0, DOOR.y / 2.0, 0))
	if _dials.has(i):
		_dials[i].transform = hinge * Transform3D(Basis.IDENTITY, Vector3(DOOR.x - 0.075, 0.47, DOOR.z / 2.0))


func _fill(i: int) -> void:
	if _insides[i] != null:
		return
	var root := pivot(corner(i) + Vector3(DOOR.x / 2.0, 0.012, -0.21))
	_insides[i] = root
	GymBathsThings.fill(self, root, number(i), contents(i).get("things", []))


func _empty(i: int) -> void:
	if _insides[i] != null and not is_open[i]:
		_insides[i].queue_free()
		_insides[i] = null


func _add_dial(i: int) -> void:
	var dial := GymBathsDial.new()
	dial.name = "Dial%d" % number(i)
	dial.code.assign(contents(i).combination)
	add_child(dial)
	_dials[i] = dial
	var at := corner(i) + Vector3(DOOR.x - 0.075, 0.47, 0.03)
	dial.station = station("Try the lock on %d" % number(i), "[A] [D]  Turn left, right      [Space]  Pull      [Esc]  Leave it", Vector3(0.36, 0.86, 0.05), corner(i) + Vector3(DOOR.x / 2.0, DOOR.y / 2.0, 0.02), at + Vector3(0, 0.03, 0.3), at)
	dial.station.name = "Lock%d" % number(i)
	dial.station.field_of_view = 40.0
	dial.wire()
	dial.opened.connect(func() -> void:
		solved[i] = true
		_show(i)
		open(i, true))


func _many(mesh: Mesh, colors: bool) -> MultiMesh:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.use_colors = colors
	made.use_custom_data = not colors
	made.mesh = mesh
	made.instance_count = 8
	made.custom_aabb = AABB(Vector3(-1.2, 0, -0.2), Vector3(2.4, 2.1, 1.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = made
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	return made


## The paint is white and takes each door's own color. Dark slots stay dark.
static func _make_door() -> ArrayMesh:
	var door := BowlingAssembly.new()
	var white := "#ffffff r0.36"
	var x := DOOR.x / 2.0
	door.rounded(Vector3(DOOR.x, DOOR.y, DOOR.z), 0.004, Vector3(x, DOOR.y / 2.0, 0), white)
	for y: float in [0.08, 0.7]:
		for i: int in 6:
			door.box(Vector3(0.2, 0.007, 0.008), Vector3(x, y + i * 0.022, DOOR.z / 2.0), white, Vector3(35, 0, 0))
			door.box(Vector3(0.196, 0.006, 0.001), Vector3(x, y - 0.007 + i * 0.022, DOOR.z / 2.0), "#26282a r0.36")
	door.rounded(Vector3(0.119, 0.074, 0.004), 0.0015, Vector3(x, 0.6, DOOR.z / 2.0 + 0.001), "chrome")
	door.rounded(Vector3(0.034, 0.13, 0.005), 0.002, Vector3(DOOR.x - 0.034, 0.45, DOOR.z / 2.0 + 0.001), "chrome")
	door.rounded(Vector3(0.015, 0.075, 0.02), 0.005, Vector3(DOOR.x - 0.034, 0.46, DOOR.z / 2.0 + 0.01), "chrome")
	return door.build()
