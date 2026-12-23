extends Prop
## The hanging board of order numbers. Number 57 has been waiting a long time.

var _making: Array[int] = []
var _ready_numbers: Array[int] = [57]
var _left: Label3D
var _right: Label3D


func _ready() -> void:
	add_to_group(FoodCourt.BOARDS)
	for side: float in [1.0, -1.0]:
		var face := pivot(Vector3(0, 0, 0))
		face.rotation.y = 0.0 if side > 0 else PI
		words("PREPARING", 0.09, Vector3(-0.45, 0.62, 0.066), Color("f0b060"), "sign", face)
		words("NOW SERVING", 0.09, Vector3(0.45, 0.62, 0.066), Color("70e0b0"), "sign", face)
		for column: float in [-0.45, 0.45]:
			var numbers := words("", 0.2, Vector3(column, 0.32, 0.066), Color("ffd080") if column < 0 else Color("a0ffd8"), "terminal", face)
			numbers.name = ("Making" if column < 0 else "Serving")
	_show()


func take(number: int) -> void:
	_making.append(number)
	_show()


func ready_for(number: int) -> void:
	_making.erase(number)
	if number not in _ready_numbers:
		_ready_numbers.append(number)
	_show()


func collect(number: int) -> void:
	_ready_numbers.erase(number)
	_show()


func _show() -> void:
	for numbers: Node in find_children("Making", "Label3D", true, false):
		(numbers as Label3D).text = _join(_making)
	for numbers: Node in find_children("Serving", "Label3D", true, false):
		(numbers as Label3D).text = _join(_ready_numbers)


func _join(numbers: Array[int]) -> String:
	return "\n".join(numbers.slice(-2).map(func(number: int) -> String: return str(number)))
