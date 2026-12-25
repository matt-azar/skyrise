class_name B10Lamp
extends Prop
## The guide in the wood. He holds out a lamp and points the way. Once the lamp is taken
## his hand stays as it is.

const HAND := Vector3(-0.32, 1.3, 0.6)

var _lamp: Node3D
var _light: OmniLight3D
var _time := 0.0


func _ready() -> void:
	add_to_group(&"b10_lamp")
	var stone := FinaleFigures.stone(Color("#5d605a"), 0.75, 0.0, 0.2)
	stone.set_shader_parameter(&"rim", 0.12)
	add_child(FinaleFigures.one("b10_guide", stone))
	if Facts.has(Finale.LAMP):
		return
	_lamp = pivot(HAND)
	tube([Vector3(-0.03, -0.09, 0), Vector3(-0.028, -0.03, 0), Vector3(0, 0, 0), Vector3(0.028, -0.03, 0), Vector3(0.03, -0.09, 0)], 0.004, "hotel_gold", _lamp)
	for plate: Array in [[0.045, 0.015, -0.27], [0.035, 0.012, -0.1], [0.02, 0.02, -0.085]]:
		cylinder(plate[0], plate[1], Vector3(0, plate[2], 0), "hotel_gold", _lamp)
	for i: int in 4:
		var turn := TAU * (i + 0.5) / 4.0
		cylinder(0.0025, 0.17, Vector3(cos(turn) * 0.036, -0.185, sin(turn) * 0.036), "hotel_gold", _lamp)
	var flame := part(Shapes.sphere(Vector3(0.024, 0.075, 0.024), Blocks.material("#ffb860 g6")), Vector3(0, -0.19, 0), _lamp)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = lamp(Vector3(0, -0.12, 0.1), Color(1.0, 0.72, 0.42), 4.0, 11.0, _lamp)
	_light.shadow_enabled = true
	_light.shadow_blur = 1.5
	_light.distance_fade_begin = 26.0
	_light.omni_attenuation = 1.3
	var touch := handle("Take the lamp", Vector3(0.4, 0.55, 0.4), Vector3(0, -0.1, 0), _take, _lamp)
	touch.name = "Take"


func is_waiting() -> bool:
	return _lamp != null


func _process(delta: float) -> void:
	if _lamp == null:
		return
	_time += delta
	_lamp.rotation.x = 0.05 * sin(_time * 1.1)
	_light.light_energy = 4.0 + 0.22 * sin(_time * 9.0) + 0.14 * sin(_time * 23.0)


func _take(_player: Player) -> void:
	sound("b10_lamp", HAND, -4.0)
	_lamp.queue_free()
	_lamp = null
	Finale.of(self).take_lamp()
