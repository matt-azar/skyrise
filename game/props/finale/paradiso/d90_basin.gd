class_name D90Basin
extends Prop
## A round vase of water, as in canto 14. A touch sends a ring from its middle to the rim, and back again.

const WATER := preload("res://game/props/finale/paradiso/d90_water.gdshader")

var since := 100.0

var _water: ShaderMaterial


func _ready() -> void:
	var hall := D90Hall.of(self)
	hall.put("basin", hall.gold(), Vector3.ZERO, self)
	_water = hall.painted(WATER)
	hall.put("water", _water, Vector3.ZERO, self)
	handle("Touch the water", Vector3(1.7, 0.5, 1.7), Vector3(0, 1.0, 0), touch)


func touch(player: Player) -> void:
	since = 0.0
	var near := to_local(player.camera.global_position)
	var off := Vector2(near.x, near.z).normalized() * 0.25
	_water.set_shader_parameter(&"where_", off)
	sound("d90_drop", Vector3(0, 1.0, 0), -6.0)


func _process(delta: float) -> void:
	if since < 14.0:
		since += delta
		_water.set_shader_parameter(&"since", since)
