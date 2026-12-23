extends Prop
## A display case that brightens when the hall is turned to its age.

@export var age := 0
## Where its lamp hangs.
@export var lamp_height := 1.32

var _light: OmniLight3D
var _tween: Tween


func _ready() -> void:
	add_to_group(MuseumAges.GROUP)
	_light = lamp(Vector3(0, lamp_height, 0.12), Color(1.0, 0.86, 0.62), 0.0, 2.4)
	_light.visible = false


func show_age(now: int) -> void:
	var wanted := 2.2 if now == age else 0.0
	if _tween != null:
		_tween.kill()
	if wanted == 0.0 and not _light.visible:
		return
	_light.visible = true
	_tween = create_tween()
	_tween.tween_property(_light, "light_energy", wanted, 0.7)
	if wanted == 0.0:
		_tween.tween_callback(_light.hide)
