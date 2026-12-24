class_name HauntedCandle
extends HauntedProp
## A candle in a brass holder, to light and to snuff.

@export var lit := true
@export var height := 0.12
@export var shines := false

var flame: HauntedFlame

var _handle: Interactable


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.0115, height - 0.004), Vector2(0.008, height), Vector2(0, height - 0.003)], Vector3(0, 0.045, 0), "haunted_wax")
	cylinder(0.0012, 0.012, Vector3(0, 0.05 + height, 0), "#1c1612 r0.9")
	flame = HauntedFlame.add_to(self, Vector3(0, 0.053 + height, 0), 1.0, 0.5 if shines else 0.0, 3.5)
	_handle = handle("", Vector3(0.12, height + 0.12, 0.12), Vector3(0, (height + 0.12) / 2.0, 0), func(_by: Player) -> void: set_lit(not lit, true))
	set_lit(lit)


func set_lit(now: bool, heard := false) -> void:
	lit = now
	flame.lit = now
	_handle.prompt = "Snuff the candle" if now else "Light the candle"
	if heard:
		sound("hotel_match" if now else "hotel_snuff", Vector3(0, 0.2, 0), -14.0, randf_range(0.95, 1.1))


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))
