extends Prop
## A standing ashtray by the elevator. The sand has the hotel's crest pressed into
## it, and somebody presses it again whenever it has been spoiled.

var spoiled := false

var _crest: Node3D
var _marks: Node3D


func _ready() -> void:
	remember()
	_crest = pivot(Vector3(0, 0.5965, 0))
	var letter := words("E", 0.11, Vector3(0, 0.001, 0), Color(0.42, 0.36, 0.26), "deco", _crest)
	letter.rotation.x = -PI / 2.0
	lathe([Vector2(0.092, 0), Vector2(0.095, 0.002), Vector2(0.098, 0)], Vector3.ZERO, "#a4977c r1", _crest)
	_marks = pivot(Vector3(0, 0.5965, 0))
	for i: int in 3:
		tube([Vector3(-0.08 + i * 0.01, 0, -0.05 + i * 0.045), Vector3(-0.02, 0.001, -0.06 + i * 0.05), Vector3(0.03, 0.001, -0.03 + i * 0.045), Vector3(0.085 - i * 0.012, 0, -0.045 + i * 0.05)], 0.005, "#a4977c r1", _marks)
	var use := handle("Run a finger through the sand", Vector3(0.26, 0.1, 0.26), Vector3(0, 0.62, 0), func(_player: Player) -> void:
		spoiled = true
		sound("step_soft_3", Vector3(0, 0.6, 0), -18.0, 1.6)
		_show())
	use.name = "Sand"
	_show()
	HotelBehindBack.whenever(self, 7.0, Vector3(0, 0.6, 0), func() -> void:
		if spoiled:
			spoiled = false
			_show())


func capture() -> Variant:
	return spoiled


func restore(state: Variant) -> void:
	spoiled = bool(state)
	_show()


func _show() -> void:
	_crest.visible = not spoiled
	_marks.visible = spoiled
