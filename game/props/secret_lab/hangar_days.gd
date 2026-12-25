class_name LabHangarDays
extends Prop
## The board by the way in: days since the craft arrived. The button under it adds
## one.

const DAYS := 5598 # From July 19, 1947 to November 15, 1962, the last morning it was changed

var days := DAYS

var _digits: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	LabHangarKit.faces(self, [["days", Vector2(1.1, 0.64), Vector3(0, 2.3, 0.03)]])
	for i: int in 4:
		_digits.append(part(null, Vector3(-0.263 + i * 0.175, 2.3 + 0.005, 0.034)))
	handle("Advance the counter", Vector3(0.16, 0.16, 0.12), Vector3(0, 1.5, 0.05), func(_player: Player) -> void: press())
	_show()


## Counts one day more, as somebody did every morning.
func press() -> void:
	sound("button", Vector3(0, 1.5, 0.05), -6.0)
	sound("lab_hangar_flip", Vector3(0, 2.3, 0.05), -8.0)
	days = mini(days + 1, 9999)
	_show()


func _show() -> void:
	_draw(days)


func _draw(number: int) -> void:
	for i: int in 4:
		_digits[i].mesh = LabHangarKit.digit(number / int(pow(10, 3 - i)) % 10, Vector2(0.15, 0.27))


func capture() -> Variant:
	return days


func restore(state: Variant) -> void:
	days = int(state)
	_show()
