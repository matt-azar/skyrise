extends Prop
## The desk lamp in the bunk room. The origin is under its foot.

@export var on := true

var _light: OmniLight3D
var _bulb: MeshInstance3D
var _use: Interactable


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.078, 0.008), Vector2(0.03, 0.022), Vector2(0, 0.024)], Vector3.ZERO, "#e9ebe5 r0.35")
	tube([Vector3(0, 0.02, 0), Vector3(-0.02, 0.2, 0), Vector3(0.02, 0.34, 0), Vector3(0.1, 0.4, 0)], 0.007, "#b4b9bb r0.3 m0.8")
	lathe([Vector2(0.085, 0), Vector2(0.087, 0.005), Vector2(0.06, 0.07), Vector2(0.02, 0.09), Vector2(0, 0.09)], Vector3(0.13, 0.33, 0), "#6f7a3a r0.4").rotation.z = 0.12
	MoonLivingKit.Squash.parts(self)
	_bulb = ball(0.034, Vector3(0.13, 0.35, 0), "#ffe0b0 g3")
	_light = lamp(Vector3(0.14, 0.28, 0.05), Color("ffd29a"), 1.0, 3.2)
	_use = handle("", Vector3(0.28, 0.44, 0.2), Vector3(0.06, 0.22, 0), func(_player: Player) -> void:
		_show(not on)
		sound("click", Vector3.ZERO, -8.0))
	_show(on)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_show(bool(state))


func _show(now: bool) -> void:
	on = now
	_light.visible = on
	_bulb.visible = on
	_use.prompt = "Turn off the lamp" if on else "Turn on the lamp"
