extends PenthouseRoom
## A standing mirror with a sheet over half of it. The silver has gone dark, so it
## shows the room and only the idea of a person.

const DOWN := 1.62

var _sheet: Node3D
var _glass: Node3D
var _covered := true
var _handle: Interactable
var _tilt := 0


func _ready() -> void:
	remember()
	_glass = pivot(Vector3(0, 0.98, 0))
	var outline := PackedVector2Array()
	var inner := PackedVector2Array()
	for step: Vector2 in [Vector2(-0.33, -0.8), Vector2(0.33, -0.8), Vector2(0.33, 0.62), Vector2(0.24, 0.62), Vector2(0.24, 0.74), Vector2(0.13, 0.74), Vector2(0.13, 0.84), Vector2(-0.13, 0.84), Vector2(-0.13, 0.74), Vector2(-0.24, 0.74), Vector2(-0.24, 0.62), Vector2(-0.33, 0.62)]:
		outline.append(step)
		inner.append(step - Vector2(signf(step.x), signf(step.y)) * 0.035)
	part(Shapes.prism(outline, 0.035, Blocks.material("pent_walnut")), Vector3.ZERO, _glass)
	part(Shapes.prism(inner, 0.004, Blocks.material("pent_brass")), Vector3(0, 0, 0.018), _glass)
	var silver := PackedVector2Array()
	for point: Vector2 in inner:
		silver.append(point - Vector2(signf(point.x), signf(point.y)) * 0.006)
	part(Shapes.prism(silver, 0.004, Blocks.material("#7d817c r0.2 m1")), Vector3(0, 0, 0.02), _glass)
	merge_parts(_glass)
	_glass.rotation.x = -0.06
	_sheet = pivot(Vector3(0, 0, 0))
	var linen := folded([Vector2(0.46, -1.35), Vector2(0.43, -1.0), Vector2(0.4, -0.5), Vector2(0.37, -0.15), Vector2(0.3, 0.0), Vector2(0.05, 0.03)], Vector2(1.0, 0.36), 9, 0.13, cloth("pent_cream"))
	part(linen, Vector3.ZERO, _sheet).rotation.z = 0.05
	_handle = handle("", Vector3(0.8, 1.75, 0.3), Vector3(0, 0.98, 0.0), func(_player: Player) -> void:
		if _covered:
			_cover(false)
			Captions.say(self, "The silver has gone dark with age. It has your outline right, more or less.")
			return
		_tilt = (_tilt + 1) % 3
		if _tilt == 0:
			_cover(true)
			return
		sound(S + "piece_up", Vector3(0, 1, 0), -8.0, 0.7)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_glass, "rotation:x", [-0.06, -0.2, 0.09][_tilt], 0.5)
		_describe())
	_cover(true, true)


func more() -> Variant:
	return _covered


func restore_more(state: Variant) -> void:
	_cover(bool(state), true)


func _describe() -> void:
	_handle.prompt = "Lift the sheet" if _covered else ("Cover the mirror" if _tilt == 2 else "Tilt the mirror")


func _cover(now: bool, instant := false) -> void:
	_covered = now
	_tilt = 0
	_describe()
	# Lifted, it lies in a heap behind one foot.
	var at := Vector3(0, DOWN + 0.24, 0.0) if now else Vector3(0.42, 0.2, -0.16)
	var shape := Vector3.ONE if now else Vector3(0.62, 0.13, 1.1)
	if instant:
		_sheet.position = at
		_sheet.scale = shape
		return
	sound(S + "cloth", Vector3(0, 1.2, 0), -4.0, 0.8)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_glass, "rotation:x", -0.06, 0.4)
	tween.tween_property(_sheet, "position:x", at.x, 0.75)
	tween.tween_property(_sheet, "position:z", at.z, 0.75)
	tween.tween_property(_sheet, "position:y", at.y, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if not now else Tween.EASE_OUT)
	tween.tween_property(_sheet, "scale", shape, 0.75)
