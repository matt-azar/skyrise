class_name PierFoodFresh
extends Prop
## A table where somebody's lemonade is always cold. Finish it and look away, and there is
## a full one again. Nobody is ever seen bringing it.

const SIPS := 4
const FILL := 0.9

var left := SIPS
var times := 0 ## How often it has been filled again.

var _cup: PierFoodCup
var _use: Interactable
var _wait := 0.0


func _ready() -> void:
	remember()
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
	set_process(false)
	PierFood.small(self, 9.0)


func capture() -> Variant:
	return times


func restore(state: Variant) -> void:
	times = int(state)


func _drink(_player: Player) -> void:
	left -= 1
	sound("pier_food_sip", Vector3(0, 0.15, 0), -7.0, randf_range(0.95, 1.1))
	if left <= 0:
		_wait = 0.0
		set_process(true)
		Captions.say(self, "Still cold. The ice hasn't melted at all." if times == 0 else "It tastes the same as the last one.", 3.0)
	_show()


func _show() -> void:
	_cup.show_level(FILL * left / SIPS)
	_use.enabled = left > 0


## Counts the time nobody has been looking.
func _process(delta: float) -> void:
	var pier := Pier.of(self)
	_wait = 0.0 if pier != null and pier.is_watched(to_global(Vector3(0, 0.12, 0))) else _wait + delta
	if _wait > 1.5:
		left = SIPS
		times += 1
		_show()
		sound("clink", Vector3(0, 0.1, 0), -18.0, 1.2)
		set_process(false)
