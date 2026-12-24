class_name HauntedGasolier
extends HauntedProp
## A brass gaslight on a rod from the ceiling, with a chain to turn it down.
## The origin is at the ceiling.

const DROP := 1.25
const OUT := 0.34

@export var lit := true
@export var energy := 0.75

var _flames: Array[HauntedFlame] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	for i: int in 4:
		var at := Vector3(cos(TAU * i / 4.0 + 0.4) * OUT, -DROP + 0.115, sin(TAU * i / 4.0 + 0.4) * OUT)
		_flames.append(HauntedFlame.add_to(self, at, 1.7))
		lathe([Vector2(0.03, 0), Vector2(0.05, 0.03), Vector2(0.062, 0.075), Vector2(0.056, 0.11), Vector2(0.066, 0.135), Vector2(0.063, 0.135), Vector2(0.053, 0.11), Vector2(0.059, 0.075), Vector2(0.047, 0.03), Vector2(0.027, 0)], at - Vector3(0, 0.02, 0), "#e8d2b0 r0.35 a0.3")
	var middle := HauntedFlame.add_to(self, Vector3(0, -DROP + 0.02, 0), 0.01, energy, 6.0) # The light of all four.
	_flames.append(middle)
	_handle = handle("", Vector3(0.14, 0.34, 0.14), Vector3(0.0, -DROP - 0.36, 0), func(_by: Player) -> void: set_lit(not lit, true))
	set_lit(lit)


func set_lit(now: bool, heard := false) -> void:
	lit = now
	for flame: HauntedFlame in _flames:
		flame.lit = now
	_handle.prompt = "Pull the chain to turn off the gas" if now else "Pull the chain to light the gas"
	if heard:
		sound("haunted_gas_on" if now else "haunted_gas_off", Vector3(0, -DROP, 0), -8.0)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))
