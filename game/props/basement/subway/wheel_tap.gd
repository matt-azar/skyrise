extends Prop
## The dead car over the pit. Its eight wheels ring when tapped, all but one.

const CRACKED := 5

var tapped: Array[int] = []

var _chalk: Array[Label3D] = []


func _ready() -> void:
	remember()
	var car := (load("res://game/props/generated/subway_car_shell.tscn") as PackedScene).instantiate() as Node3D
	add_child(car)
	for i: int in 8:
		var x := (-5.0 if i < 4 else 5.0) + (-0.95 if i % 2 == 0 else 0.95)
		@warning_ignore("integer_division")
		var side := -1.0 if (i / 2) % 2 == 0 else 1.0
		handle("Tap the wheel", Vector3(0.8, 0.5, 0.2), Vector3(x, 0.5, side * 1.0), _tap.bind(i))
		var mark := words("", 0.2, Vector3(x, 0.72, side * 0.812), Color("e6e0d0"), "hand")
		mark.rotation.y = 0.0 if side > 0.0 else PI
		_chalk.append(mark)
	_show()


func capture() -> Variant:
	return tapped.duplicate()


func restore(state: Variant) -> void:
	tapped.clear()
	for number: Variant in state as Array:
		tapped.append(int(number))
	_show()


func _tap(_player: Player, wheel: int) -> void:
	sound("subway_wheel_bad" if wheel == CRACKED else "subway_wheel_good", _chalk[wheel].position, -3.0, 1.0 + 0.012 * (wheel % 3))
	if not tapped.has(wheel):
		tapped.append(wheel)
		_show()
		if wheel == CRACKED:
			Captions.say(self, "That one is cracked. You chalk a cross on it.")
		elif tapped.size() == 8:
			Captions.say(self, "Seven good, one cracked. That is why it never left.")
	fact("subway_wheel_%d" % wheel)


func _show() -> void:
	for i: int in 8:
		_chalk[i].text = ("X" if i == CRACKED else "ok") if tapped.has(i) else ""
