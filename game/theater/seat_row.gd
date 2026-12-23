class_name SeatRow
extends Prop
## Six theater seats. The cushions tip up when nobody is sitting on them.

const GROUP := &"theater_seats"
const PITCH := 0.58
const COUNT := 6
const RAISED := deg_to_rad(-72)

## Which row this is, for the brass plate on the end and for tickets.
@export var row := "A"
## The first seat's number.
@export var first := 1
## A cushion that never tips up, or -1.
@export var down_for_good := -1

static var _cushion: Mesh
static var _pan: Mesh

var _hinges: Array[Node3D] = []
var _taken: Seat
var _place := 0


func _ready() -> void:
	add_to_group(GROUP)
	for i: int in COUNT:
		var hinge := pivot(Vector3(seat_x(i), 0.42, -0.16))
		hinge.rotation.x = RAISED
		_add_cushion(hinge)
		_hinges.append(hinge)
	for side: float in [-1.0, 1.0]:
		var plate := words(row, 0.06, Vector3(side * (COUNT * PITCH / 2.0 + 0.036), 0.56, 0.05), Color(0.16, 0.1, 0.05), "deco")
		plate.rotation.y = side * PI / 2.0
	for node: Node in get_children():
		if node is Seat:
			var place := clampi(roundi(((node as Seat).position.x - seat_x(0)) / PITCH), 0, COUNT - 1)
			(node as Seat).used.connect(func(_by: Player) -> void: _sit(node as Seat, place))
	if down_for_good >= 0:
		_hinges[down_for_good].rotation.x = 0.0
	set_process(false)


func _sit(seat: Seat, place: int) -> void:
	_taken = seat
	_place = place
	_tip(place, true)
	set_process(true)


## Only runs while somebody sits here.
func _process(_delta: float) -> void:
	if _taken.sitter == null:
		_tip(_place, false)
		set_process(false)


static func seat_x(i: int) -> float:
	return (i - (COUNT - 1) / 2.0) * PITCH


## Cushions as the camera behind the screen sees them: all down.
func add_lowered(parent: Node3D, layers: int) -> void:
	for hinge: Node3D in _hinges:
		var down := Node3D.new()
		parent.add_child(down)
		down.global_transform = global_transform * Transform3D(Basis.IDENTITY, hinge.position)
		for shape: MeshInstance3D in _add_cushion(down):
			shape.layers = layers
			shape.position.y += 0.006


func _add_cushion(parent: Node3D) -> Array[MeshInstance3D]:
	if _cushion == null:
		_cushion = Blocks.rounded_mesh(Vector3(0.47, 0.1, 0.43), 0.04, "velvet_red")
		_pan = Blocks.rounded_mesh(Vector3(0.45, 0.025, 0.41), 0.01, "plastic_black")
	return [part(_cushion, Vector3(0, 0.05, 0.215), parent), part(_pan, Vector3(0, -0.01, 0.21), parent)]


func _tip(place: int, down: bool) -> void:
	if place == down_for_good:
		return
	sound("creak", Vector3(seat_x(place), 0.4, 0), -16.0, 1.1 if down else 0.9)
	var tween := create_tween()
	tween.tween_property(_hinges[place], "rotation:x", 0.0 if down else RAISED, 0.35).set_trans(Tween.TRANS_BACK if not down else Tween.TRANS_CUBIC)
