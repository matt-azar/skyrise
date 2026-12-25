class_name CathedralPipesAction
extends Prop
## The front of a chest with its cover off: a pallet, a spring and a tracker for every key. They move when the
## great organ is played, here or on the other side of the wall.

const LOW := 36 # The bottom key, by midi number.
const KEYS := 58

@export var width := 3.0
## How far down the trackers run, and how much closer together they are at the floor.
@export var drop := 0.62
@export var gather := 0.72

var _pallets: MultiMeshInstance3D
var _trackers: MultiMeshInstance3D
var _pressed: Array[float] = []
var _goal: Array[float] = []


func _ready() -> void:
	_pressed.resize(KEYS)
	_pressed.fill(0.0)
	_goal = _pressed.duplicate()
	var still: Array[Transform3D] = []
	still.resize(KEYS)
	still.fill(Transform3D.IDENTITY)
	_pallets = CathedralPipesKit.many(self, Blocks.box_mesh(Vector3(width / KEYS * 0.72, 0.022, 0.13), "#c9a878 r0.7"), still, 10.0)
	_trackers = CathedralPipesKit.many(self, Blocks.box_mesh(Vector3(0.011, 1.0, 0.004), "#b8935f r0.7"), still, 10.0)
	for i: int in KEYS:
		_place(i)
	set_process(false)
	var here := Cathedral.of(self)
	if here != null:
		here.news.connect(_on_news)


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"organ_note":
		press(int(about.note), bool(about.get("down", false)))


## A key goes down or up. Notes outside the chest borrow the pallet an octave away.
func press(note: int, down: bool) -> void:
	var i := note - LOW
	while i < 0:
		i += 12
	while i >= KEYS:
		i -= 12
	_goal[i] = 1.0 if down else 0.0
	if CathedralPipesKit.is_near(self, 9.0):
		if down:
			sound("cathedral_pipes_tracker", Vector3((float(i) / KEYS - 0.5) * width, 0, 0), -24.0, 0.8 + 0.5 * i / KEYS)
		set_process(true)
	else:
		_pressed[i] = _goal[i]
		_place(i)


func _process(delta: float) -> void:
	var busy := false
	for i: int in KEYS:
		if _pressed[i] != _goal[i]:
			_pressed[i] = move_toward(_pressed[i], _goal[i], delta / 0.05)
			_place(i)
			busy = true
	set_process(busy)


func _place(i: int) -> void:
	var x := ((i + 0.5) / KEYS - 0.5) * width
	var down := _pressed[i]
	_pallets.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, 0.2 * down), Vector3(x, -0.012 * down, 0)))
	var foot := Vector3(x * gather, -drop - 0.03 * down, 0.02)
	var head := Vector3(x, -0.015 - 0.03 * down, 0.055)
	var along := head - foot
	var up := along.normalized()
	var side := up.cross(Vector3.BACK).normalized()
	_trackers.multimesh.set_instance_transform(i, Transform3D(Basis(side, up * along.length(), side.cross(up)), (head + foot) / 2.0))
