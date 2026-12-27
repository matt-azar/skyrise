extends Prop
## Five decks of sample tins on a column. A push turns them.

var turned := 0.0

var _rotor: Node3D
var _tween: Tween


func _ready() -> void:
	remember()
	_rotor = pivot(Vector3.ZERO)
	part(MoonLabParts.of("carousel", "Rotor"), Vector3.ZERO, _rotor)
	handle("Turn the carousel", Vector3(0.92, 1.7, 0.92), Vector3(0, 1.0, 0), func(_player: Player) -> void: _turn())


func _turn() -> void:
	turned += PI / 3.0
	sound("moon_lab_slide", Vector3(0, 1.0, 0), -8.0, 0.7)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_rotor, ^"rotation:y", turned, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func capture() -> Variant:
	return fmod(turned, TAU)


func restore(state: Variant) -> void:
	turned = float(state)
	_rotor.rotation.y = turned
