extends HauntedProp
## Six gas jets over the table on one tap.

@export var lit := true

var _flames: Array[HauntedFlame] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	for i: int in 6:
		var way := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * 0.45
		_flames.append(HauntedFlame.add_to(self, way + Vector3(0, 0.24, 0), 1.6))
		lathe([Vector2(0.026, 0), Vector2(0.04, 0.03), Vector2(0.05, 0.08), Vector2(0.066, 0.11), Vector2(0.064, 0.11), Vector2(0.048, 0.08), Vector2(0.038, 0.03), Vector2(0.024, 0)], way + Vector3(0, 0.215, 0), "#e8d8c0 r0.2 a0.22")
	HotelFood.bar(self, [Vector3(0.03, 0.05, 0), Vector3(0.03, -0.18, 0)], 0.002, "haunted_brass")
	HotelFood.ball(self, Vector3.ONE * 0.025, Vector3(0.03, -0.19, 0), "haunted_brass", 10)
	_handle = handle("", Vector3(0.2, 0.36, 0.2), Vector3(0, -0.02, 0), func(_by: Player) -> void: set_lit(not lit, true))
	set_lit(lit)


func set_lit(now: bool, heard := false) -> void:
	lit = now
	for flame: HauntedFlame in _flames:
		flame.lit = now
	_handle.prompt = "Turn down the gas" if now else "Turn up the gas"
	if heard:
		sound("haunted_gas_on" if now else "haunted_gas_off", Vector3.ZERO, -10.0)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))
