extends Prop
## The lamp that stands lit on the desk of Limbo for whoever comes. Once taken, it is gone.

var _lamp: Node3D
var _flame: MeshInstance3D
var _light: OmniLight3D
var _time := 0.0


func _ready() -> void:
	add_to_group(&"b10_lamp")
	set_process(false)
	if Facts.has(Finale.LAMP):
		return
	_lamp = pivot(Vector3.ZERO)
	for plate: Array in [[0.045, 0.015, 0.0], [0.03, 0.012, 0.015], [0.035, 0.012, 0.17], [0.018, 0.018, 0.182]]:
		cylinder(plate[0], plate[1], Vector3(0, plate[2], 0), "hotel_gold", _lamp)
	for i: int in 4:
		var turn := TAU * (i + 0.5) / 4.0
		cylinder(0.0025, 0.16, Vector3(cos(turn) * 0.036, 0.013, sin(turn) * 0.036), "hotel_gold", _lamp)
	tube([Vector3(-0.03, 0.185, 0), Vector3(-0.034, 0.23, 0), Vector3(0, 0.268, 0), Vector3(0.034, 0.23, 0), Vector3(0.03, 0.185, 0)], 0.0035, "hotel_gold", _lamp)
	cylinder(0.009, 0.03, Vector3(0, 0.026, 0), "metal_dark", _lamp)
	_flame = part(Shapes.sphere(Vector3(0.02, 0.066, 0.02), Blocks.material("#ffb860 g5")), Vector3(0, 0.088, 0), _lamp)
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = lamp(Vector3(0, 0.3, 0), Color(1.0, 0.72, 0.42), 1.6, 6.5, _lamp)
	handle("Take the lamp", Vector3(0.3, 0.45, 0.3), Vector3(0, 0.17, 0), _take, _lamp).name = "Take"
	set_process(true)


func is_waiting() -> bool:
	return _lamp != null


func _process(delta: float) -> void:
	_time += delta
	_light.light_energy = 1.6 + 0.07 * sin(_time * 7.0) + 0.05 * sin(_time * 17.0)
	_flame.scale = Vector3.ONE * (1.0 + 0.04 * sin(_time * 11.0))


func _take(_player: Player) -> void:
	set_process(false)
	_lamp.queue_free()
	_lamp = null
	Finale.of(self).take_lamp()
