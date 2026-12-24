class_name HauntedBracket
extends HauntedProp
## A gas bracket with a flame to turn up or off. Only a few in a room should
## have `shines`, which is a real light.

@export var lit := true
@export var shines := false
@export var energy := 0.8

var flame: HauntedFlame

var _tap: Interactable


func _ready() -> void:
	remember()
	flame = HauntedFlame.add_to(self, Vector3(0, 0.075, 0.21), 1.9, energy if shines else 0.0, 5.0)
	lathe([Vector2(0.03, 0), Vector2(0.042, 0.03), Vector2(0.05, 0.08), Vector2(0.062, 0.12), Vector2(0.06, 0.12), Vector2(0.048, 0.08), Vector2(0.04, 0.03), Vector2(0.028, 0)],
			Vector3(0, 0.055, 0.21), "#e8d8c0 r0.2 a0.22")
	_tap = handle("", Vector3(0.2, 0.36, 0.3), Vector3(0, 0.05, 0.15), func(_by: Player) -> void: set_lit(not lit, true))
	set_lit(lit)


func set_lit(now: bool, heard := false) -> void:
	lit = now
	flame.lit = now
	_tap.prompt = "Turn off the gas" if now else "Light the gas"
	if heard:
		sound("haunted_gas_on" if now else "haunted_gas_off", Vector3(0, 0, 0.2), -10.0)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))
