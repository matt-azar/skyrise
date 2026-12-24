class_name HauntedLaneLamp
extends Prop
## The street lamp on Merrow Lane, buried to its waist and still lit.

const HEAD := Vector3(-1.32, 1.98, 0.66)

var is_lit := true

var _flame: HauntedFlame
var _handle: Interactable


func _ready() -> void:
	remember()
	_flame = HauntedFlame.add_to(self, HEAD, 3.2, 1.0, 5.5)
	_handle = handle("", Vector3(0.5, 0.6, 0.5), HEAD, func(_by: Player) -> void:
		_light(not is_lit)
		sound("haunted_gas_on" if is_lit else "haunted_gas_off", HEAD, -8.0))
	_light(is_lit)


func capture() -> Variant:
	return is_lit


func restore(state: Variant) -> void:
	_light(bool(state))


func _light(now: bool) -> void:
	is_lit = now
	_flame.lit = now
	_handle.prompt = "Turn down the street lamp" if now else "Light the street lamp"
