extends Prop
## A lamp with a switch. Its foot is in the prop's boxes.

@export var on := true
## A short lamp for a table. The other kind stands on the floor and shines up.
@export var table := false

var _shade: MeshInstance3D
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var height := 0.29 if table else 1.52
	var outline: Array[Vector2] = [Vector2(0.03, 0), Vector2(0.17, 0.05), Vector2(0.23, 0.13), Vector2(0.235, 0.15), Vector2(0.225, 0.15), Vector2(0.16, 0.07), Vector2(0, 0.03)]
	if table:
		outline = [Vector2(0.15, 0), Vector2(0.145, 0.05), Vector2(0.115, 0.1), Vector2(0.06, 0.135), Vector2(0.0, 0.145)]
	_shade = lathe(outline, Vector3(0, height, 0), "lamp_glow")
	if table:
		ball(0.012, Vector3(0, height + 0.152, 0), "pent_brass")
	_light = lamp(Vector3(0, height + (0.2 if table else 0.3), 0), Color("ffc07a"), 0.8 if table else 1.2, 4.5 if table else 6.0)
	var switch_at := Vector3(0, height, 0) if table else Vector3(0, 1.4, 0)
	_handle = handle("", Vector3(0.24, 0.3, 0.24), switch_at, func(_player: Player) -> void:
		on = not on
		sound("click", switch_at, -10.0)
		_show())
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = state
	_show()


func _show() -> void:
	_light.visible = on
	_shade.material_override = null if on else Blocks.material("pent_cream")
	_handle.prompt = "Switch off" if on else "Switch on"
