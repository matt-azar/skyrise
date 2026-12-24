class_name MobyTownLamp
extends Prop
## A brass whale-oil lamp with two wicks. It can be snuffed and lit.

@export var on := true

var _flames: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		cylinder(0.006, 0.025, Vector3(side * 0.014, 0.235, 0), "#9a7a3e r0.4 m0.85")
		_flames.append(lathe([Vector2(0, 0), Vector2(0.008, 0.012), Vector2(0.006, 0.024), Vector2(0, 0.045)], Vector3(side * 0.014, 0.248, 0), "#ffb45e g3"))
	_light = lamp(Vector3(0, 0.34, 0), Color("ffb870"), 0.5, 3.2)
	_handle = handle("", Vector3(0.16, 0.3, 0.16), Vector3(0, 0.15, 0), func(_player: Player) -> void:
		show_light(not on)
		sound("hotel_match" if on else "hotel_snuff", Vector3(0, 0.25, 0), -12.0))
	remember()
	show_light(on)
	Blocks.light_from_probes(self)


func show_light(now: bool) -> void:
	on = now
	_light.visible = now
	_handle.prompt = "Snuff the lamp" if now else "Light the lamp"
	for flame: MeshInstance3D in _flames:
		flame.visible = now


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	show_light(bool(state))
