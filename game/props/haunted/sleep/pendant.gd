class_name HauntedSleepPendant
extends HauntedSleep
## A gas pendant with two glass shades over the cutting table. The origin is on
## the ceiling.

@export var lit := true
@export var drop := 0.95
@export var energy := 1.0

var _flames: Array[HauntedFlame] = []
var _use: Interactable


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		_flames.append(HauntedFlame.add_to(self, Vector3(side * 0.3, -drop + 0.075, 0), 1.9, energy if side < 0.0 else 0.0, 6.0))
		lathe([Vector2(0.03, 0), Vector2(0.05, 0.03), Vector2(0.075, 0.07), Vector2(0.09, 0.1), Vector2(0.086, 0.1), Vector2(0.07, 0.07), Vector2(0.046, 0.03), Vector2(0.028, 0)] as Array[Vector2], Vector3(side * 0.3, -drop + 0.05, 0), "#cfe0d0 r0.2 a0.25")
	_use = handle("", Vector3(0.75, 0.3, 0.2), Vector3(0, -drop + 0.05, 0), func(_player: Player) -> void:
		set_lit(not lit)
		sound("haunted_gas_on" if lit else "haunted_gas_off", Vector3(0, -drop, 0), -8.0))
	set_lit(lit)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))


func set_lit(now: bool) -> void:
	lit = now
	_use.prompt = "Turn off the gas" if now else "Light the gas"
	for flame: HauntedFlame in _flames:
		flame.lit = now
