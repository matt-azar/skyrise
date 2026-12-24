class_name PierFoodFresh
extends Prop
## A glass of lemonade left on a table. It can be drunk.

const SIPS := 4
const FILL := 0.9

var left := SIPS

var _cup: PierFoodCup
var _use: Interactable


func _ready() -> void:
	_cup = PierFoodCup.make(true)
	_cup.tint = Color("ecd98a")
	add_child(_cup)
	for i: int in 3:
		_cup.add_ice()
	var straw := BowlingAssembly.new()
	straw.tube([Vector3(-0.022, 0.008, 0.0), Vector3(0.026, 0.15, 0.004), Vector3(0.044, 0.178, 0.006), Vector3(0.07, 0.186, 0.008)], 0.003, "#d9cfb8 r0.7", 8)
	for i: int in 9:
		var t := i / 9.0
		straw.cylinder(0.0033, 0.006, Vector3(-0.022, 0.008, 0).lerp(Vector3(0.026, 0.15, 0.004), t), "#a8503f r0.7", Vector3(0, 0, -18.7), 8)
	straw.cylinder(0.055, 0.003, Vector3(0, 0.0015, 0), "#cfc0a0 r0.7") # A paper mat
	part(straw.build(), Vector3.ZERO)
	_use = handle("Drink the lemonade", Vector3(0.14, 0.22, 0.14), Vector3(0, 0.1, 0), _drink)
	_show()
	PierFood.small(self, 9.0)


func _drink(_player: Player) -> void:
	left -= 1
	sound("pier_food_sip", Vector3(0, 0.15, 0), -7.0, randf_range(0.95, 1.1))
	_show()


func _show() -> void:
	_cup.show_level(FILL * left / SIPS)
	_use.enabled = left > 0
