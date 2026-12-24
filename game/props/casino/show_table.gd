class_name CasinoShowTable
extends Prop
## A table in the showroom with a small lamp. The lamps come on one by one as the midnight
## show goes well, as if somebody had been shown to each table.

@export var lamp_at := Vector3(0, 0.74, 0)
@export var on := false

var _shade: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	add_to_group(&"casino_show_tables")
	remember()
	_make()
	show_lamp(on)


func _make() -> void:
	lathe([Vector2(0.055, 0.0), Vector2(0.05, 0.012), Vector2(0.012, 0.03), Vector2(0.01, 0.15)], lamp_at, "#c9973f r0.3 m0.7")
	_shade = lathe([Vector2(0.095, 0.12), Vector2(0.05, 0.225)], lamp_at, "#c8452f r0.6")
	_shade.visibility_range_end = 0.0
	_handle = handle("", Vector3(0.2, 0.28, 0.2), lamp_at + Vector3(0, 0.13, 0), func(_player: Player) -> void:
		sound("click", lamp_at, -12.0)
		show_lamp(not on))


func show_lamp(now: bool) -> void:
	on = now
	_shade.material_override = Blocks.material("#ff9a50 g1.9" if on else "#8a3a2a r0.7")
	_handle.prompt = "Turn the lamp off" if on else "Turn the lamp on"


func capture() -> Dictionary:
	return {"on": on}


func restore(state: Dictionary) -> void:
	show_lamp(bool(state.get("on", on)))
