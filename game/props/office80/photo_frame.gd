extends Prop
## A framed photo on a desk. Turn it around to read what is written on the back.

const SIZE := Vector2(0.15, 0.11)

@export var art := "photo_beach"
@export var written := "Cape May, 1979"

var turned := false

var _frame: Node3D
var _move: Tween


func _ready() -> void:
	remember()
	_frame = pivot(Vector3.ZERO)
	var leaning := pivot(Vector3(0, 0.004, 0.018), _frame)
	leaning.rotation.x = -0.2
	var middle := Vector3(0, SIZE.y / 2.0 + 0.01, 0)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, SIZE.y + 0.02, 0.012), middle + Vector3(side * (SIZE.x + 0.01) / 2.0, 0, 0), "#b08a44 r0.35 m1", leaning)
		box(Vector3(SIZE.x, 0.01, 0.012), middle + Vector3(0, side * (SIZE.y + 0.01) / 2.0, 0), "#b08a44 r0.35 m1", leaning)
	box(Vector3(SIZE.x, SIZE.y, 0.004), middle - Vector3(0, 0, 0.003), "#cdb890 r0.9", leaning)
	var leg := box(Vector3(0.03, 0.095, 0.003), Vector3(0, 0.047, -0.03), "#3a2a1c r0.8", _frame)
	leg.rotation.x = 0.36
	Office80Brandt.fuse(leaning)
	var face := part(Office80Poster.sheet(SIZE, Office80Poster.print_of(art)), middle + Vector3(0, 0, 0.001), leaning)
	face.name = "Photo"
	var note := words(written, 0.014, middle + Vector3(0, 0.026, -0.0056), Color("25408f"), "hand", leaning)
	note.rotation.y = PI
	note.double_sided = false
	note.visibility_range_end = 4.0
	handle("Turn it around", Vector3(0.18, 0.14, 0.09), Vector3(0, 0.07, 0), func(_player: Player) -> void: turn())


func turn() -> void:
	turned = not turned
	if _move != null:
		_move.kill()
	_move = create_tween()
	_move.tween_property(_frame, ^"rotation:y", PI if turned else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	sound("page", Vector3(0, 0.05, 0), -14.0, 1.3)


func capture() -> Dictionary:
	return {"turned": turned}


func restore(state: Dictionary) -> void:
	turned = state.get("turned", false)
	_frame.rotation.y = PI if turned else 0.0
