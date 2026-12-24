extends Prop
## A lamp the player can switch. The still parts are the prop's boxes; the
## shade and its light are made here.

var at := Vector3(0, 0.42, 0.1) # The middle of the shade.
@export var top := 0.035
@export var bottom := 0.1
@export var tall := 0.12
@export var energy := 0.8
@export var reach := 3.2
@export var title := "lamp"
@export var is_on := true

var _shade: MeshInstance3D
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_shade = lathe([Vector2(bottom - 0.004, 0), Vector2(bottom, 0), Vector2(lerpf(bottom, top, 0.45) + 0.012, tall * 0.5), Vector2(top, tall), Vector2(top * 0.3, tall), Vector2(0, tall)], at - Vector3(0, tall / 2.0, 0), "lamp_glow")
	lathe([Vector2(bottom + 0.001, 0), Vector2(bottom + 0.005, 0), Vector2(bottom + 0.005, 0.01), Vector2(bottom - 0.002, 0.01)], at - Vector3(0, tall / 2.0, 0), "pent_brass")
	lathe([Vector2(top + 0.004, 0), Vector2(top + 0.004, 0.012), Vector2(top * 0.4, 0.02), Vector2(0, 0.02)], at + Vector3(0, tall / 2.0 - 0.004, 0), "pent_brass")
	_light = lamp(at - Vector3(0, tall / 2.0 + 0.03, 0), Color("ffc07a"), energy, reach)
	_handle = handle("", Vector3(0.26, at.y + 0.04, 0.3), Vector3(0, at.y / 2.0 + 0.03, at.z / 2.0), func(_player: Player) -> void:
		sound("click", at, -10.0)
		_switch(not is_on))
	Blocks.light_from_probes(self)
	_switch(is_on)


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	_switch(bool(state))


func _switch(now: bool) -> void:
	is_on = now
	_light.visible = now
	_shade.material_override = null if now else Blocks.material("pent_cream")
	_handle.prompt = ("Switch off the " if now else "Switch on the ") + title
