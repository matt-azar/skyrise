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

static var _cushion: ArrayMesh

var _cushions: MultiMesh # One draw for the row.
var _angles := PackedFloat32Array()
var _taken: Seat
var _place := 0


func _ready() -> void:
	add_to_group(GROUP)
	_cushions = _make_cushions(COUNT)
	_angles.resize(COUNT)
	for i: int in COUNT:
		_turn(0.0 if i == down_for_good else RAISED, i)
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = _cushions
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(shown)
	for side: float in [-1.0, 1.0]:
		var plate := words(row, 0.06, Vector3(side * (COUNT * PITCH / 2.0 + 0.036), 0.56, 0.05), Color(0.16, 0.1, 0.05), "deco")
		plate.rotation.y = side * PI / 2.0
		plate.visibility_range_end = 5.0
	for node: Node in get_children():
		if node is Seat:
			var place := clampi(roundi(((node as Seat).position.x - seat_x(0)) / PITCH), 0, COUNT - 1)
			(node as Seat).used.connect(func(_by: Player) -> void: _sit(node as Seat, place))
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


## How far a cushion is tipped up, in radians: 0 is down.
func angle(place: int) -> float:
	return _angles[place]


func _hinge(place: int) -> Vector3:
	return Vector3(seat_x(place), 0.42, -0.16)


func _turn(to: float, place: int) -> void:
	_angles[place] = to
	_cushions.set_instance_transform(place, Transform3D(Basis(Vector3.RIGHT, to), _hinge(place)))


## Cushions as the camera behind the screen sees them: all down.
static func add_lowered(rows: Array[Node], parent: Node3D, layers: int) -> void:
	var many := _make_cushions(rows.size() * COUNT)
	var back := parent.global_transform.affine_inverse()
	for i: int in many.instance_count:
		var row_node := rows[i / COUNT] as SeatRow
		var at := row_node._hinge(i % COUNT) + Vector3.UP * 0.006
		many.set_instance_transform(i, back * row_node.global_transform * Transform3D(Basis.IDENTITY, at))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.layers = layers
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(shown)


static func _make_cushions(count: int) -> MultiMesh:
	if _cushion == null:
		_cushion = ArrayMesh.new()
		_add_shape(Vector3(0.47, 0.1, 0.43), 0.04, "velvet_red", Vector3(0, 0.05, 0.215))
		_add_shape(Vector3(0.45, 0.025, 0.41), 0.01, "plastic_black", Vector3(0, -0.01, 0.21))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _cushion
	many.instance_count = count
	return many


static func _add_shape(size: Vector3, radius: float, material: String, at: Vector3) -> void:
	var tool := SurfaceTool.new()
	var from := Blocks.rounded_mesh(size, radius, material)
	tool.append_from(Shapes.loose(from), 0, Transform3D(Basis.IDENTITY, at))
	tool.set_material(from.surface_get_material(0))
	tool.commit(_cushion)


func _tip(place: int, down: bool) -> void:
	if place == down_for_good:
		return
	sound("creak", Vector3(seat_x(place), 0.4, 0), -16.0, 1.1 if down else 0.9)
	var tween := create_tween()
	tween.tween_method(_turn.bind(place), _angles[place], 0.0 if down else RAISED, 0.35).set_trans(Tween.TRANS_BACK if not down else Tween.TRANS_CUBIC)
