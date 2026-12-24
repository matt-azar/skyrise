extends Prop
## A brass viewer on the balcony rail, pointed at the old skeleton.

const WIDEST := 42.0
const CLOSEST := 7.0

var _head: Node3D
var _yoke: Node3D
var _eye: Marker3D
var _station: PropStation
var _turn := Vector2(0.0, -0.6)


func _ready() -> void:
	_yoke = pivot(Vector3(0, 1.36, 0))
	tube([Vector3(0, -0.12, 0), Vector3(0, -0.05, 0)], 0.03, "museum_brass", _yoke)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.02, 0.17, 0.05), 0.008, Vector3(side * 0.098, 0, 0), "museum_brass", _yoke)
	rounded(Vector3(0.21, 0.025, 0.05), 0.008, Vector3(0, -0.075, 0), "museum_brass", _yoke)
	_head = pivot(Vector3.ZERO, _yoke)
	rounded(Vector3(0.17, 0.13, 0.24), 0.05, Vector3.ZERO, "#274034 r0.35 m0.4", _head)
	for side: float in [-1.0, 1.0]:
		var barrel := lathe([Vector2(0.036, 0), Vector2(0.04, 0.02), Vector2(0.034, 0.03), Vector2(0.034, 0.1), Vector2(0.042, 0.11), Vector2(0.042, 0.13), Vector2(0.03, 0.13), Vector2(0, 0.12)], Vector3(side * 0.045, 0, 0.1), "museum_brass", _head)
		barrel.rotation.x = PI / 2.0
		var cup := cylinder(0.022, 0.04, Vector3(side * 0.034, 0.01, -0.135), "#15130f r0.7", _head)
		cup.rotation.x = PI / 2.0
	_eye = Marker3D.new()
	_eye.position = Vector3(0, 0, 0.26)
	_eye.rotation.y = PI # Out of the far end, clear of the barrels.
	_head.add_child(_eye)
	_station = station("Look through viewer", "[W] [A] [S] [D]  Aim      Hold [E]  Look closer", Vector3(0.3, 0.34, 0.34), Vector3(0, 1.36, 0), Vector3(0, 1.36, -0.1), Vector3(0, 0, 4))
	_station.rotation.y = PI # Used from the wall side.
	_station.view = _eye
	_station.field_of_view = WIDEST
	_station.began.connect(func() -> void: set_process(true))
	_aim()
	set_process(false)


func _process(delta: float) -> void:
	if not _station.in_use():
		set_process(false)
		_station.field_of_view = WIDEST
		return
	var speed := _station.field_of_view / WIDEST * 0.7
	var stick := _station.stick()
	_turn.x = clampf(_turn.x - stick.x * speed * delta, -1.0, 1.0)
	_turn.y = clampf(_turn.y - stick.y * speed * delta, -0.95, 0.35)
	var wanted := CLOSEST if _station.is_held() else WIDEST
	_station.field_of_view = lerpf(_station.field_of_view, wanted, 1.0 - exp(-2.2 * delta))
	_aim()


func _aim() -> void:
	_yoke.rotation.y = _turn.x
	_head.rotation.x = -_turn.y
