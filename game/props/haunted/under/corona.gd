class_name HauntedCorona
extends HauntedProp
## An iron ring of candles around a column. They light by themselves as somebody
## comes near, and go out behind them one at a time.

const LIT_AT := 4.6
const DARK_AT := 6.4

@export var radius := 0.36
@export var candles := 6
@export var height := 1.52
@export var energy := 0.8

var is_lit := false

var _flames: Array[HauntedFlame] = []
var _step := 0.0


func _ready() -> void:
	for i: int in candles:
		var way := Vector3(sin(TAU * i / candles), 0, cos(TAU * i / candles)) * radius
		var tall := 0.09 + 0.05 * absf(sin(i * 2.7))
		lathe([Vector2(0, 0), Vector2(0.03, 0.004), Vector2(0.034, 0.016), Vector2(0.012, 0.018), Vector2(0.012, 0.018 + tall), Vector2(0, 0.016 + tall)],
				way + Vector3(0, height, 0), "haunted_wax")
		var flame := HauntedFlame.add_to(self, way + Vector3(0, height + 0.02 + tall, 0), 1.1, energy if i == 0 else 0.0, 4.6)
		flame.lit = false
		_flames.append(flame)


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null:
		return
	var away := house.distance(global_position)
	if is_lit != (away < (DARK_AT if is_lit else LIT_AT)):
		is_lit = not is_lit
		if is_lit:
			sound("hotel_match", Vector3(0, height, 0), -22.0, 1.2)
	_step += delta
	if _step < 0.13:
		return
	_step = 0.0
	for flame: HauntedFlame in _flames:
		if flame.lit != is_lit:
			flame.lit = is_lit
			return
