extends Prop
## A wall lamp that dims for the star show.

const ENERGY := 1.1

var level := 1.0:
	set(value):
		level = value
		_lamp.light_energy = ENERGY * level
		_shade.emission_energy_multiplier = 1.6 * level

var _lamp: OmniLight3D
var _shade: StandardMaterial3D


func _ready() -> void:
	add_to_group(&"museum_house_lights")
	_shade = Blocks.paint("#ffd9a0 r0.8 g1.6").duplicate() as StandardMaterial3D
	var glass := lathe([Vector2(0.03, 0), Vector2(0.07, 0.05), Vector2(0.1, 0.15), Vector2(0.095, 0.15), Vector2(0.0, 0.04)],
			Vector3(0, 0.02, 0.13), "#ffffff")
	glass.material_override = _shade
	_lamp = lamp(Vector3(0, 0.35, 0.3), Color("ffc98a"), ENERGY, 5.5)


func dim(amount: float, seconds: float) -> void:
	create_tween().tween_property(self, "level", amount, seconds)
