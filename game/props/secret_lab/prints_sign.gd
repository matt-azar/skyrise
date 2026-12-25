class_name LabPrintsSign
extends Prop
## A small enameled steel sign, screwed to the wall. The origin is its middle.
## Knock on one and it rings.

## A name in tools/assets/lab_prints.py's SIGNS, without the "sign_".
@export var shows := "radiation"

var _plate: Node3D
var _shake: Tween


func _ready() -> void:
	var size := LabPrintsMade.size_of("sign_" + shows)
	_plate = pivot(Vector3.ZERO)
	part(Blocks.rounded_mesh(Vector3(size.x + 0.006, size.y + 0.006, 0.005), 0.002, "#d8d2be r0.25"), Vector3(0, 0, 0.0045), _plate)
	part(LabPrintsMade.mesh("sign_" + shows, "enamel"), Vector3(0, 0, 0.0078), _plate)
	handle("Knock on the sign", Vector3(size.x, size.y, 0.03), Vector3(0, 0, 0.015), func(_by: Player) -> void: knock())


func knock() -> void:
	sound("lab_prints_enamel", Vector3(0, 0, 0.02), -5.0, 1.0 + 0.25 * (0.3 - LabPrintsMade.size_of("sign_" + shows).x))
	if _shake != null:
		_shake.kill()
	_shake = create_tween()
	for turn: float in [0.012, -0.009, 0.005, 0.0]:
		_shake.tween_property(_plate, ^"rotation:y", turn, 0.05)
	fact("lab_sign")
