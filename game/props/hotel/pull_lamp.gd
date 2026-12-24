extends Prop
## A lamp hanging over a table, with a chain to pull. The origin is on the ceiling.

@export var drop := 1.75
@export var is_on := true
@export var wide := 0.0 ## Metres between two shades, or 0 for one.

var _light: OmniLight3D
var _bulbs: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	var green := "#1c5a3a r0.25"
	var across: Array[float] = [0.0]
	if wide > 0.0:
		across = [-wide / 2.0, wide / 2.0]
		tube([Vector3(-wide / 2.0, 0.24 - drop, 0), Vector3(wide / 2.0, 0.24 - drop, 0)], 0.012, "hotel_brass")
	tube([Vector3.ZERO, Vector3(0, 0.24 - drop, 0)], 0.01, "hotel_brass")
	cylinder(0.06, 0.03, Vector3(0, -0.015, 0), "hotel_brass")
	for x: float in across:
		var at := Vector3(x, -drop, 0)
		lathe([Vector2(0.23, 0), Vector2(0.225, 0.03), Vector2(0.15, 0.12), Vector2(0.05, 0.16), Vector2(0.03, 0.24), Vector2(0.0001, 0.25)], at, green)
		lathe([Vector2(0.045, 0.158), Vector2(0.147, 0.117), Vector2(0.222, 0.028), Vector2(0.229, 0.0)], at, "#f0e6c8 r0.5")
		lathe([Vector2(0.232, -0.004), Vector2(0.236, 0.004), Vector2(0.228, 0.01)], at, "hotel_gold")
		_bulbs.append(ball(0.05, at + Vector3(0, 0.06, 0), "#fff0c8"))
	var chain := Vector3(across.back() + 0.12, -drop, 0.12)
	tube([chain + Vector3(0, 0.05, 0), chain + Vector3(0, -0.16, 0)], 0.003, "hotel_gold")
	ball(0.012, chain + Vector3(0, -0.17, 0), "hotel_gold")
	_light = lamp(Vector3(0, -drop - 0.05, 0), Color(1, 0.84, 0.6), 1.8, 3.4)
	handle("", Vector3(0.12, 0.28, 0.12), chain + Vector3(0, -0.1, 0), func(_player: Player) -> void:
		is_on = not is_on
		sound("switch", chain, -8.0)
		_show()).name = "Chain"
	_show()


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	is_on = bool(state)
	_show()


func _show() -> void:
	_light.visible = is_on
	(get_node(^"Chain") as Interactable).prompt = "Turn the lamp off" if is_on else "Turn the lamp on"
	for bulb: MeshInstance3D in _bulbs:
		bulb.material_override = Blocks.material("#ffe6b0 g3" if is_on else "#d8cfb8 r0.3")
