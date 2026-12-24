extends PenthouseRoom
## A framed print that hangs a little crooked until somebody minds.

@export_range(0, 2) var number := 0
@export var crooked := 2.2
@export var size := Vector2(0.72, 0.96)

var _frame: Node3D
var _straight := false
var _handle: Interactable


func _ready() -> void:
	remember()
	_frame = pivot(Vector3(0, size.y / 2.0, 0.02))
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.035, size.y + 0.07, 0.035), 0.006, Vector3(side * (size.x + 0.035) / 2.0, 0, 0), "pent_walnut", _frame)
		rounded(Vector3(size.x + 0.07, 0.035, 0.035), 0.006, Vector3(0, side * (size.y + 0.035) / 2.0, 0), "pent_walnut", _frame)
		box(Vector3(0.006, size.y, 0.004), Vector3(side * (size.x / 2.0 - 0.003), 0, 0.0165), "pent_brass", _frame)
		box(Vector3(size.x, 0.006, 0.004), Vector3(0, side * (size.y / 2.0 - 0.003), 0.0165), "pent_brass", _frame)
		for end: float in [-1.0, 1.0]:
			rounded(Vector3(0.07, 0.07, 0.04), 0.004, Vector3(side * (size.x / 2.0 + 0.01), end * (size.y / 2.0 + 0.01), 0.001), "pent_brass", _frame)
	merge_parts(_frame)
	picture("posters.jpg", size, Vector3(0, 0, 0.012), _frame, Rect2(number / 3.0, 0, 1 / 3.0, 1))
	_handle = handle("", Vector3(size.x, size.y, 0.06), Vector3(0, size.y / 2.0, 0.03), func(_player: Player) -> void:
		_straight = not _straight
		sound(S + "piece_up", Vector3(0, size.y, 0), -12.0, 0.8)
		create_tween().set_trans(Tween.TRANS_BACK).tween_property(_frame, "rotation:z", _angle(), 0.45)
		_describe())
	_frame.rotation.z = _angle()
	_describe()


func more() -> Variant:
	return _straight


func restore_more(state: Variant) -> void:
	_straight = bool(state)
	_frame.rotation.z = _angle()
	_describe()


func _angle() -> float:
	return 0.0 if _straight else deg_to_rad(crooked)


func _describe() -> void:
	_handle.prompt = "Nudge the picture" if _straight else "Straighten the picture"
