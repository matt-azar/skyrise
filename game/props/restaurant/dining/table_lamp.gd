extends Prop
## A small opal lamp for a table. Only the one on table seven throws light of its own.

@export var on := true
@export var live := false

var _shade: MeshInstance3D
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_shade = lathe([Vector2(0.012, 0.16), Vector2(0.085, 0.172), Vector2(0.092, 0.184), Vector2(0.075, 0.22), Vector2(0.035, 0.25), Vector2(0.012, 0.262), Vector2(0, 0.264)], Vector3.ZERO, "#ffe6b8 r0.4 g1.3")
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball(0.009, Vector3(0, 0.268, 0), "#b08a45 r0.34 m0.85")
	if live:
		_light = lamp(Vector3(0, 0.3, 0), Color("ffd49a"), 0.5, 2.2)
	_handle = handle("", Vector3(0.16, 0.28, 0.16), Vector3(0, 0.14, 0), func(_player: Player) -> void:
		_show(not on)
		sound("click", Vector3.UP * 0.1, -14.0, 1.3))
	_show(on)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_show(bool(state))


func _show(now: bool) -> void:
	on = now
	_handle.prompt = "Turn the lamp off" if on else "Turn the lamp on"
	_shade.material_override = null if on else Blocks.material("#cfc6b0 r0.4")
	if _light != null:
		_light.visible = on
