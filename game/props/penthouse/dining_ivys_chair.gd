extends PenthouseKitchenProp
## Ivy's chair. After the gong it is pulled out for someone, but only while
## nobody is looking. Later it is pushed in again.

const OUT := 0.24

var pulled := false
var _expected := false
var _home := Vector3.ZERO


func _ready() -> void:
	remember()
	add_to_group(&"penthouse_ivys_chair")
	_home = position
	var clock := Timer.new()
	clock.wait_time = 0.6
	clock.autostart = true
	clock.timeout.connect(_look)
	add_child(clock)


func capture() -> Variant:
	return pulled


func restore(state: Variant) -> void:
	_move(bool(state), false)


func expect() -> void:
	_expected = true


func _look() -> void:
	if watched(Vector3(0, 0.6, 0)) or _sat_on() or away() < 1.1:
		return
	if _expected and not pulled:
		_expected = false
		_move(true)
	elif pulled and not _expected and away() > 14.0:
		_move(false)


func _sat_on() -> bool:
	return (get_node(^"Seat1") as Seat).sitter != null


func _move(out: bool, heard := true) -> void:
	if out != pulled and heard:
		sound("penthouse_kitchen_chair", Vector3.ZERO, -8.0)
	pulled = out
	position = _home - basis.z * (OUT if out else 0.0)
