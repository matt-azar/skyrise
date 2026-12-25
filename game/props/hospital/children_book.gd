class_name HospitalChildrenBook
extends HospitalChildrenProp
## "Lamb Counts to Eight", written and painted by Nurse Bell. Eight pages in four pairs,
## drawn by tools/hospital/children_art.py. It lies with the top of its cover toward -Z.

const PAGE := 0.2
const TURN_SECONDS := 0.5
const SPREADS := 4
const HELD_AT := Vector3(0, 0.36, 0.2)

var spread := 0

var _station: PropStation
var _book: Node3D
var _cover: Node3D
var _left: MeshInstance3D
var _right: MeshInstance3D
var _leaf: Node3D
var _front: MeshInstance3D
var _back: MeshInstance3D
var _pages: Array[ArrayMesh] = []
var _is_moving := false


func _ready() -> void:
	var sheets: Array[StandardMaterial3D] = [picture("book_0.png", 0.75, 0.14), picture("book_1.png", 0.75, 0.14)]
	for i: int in SPREADS * 2:
		_pages.append(quad(Vector2(PAGE, PAGE), Rect2(0.5 * (i % 2), 0.5 * (i % 4 / 2), 0.5, 0.5), sheets[i / 4]))
	_cover = pivot(Vector3.ZERO)
	rounded(Vector3(PAGE + 0.006, 0.012, PAGE + 0.006), 0.003, Vector3(0, 0.006, 0), "#7a261c r0.6", _cover)
	part(quad(Vector2(PAGE, PAGE), Rect2(0, 0, 1, 1), picture("book_cover.png", 0.55, 0.1)), Vector3(0, 0.0126, 0), _cover).rotation.x = -PI / 2.0
	_book = pivot(HELD_AT)
	_book.rotation.x = deg_to_rad(38)
	rounded(Vector3(PAGE * 2 + 0.012, 0.004, PAGE + 0.012), 0.0015, Vector3(0, -0.005, 0), "#7a261c r0.6", _book)
	_left = _sheet(_book, Vector3(-PAGE / 2.0, 0, 0))
	_right = _sheet(_book, Vector3(PAGE / 2.0, 0, 0))
	_leaf = pivot(Vector3(0, 0.0006, 0), _book)
	_front = _sheet(_leaf, Vector3(PAGE / 2.0, 0.0004, 0))
	_back = _sheet(_leaf, Vector3(PAGE / 2.0, -0.0004, 0))
	_back.rotation = Vector3(PI / 2.0, 0, PI)
	_book.hide()
	var up := _book.basis.y
	_station = station("Read “Lamb Counts to Eight”", "[A] [D]  Turn the page      [Esc]  Put down", Vector3(PAGE, 0.05, PAGE), Vector3(0, 0.025, 0), HELD_AT + up * 0.34, HELD_AT)
	_station.event_name = &"item_read"
	_station.field_of_view = 46.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		spread = 0
		_cover.hide()
		_book.show()
		_show()
		sound("page", HELD_AT, -8.0))
	_station.finished.connect(func() -> void:
		_book.hide()
		_cover.show())


## Turns one leaf. False at either end.
func turn(step: int) -> bool:
	var next := spread + step
	if _is_moving or next < 0 or next >= SPREADS:
		return false
	_is_moving = true
	var low := mini(spread, next)
	_left.mesh = _pages[low * 2]
	_right.mesh = _pages[low * 2 + 3]
	_front.mesh = _pages[low * 2 + 1]
	_back.mesh = _pages[low * 2 + 2]
	_leaf.show()
	sound("page", HELD_AT, -8.0, randf_range(0.95, 1.1))
	var tween := create_tween()
	tween.tween_property(_leaf, "rotation:z", PI if step > 0 else 0.0, TURN_SECONDS).from(0.0 if step > 0 else PI).set_trans(Tween.TRANS_SINE)
	spread = next
	await tween.finished
	_is_moving = false
	_show()
	return true


func _on_pressed(event: InputEvent) -> void:
	var button := (event as InputEventMouseButton).button_index if event is InputEventMouseButton and event.is_pressed() else MOUSE_BUTTON_NONE
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"fire") or button == MOUSE_BUTTON_LEFT:
		if not await turn(1) and spread == SPREADS - 1 and not _is_moving:
			_station.leave()
	elif event.is_action_pressed(&"left") or button == MOUSE_BUTTON_RIGHT:
		turn(-1)


func _sheet(parent: Node3D, at: Vector3) -> MeshInstance3D:
	var one := part(_pages[0], at, parent)
	one.rotation.x = -PI / 2.0
	return one


func _show() -> void:
	_left.mesh = _pages[spread * 2]
	_right.mesh = _pages[spread * 2 + 1]
	_leaf.hide()
