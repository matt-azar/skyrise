class_name LabHangarDays
extends Prop
## The board by the way in: "This hangar has gone 5614 days without a visitor". The
## button under it does what it should.

const DAYS := 5614 # From the summer of 1947 to November 1962

var days := DAYS

var _digits: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	LabHangarKit.faces(self, [["days", Vector2(1.1, 0.64), Vector3(0, 2.3, 0.03)]])
	for i: int in 4:
		_digits.append(part(null, Vector3(-0.263 + i * 0.175, 2.3 + 0.005, 0.034)))
	handle("Press the button under the board", Vector3(0.16, 0.16, 0.12), Vector3(0, 1.5, 0.05), func(_player: Player) -> void: press())
	_show()


func press() -> void:
	sound("button", Vector3(0, 1.5, 0.05), -6.0)
	if days == 0:
		sound("lab_hangar_flip", Vector3(0, 2.3, 0.05), -10.0)
		return
	var from := days
	days = 0
	var roll := create_tween()
	for i: int in 9:
		roll.tween_callback(func() -> void:
			sound("lab_hangar_flip", Vector3(0, 2.3, 0.05), -6.0, randf_range(0.9, 1.1))
			_draw(int(from * (1.0 - (i + 1) / 9.0))))
		roll.tween_interval(0.13 + i * 0.02)
	roll.tween_callback(_show)
	roll.tween_callback(func() -> void: sound("desk_bell", Vector3(0, 2.3, 0), -12.0))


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
