class_name HauntedBottleCandle
extends HauntedProp
## A candle stuck in a wine bottle, to light and to snuff.

@export var lit := true
@export var shines := false
@export var height := 0.1
@export var glass := "#1c3a22 r0.08 a0.8"

const NECK := 0.29

var _flame: HauntedFlame
var _use: Interactable


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.038, 0.008), Vector2(0.038, 0.17), Vector2(0.032, 0.2), Vector2(0.015, 0.225), Vector2(0.014, 0.285), Vector2(0.017, 0.287), Vector2(0.016, NECK), Vector2(0, NECK)], Vector3.ZERO, glass)
	lathe([Vector2(0, NECK), Vector2(0.011, NECK), Vector2(0.0105, NECK + height - 0.004), Vector2(0.007, NECK + height), Vector2(0, NECK + height - 0.003)], Vector3.ZERO, "haunted_wax")
	for i: int in 6: # Years of drips.
		var angle := i * 1.1
		var long := 0.05 + 0.13 * fmod(i * 0.37, 1.0)
		var way := Vector3(sin(angle), 0, cos(angle))
		tube([way * 0.012 + Vector3(0, NECK + 0.004, 0), way * 0.021 + Vector3(0, NECK - 0.006, 0), way * 0.018 + Vector3(0, 0.235, 0), way * 0.037 + Vector3(0, 0.2, 0), way * 0.043 + Vector3(0, 0.215 - long, 0)] as Array[Vector3], 0.006, "haunted_wax")
	_flame = HauntedFlame.add_to(self, Vector3(0, NECK + height + 0.004, 0), 1.0, 0.6 if shines else 0.0, 4.0)
	_use = handle("", Vector3(0.12, NECK + height + 0.08, 0.12), Vector3(0, (NECK + height + 0.08) / 2.0, 0), func(_by: Player) -> void: set_lit(not lit, true))
	set_lit(lit)


func set_lit(now: bool, heard := false) -> void:
	lit = now
	_flame.lit = now
	_use.prompt = "Snuff the candle" if now else "Light the candle"
	if heard:
		sound("hotel_match" if now else "hotel_snuff", Vector3(0, 0.4, 0), -14.0)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))
